-- Register the eight uploaded HAMSAT entrance videos as admin-giftable catalog items.
-- They remain inactive in the public store; duration_days is editable from the admin catalog.
insert into public.shop_items
  (id,name,item_type,price,rarity,visual_key,active,duration_days,description,animation_url)
values
('entrance_kabriyā','الكبرياء','entrance',0,'مميز','entrance_kabriyā',false,0,'دخولية فيديو مخصصة للإهداء من لوحة الإدارة فقط.','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/assets/entrances/fashionarso_pindown.io_1781968121%20%D9%83%D8%A8%D8%B1%D9%8A%D8%A7%D8%A1.mp4'),
('entrance_elegance','الأناقة','entrance',0,'مميز','entrance_elegance',false,0,'دخولية فيديو مخصصة للإهداء من لوحة الإدارة فقط.','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/assets/entrances/PinDown.io_%40DressHunters_1777425785%20%D8%A7%D9%86%D8%A7%D9%82%D8%A9.mp4'),
('entrance_power','القوية','entrance',0,'مميز','entrance_power',false,0,'دخولية فيديو مخصصة للإهداء من لوحة الإدارة فقط.','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/assets/entrances/fabricoftheuniversela_pindown.io_1787645112%20%D8%A7%D9%84%D9%82%D9%88%D9%8A%D8%A9.mp4'),
('entrance_klickpin','دخولية Klickpin','entrance',0,'مميز','entrance_klickpin',false,0,'دخولية فيديو مخصصة للإهداء من لوحة الإدارة فقط.','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/assets/entrances/From%20Klickpin.com-%20Save%20this%20dreamy%20vision%20board%20roundup%20that%20bring%20style%20function%20and%20personality%20together%20with%20realistic%20ideas%20for%20busy%20days%20and.mp4'),
('entrance_sparkling','المتألقة','entrance',0,'مميز','entrance_sparkling',false,0,'دخولية فيديو مخصصة للإهداء من لوحة الإدارة فقط.','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/assets/entrances/lv_0_20261011093437%20%D8%AF%D8%AE%D9%88%D9%84%D9%8A%D8%A9%20%D8%A7%D9%84%D9%85%D8%AA%D8%A3%D9%84%D9%82%D8%A9.mp4'),
('entrance_attractive','الجذابة','entrance',0,'مميز','entrance_attractive',false,0,'دخولية فيديو مخصصة للإهداء من لوحة الإدارة فقط.','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/assets/entrances/lv_0_20261011092316%20%D8%AF%D8%AE%D9%88%D9%84%D9%8A%D8%A9%20%D8%A7%D9%84%D8%AC%D8%B0%D8%A7%D8%A8%D8%A9.mp4'),
('entrance_warrior','المحاربة','entrance',0,'مميز','entrance_warrior',false,0,'دخولية فيديو مخصصة للإهداء من لوحة الإدارة فقط.','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/assets/entrances/kmonu2338_pindown.io_1792420965%20%D8%AF%D8%AE%D9%88%D9%84%D9%8A%D8%A9%20%D8%A7%D9%84%D9%85%D8%AD%D8%A7%D8%B1%D8%A8%D8%A9.mp4'),
('entrance_anime','أنيمي','entrance',0,'مميز','entrance_anime',false,0,'دخولية فيديو مخصصة للإهداء من لوحة الإدارة فقط.','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/assets/entrances/The_Honored1_pindown.io_1792420848%20%D8%AF%D8%AE%D8%B2%D9%84%D9%8A%D8%A9%20%D8%A7%D9%86%D9%8A%D9%85%D9%8A.mp4')
on conflict (id) do update set
  name=excluded.name,
  item_type=excluded.item_type,
  visual_key=excluded.visual_key,
  description=excluded.description,
  animation_url=excluded.animation_url,
  updated_at=now();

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
    '#/profile'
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
