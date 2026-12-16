-- Only actual video entrances may be gifted or equipped.
create or replace function public.admin_grant_shop_item(
  p_public_id bigint,
  p_item_id text,
  p_request_id uuid default gen_random_uuid(),
  p_reason text default null
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_admin uuid := auth.uid();
  v_target uuid;
  v_item public.shop_items%rowtype;
  v_expires_at timestamptz;
  v_existing jsonb;
begin
  if v_admin is null or not coalesce(public.is_admin(), false) then
    raise exception 'غير مصرح: هذه العملية للمديرة الرئيسية فقط';
  end if;
  if p_public_id is null or p_public_id < 1 then
    raise exception 'رقم HAMSAT غير صحيح';
  end if;
  if p_item_id is null or length(btrim(p_item_id)) = 0 then
    raise exception 'اختاري عنصراً من الكتالوج';
  end if;
  if p_request_id is null then raise exception 'معرّف العملية مطلوب'; end if;

  perform pg_advisory_xact_lock(hashtextextended(p_request_id::text, 0));
  select metadata into v_existing
    from public.staff_audit_log
   where action = 'grant_shop_item'
     and metadata->>'request_id' = p_request_id::text
   limit 1;
  if v_existing is not null then
    return coalesce(v_existing->'result', jsonb_build_object('duplicate', true));
  end if;

  select id into v_target
    from public.profiles
   where public_id = p_public_id
   limit 1;
  if v_target is null then raise exception 'لم يتم العثور على مستخدم بهذا ID'; end if;

  select * into v_item
    from public.shop_items
   where id = p_item_id
     and (active = true or (item_type = 'entrance' and animation_url is not null))
   for share;
  if not found then raise exception 'العنصر غير موجود أو غير منشور'; end if;

  v_expires_at := case
    when coalesce(v_item.duration_days, 0) > 0
      then now() + make_interval(days => v_item.duration_days)
    else null
  end;

  insert into public.user_inventory(user_id,item_id,purchased_at,expires_at)
  values (v_target,v_item.id,now(),v_expires_at)
  on conflict (user_id,item_id) do update
    set purchased_at = excluded.purchased_at,
        expires_at = excluded.expires_at;

  insert into public.notifications(recipient_id,actor_id,type,title,body,target_url)
  values (
    v_target,v_admin,'gift','هدية من إدارة همسات',
    'وصلتك هدية جديدة: ' || v_item.name || ' — يمكنك تفعيلها من حقيبتك.',
    case when v_item.item_type='entrance' then '#/inventory' else '#/profile' end
  );

  insert into public.staff_audit_log(staff_user_id,action,target_type,target_id,reason,metadata)
  values (
    v_admin,'grant_shop_item','shop_item',v_item.id,
    nullif(left(coalesce(p_reason,''),240),''),
    jsonb_build_object(
      'request_id',p_request_id,
      'recipient_public_id',p_public_id,
      'recipient_user_id',v_target,
      'item_name',v_item.name,
      'item_type',v_item.item_type,
      'expires_at',v_expires_at
    )
  );

  return jsonb_build_object(
    'success',true,'recipient_public_id',p_public_id,
    'item_id',v_item.id,'item_name',v_item.name,'expires_at',v_expires_at
  );
end;
$function$;

revoke all on function public.admin_grant_shop_item(bigint,text,uuid,text) from public, anon;
grant execute on function public.admin_grant_shop_item(bigint,text,uuid,text) to authenticated;

create or replace function public.equip_shop_item(p_item_id text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $function$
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
     and (
       s.active=true
       or (s.item_type='entrance' and s.animation_url is not null)
     )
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
$function$;

revoke all on function public.equip_shop_item(text) from public, anon;
grant execute on function public.equip_shop_item(text) to authenticated;
