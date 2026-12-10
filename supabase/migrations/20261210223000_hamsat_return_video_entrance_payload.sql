-- Return the validated event payload so the joining client can animate itself
-- even if its realtime subscription finishes connecting just after the insert.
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
  v_payload jsonb;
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

  v_payload := jsonb_build_object(
    'user_id',v_user,
    'user_name',coalesce(v_name,'عضو'),
    'user_avatar',coalesce(v_avatar,''),
    'entrance_id',v_entrance_id,
    'entrance_name',v_entrance_name,
    'video_url',v_video_url
  );

  insert into public.room_activity_events
    (room_id,actor_id,target_user_id,event_type,payload)
  values
    (p_room_id,v_user,v_user,'user_video_entrance',v_payload)
  returning id into v_event_id;

  return jsonb_build_object('published',true,'event_id',v_event_id,'event',v_payload);
end;
$$;

revoke all on function public.publish_user_video_entrance(uuid) from public, anon;
grant execute on function public.publish_user_video_entrance(uuid) to authenticated;
