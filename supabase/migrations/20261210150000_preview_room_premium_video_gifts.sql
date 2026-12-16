-- Safe, no-charge room preview delivery for premium video gifts.
-- This does not touch wallets, gift inventory, or paid gift transactions.
create or replace function public.preview_room_video_gift(
  p_room_id uuid,
  p_recipient uuid default null,
  p_gift_id text default null,
  p_all_recipients boolean default false
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor uuid := auth.uid();
  v_gift_name text;
  v_target uuid;
  v_count integer := 0;
begin
  if v_actor is null then
    raise exception 'يجب تسجيل الدخول أولاً';
  end if;
  if not exists (
    select 1 from public.room_members rm
    where rm.room_id = p_room_id and rm.user_id = v_actor
  ) then
    raise exception 'يجب أن تكوني عضوة في الغرفة لتجربة الهدية';
  end if;
  if p_gift_id not in ('luxury_spirit','luxury_queen','luxury_palace','luxury_cannon_gift') then
    raise exception 'هذه الهدية ليست ضمن قائمة التجربة الفخمة';
  end if;
  select g.name into v_gift_name
  from public.gifts g
  where g.id = p_gift_id and g.active = true
    and g.animation_url is not null
    and g.animation_url ~* '\.(mp4|webm|mov)([?#].*)?$';
  if v_gift_name is null then
    raise exception 'ملف فيديو الهدية غير متاح حالياً';
  end if;

  if coalesce(p_all_recipients,false) then
    for v_target in
      select distinct rs.user_id
      from public.room_seats rs
      join public.room_members rm on rm.room_id=rs.room_id and rm.user_id=rs.user_id
      where rs.room_id=p_room_id and rs.user_id<>v_actor
    loop
      insert into public.room_activity_events(room_id,actor_id,target_user_id,event_type,payload)
      values(p_room_id,v_actor,v_target,'gift',jsonb_build_object(
        'gift_id',p_gift_id,'gift_name',v_gift_name,'quantity',1,
        'total_price',0,'preview_only',true,'all_recipients',true
      ));
      v_count := v_count + 1;
    end loop;
    if v_count=0 then
      raise exception 'لا يوجد أعضاء آخرون على المايك لتجربة الهدية';
    end if;
  else
    if p_recipient is null or p_recipient = v_actor then
      raise exception 'اختاري عضواً آخر لاستلام الهدية، لا يمكن إرسالها إلى حسابك';
    end if;
    if not exists (
      select 1
      from public.room_seats rs
      join public.room_members rm on rm.room_id=rs.room_id and rm.user_id=rs.user_id
      where rs.room_id=p_room_id and rs.user_id=p_recipient
    ) then
      raise exception 'اختاري عضواً جالساً على المايك لاستلام الهدية';
    end if;
    insert into public.room_activity_events(room_id,actor_id,target_user_id,event_type,payload)
    values(p_room_id,v_actor,p_recipient,'gift',jsonb_build_object(
      'gift_id',p_gift_id,'gift_name',v_gift_name,'quantity',1,
      'total_price',0,'preview_only',true
    ));
    v_count := 1;
  end if;

  return jsonb_build_object('success',true,'preview_only',true,'recipients_count',v_count);
end;
$function$;

revoke all on function public.preview_room_video_gift(uuid,uuid,text,boolean) from public, anon;
grant execute on function public.preview_room_video_gift(uuid,uuid,text,boolean) to authenticated;
