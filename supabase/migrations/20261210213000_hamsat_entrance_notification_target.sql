-- Route administrative entrance-gift notifications directly to the user's bag.
create or replace function public.admin_grant_shop_item(
  p_public_id bigint,
  p_item_id text,
  p_request_id uuid default gen_random_uuid(),
  p_reason text default null
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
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
     and (active = true or item_type = 'entrance')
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
$$;

revoke all on function public.admin_grant_shop_item(bigint,text,uuid,text) from public, anon;
grant execute on function public.admin_grant_shop_item(bigint,text,uuid,text) to authenticated;
