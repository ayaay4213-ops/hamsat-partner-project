-- HAMSAT royal video entrances: inventory-backed equip/unequip and room broadcast.
-- Existing user_inventory + profiles.equipped_entrance_id are the canonical ownership model.

create or replace function public.equip_shop_item(p_item_id text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_type text;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول'; end if;

  select s.item_type into v_type
    from public.shop_items s
    join public.user_inventory i on i.item_id=s.id
   where s.id=p_item_id
     and i.user_id=v_user
     and (s.active=true or s.item_type='entrance')
     and (i.expires_at is null or i.expires_at>now())
   for update of i;

  if v_type is null then raise exception 'يجب امتلاك العنصر وأن تكون صلاحيته سارية'; end if;

  if v_type='frame' then
    update public.profiles set equipped_frame_id=p_item_id where id=v_user;
  elsif v_type='profile_frame' then
    update public.profiles set equipped_profile_frame_id=p_item_id where id=v_user;
  elsif v_type='entrance' then
    -- One profile slot means only one entrance can be equipped at a time.
    update public.profiles set equipped_entrance_id=p_item_id where id=v_user;
  elsif v_type='chat_bubble' then
    update public.profiles set equipped_bubble_id=p_item_id where id=v_user;
  elsif v_type='special_id' then
    update public.profiles set equipped_special_id=p_item_id where id=v_user;
  elsif v_type='sound_frame' then
    update public.profiles set equipped_sound_frame_id=p_item_id where id=v_user;
  elsif v_type='voice_wave' then
    update public.profiles set equipped_voice_wave_id=p_item_id where id=v_user;
  elsif v_type='emoji_pack' then
    update public.profiles set equipped_emoji_pack_id=p_item_id where id=v_user;
  else
    raise exception 'نوع العنصر لا يدعم التجهيز بعد';
  end if;
  return true;
end;
$$;

revoke all on function public.equip_shop_item(text) from public, anon;
grant execute on function public.equip_shop_item(text) to authenticated;

create or replace function public.publish_user_video_entrance(p_room_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_name text;
  v_avatar text;
  v_entrance_id text;
  v_entrance_name text;
  v_video_url text;
  v_event_id bigint;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول'; end if;

  if not exists (
    select 1 from public.room_members rm
     where rm.room_id=p_room_id and rm.user_id=v_user
  ) then
    raise exception 'يجب الانضمام إلى الغرفة أولاً';
  end if;

  select p.display_name,p.avatar_url,s.id,s.name,s.animation_url
    into v_name,v_avatar,v_entrance_id,v_entrance_name,v_video_url
    from public.profiles p
    join public.shop_items s on s.id=p.equipped_entrance_id and s.item_type='entrance'
    join public.user_inventory ui on ui.user_id=p.id and ui.item_id=s.id
   where p.id=v_user
     and (ui.expires_at is null or ui.expires_at>now())
     and s.animation_url is not null
   limit 1;

  if v_entrance_id is null then
    return jsonb_build_object('published',false,'reason','no_active_video_entrance');
  end if;

  insert into public.room_activity_events
    (room_id,actor_id,target_user_id,event_type,payload)
  values
    (p_room_id,v_user,v_user,'user_video_entrance',
      jsonb_build_object(
        'user_id',v_user,
        'user_name',coalesce(v_name,'عضو'),
        'user_avatar',coalesce(v_avatar,''),
        'entrance_id',v_entrance_id,
        'entrance_name',v_entrance_name,
        'video_url',v_video_url
      ))
  returning id into v_event_id;

  return jsonb_build_object('published',true,'event_id',v_event_id);
end;
$$;

revoke all on function public.publish_user_video_entrance(uuid) from public, anon;
grant execute on function public.publish_user_video_entrance(uuid) to authenticated;
