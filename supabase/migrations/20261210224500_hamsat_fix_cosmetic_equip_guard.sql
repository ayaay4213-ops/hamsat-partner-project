-- Respect the existing profile cosmetic-slot guard while equipping owned items.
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

  perform set_config('app.hamsat_cosmetic_equip','on',true);

  if v_type='frame' then
    update public.profiles set equipped_frame_id=p_item_id where id=v_user;
  elsif v_type='profile_frame' then
    update public.profiles set equipped_profile_frame_id=p_item_id where id=v_user;
  elsif v_type='entrance' then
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
