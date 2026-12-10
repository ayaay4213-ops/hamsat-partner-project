-- HAMSAT: granular staff scopes and limited catalog gifting.
-- Source-controlled migration for the hamsat-official preview branch.
-- Does not change wallets, Coins, prices, or LiveKit configuration.

alter table public.staff_roles
  add column if not exists allowed_catalog_items text[] not null default '{}';

alter table public.staff_roles
  drop constraint if exists staff_roles_allowed_permissions;
alter table public.staff_roles
  add constraint staff_roles_allowed_permissions check (
    permissions <@ array[
      'room_moderation','report_review','member_support','event_management',
      'catalog_grant','user_ban','moment_moderation'
    ]::text[]
  );

alter table public.staff_roles
  drop constraint if exists staff_roles_allowed_catalog_items;
alter table public.staff_roles
  add constraint staff_roles_allowed_catalog_items check (
    allowed_catalog_items <@ array[
      'profile_ref_01_royal_gold_crown',
      'profile_orig_08_black_gold_royal',
      'profile_ref_08_black_gold_rose',
      'profile_ref_06_emerald_celestial_moon',
      'profile_orig_07_ice_snowflake',
      'entrance_elegance','entrance_pride','entrance_sparkling','entrance_warrior'
    ]::text[]
    and (
      cardinality(allowed_catalog_items)=0
      or 'catalog_grant'=any(permissions)
    )
  );

create or replace function public.assign_staff_permissions_v2(
  p_user_id uuid,
  p_permissions text[],
  p_allowed_catalog_items text[] default '{}',
  p_active boolean default true
) returns public.staff_roles
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_result public.staff_roles;
  v_target_role text;
  v_allowed_permissions constant text[] := array[
    'room_moderation','report_review','catalog_grant','user_ban','moment_moderation'
  ]::text[];
  v_allowed_items constant text[] := array[
    'profile_ref_01_royal_gold_crown',
    'profile_orig_08_black_gold_royal',
    'profile_ref_08_black_gold_rose',
    'profile_ref_06_emerald_celestial_moon',
    'profile_orig_07_ice_snowflake',
    'entrance_elegance','entrance_pride','entrance_sparkling','entrance_warrior'
  ]::text[];
begin
  if not coalesce(public.is_admin(),false) then
    raise exception 'صلاحية السوبر أدمن مطلوبة لتعيين المسؤولين';
  end if;
  if p_user_id is null then raise exception 'يجب تحديد حساب المسؤول'; end if;
  if p_user_id=auth.uid() then raise exception 'لا يمكن تعيين صلاحيات مسؤول لنفس حساب السوبر أدمن'; end if;
  select role into v_target_role from public.profiles where id=p_user_id;
  if v_target_role is null then raise exception 'الحساب غير موجود'; end if;
  if v_target_role='admin' then raise exception 'لا يمكن منح حساب Super Admin دور مسؤول محدود'; end if;
  if not (coalesce(p_permissions,'{}'::text[]) <@ v_allowed_permissions) then
    raise exception 'تتضمن الصلاحيات اختياراً غير مسموح';
  end if;
  if not (coalesce(p_allowed_catalog_items,'{}'::text[]) <@ v_allowed_items) then
    raise exception 'تتضمن قائمة العناصر عناصر غير مسموحة';
  end if;
  if 'catalog_grant'=any(coalesce(p_permissions,'{}'::text[]))
     and cardinality(coalesce(p_allowed_catalog_items,'{}'::text[]))=0 then
    raise exception 'اختاري عنصراً واحداً على الأقل للإهداء';
  end if;
  if not ('catalog_grant'=any(coalesce(p_permissions,'{}'::text[])))
     and cardinality(coalesce(p_allowed_catalog_items,'{}'::text[]))>0 then
    raise exception 'لا يمكن تحديد عناصر دون تفعيل صلاحية الإهداء';
  end if;

  insert into public.staff_roles(user_id,permissions,allowed_catalog_items,active,assigned_by,updated_at)
  values(p_user_id,coalesce(p_permissions,'{}'::text[]),coalesce(p_allowed_catalog_items,'{}'::text[]),coalesce(p_active,true),auth.uid(),now())
  on conflict(user_id) do update
    set permissions=excluded.permissions,
        allowed_catalog_items=excluded.allowed_catalog_items,
        active=excluded.active,
        assigned_by=excluded.assigned_by,
        updated_at=now()
  returning * into v_result;

  insert into public.staff_audit_log(staff_user_id,action,target_type,target_id,metadata)
  values(auth.uid(),'assign_staff_permissions','user',p_user_id::text,
    jsonb_build_object('permissions',coalesce(p_permissions,'{}'::text[]),
      'allowed_catalog_items',coalesce(p_allowed_catalog_items,'{}'::text[]),
      'active',coalesce(p_active,true)));
  return v_result;
end;
$$;
revoke all on function public.assign_staff_permissions_v2(uuid,text[],text[],boolean) from public,anon;
grant execute on function public.assign_staff_permissions_v2(uuid,text[],text[],boolean) to authenticated;

-- A staff member may grant only the exact nine cosmetic items assigned by the Super Admin.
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
  v_is_admin boolean := coalesce(public.is_admin(),false);
  v_target uuid;
  v_item public.shop_items%rowtype;
  v_expires_at timestamptz;
  v_existing jsonb;
  v_staff_items text[] := '{}';
begin
  if v_admin is null then raise exception 'يجب تسجيل الدخول'; end if;
  if not v_is_admin then
    if not public.has_staff_permission('catalog_grant') then
      raise exception 'ليست لديك صلاحية إرسال عناصر الكتالوج';
    end if;
    select allowed_catalog_items into v_staff_items
      from public.staff_roles where user_id=v_admin and active=true;
    if not (p_item_id=any(coalesce(v_staff_items,'{}'::text[]))) then
      raise exception 'هذا العنصر غير موجود ضمن العناصر المسموح لك بإرسالها';
    end if;
  end if;
  if p_public_id is null or p_public_id<1 then raise exception 'رقم HAMSAT غير صحيح'; end if;
  if p_item_id is null or length(btrim(p_item_id))=0 then raise exception 'اختاري عنصراً من الكتالوج'; end if;
  if p_request_id is null then raise exception 'معرّف العملية مطلوب'; end if;

  perform pg_advisory_xact_lock(hashtextextended(p_request_id::text,0));
  select metadata into v_existing from public.staff_audit_log
   where action='grant_shop_item' and metadata->>'request_id'=p_request_id::text limit 1;
  if v_existing is not null then
    return coalesce(v_existing->'result',jsonb_build_object('duplicate',true));
  end if;

  select id into v_target from public.profiles where public_id=p_public_id limit 1;
  if v_target is null then raise exception 'لم يتم العثور على مستخدم بهذا ID'; end if;

  select * into v_item from public.shop_items
   where id=p_item_id
     and (active=true or (item_type='entrance' and animation_url is not null))
   for share;
  if not found then raise exception 'العنصر غير موجود أو غير متاح للإهداء'; end if;
  if not v_is_admin and v_item.item_type not in ('profile_frame','entrance') then
    raise exception 'يمكن للمشرف إرسال الإطارات والدخوليات المخصصة له فقط';
  end if;

  v_expires_at:=case when coalesce(v_item.duration_days,0)>0
    then now()+make_interval(days=>v_item.duration_days) else null end;

  insert into public.user_inventory(user_id,item_id,purchased_at,expires_at)
  values(v_target,v_item.id,now(),v_expires_at)
  on conflict(user_id,item_id) do update
    set purchased_at=excluded.purchased_at,expires_at=excluded.expires_at;

  insert into public.notifications(recipient_id,actor_id,type,title,body,target_url)
  values(v_target,v_admin,'gift','هدية من إدارة همسات',
    'وصلتك هدية جديدة: '||v_item.name||' — يمكنك تفعيلها من حقيبتك.',
    case when v_item.item_type='entrance' then '#/inventory' else '#/profile' end);

  insert into public.staff_audit_log(staff_user_id,action,target_type,target_id,reason,metadata)
  values(v_admin,'grant_shop_item','shop_item',v_item.id,
    nullif(left(coalesce(p_reason,''),240),''),
    jsonb_build_object('request_id',p_request_id,'recipient_public_id',p_public_id,
      'recipient_user_id',v_target,'item_name',v_item.name,'item_type',v_item.item_type,
      'expires_at',v_expires_at));

  return jsonb_build_object('success',true,'recipient_public_id',p_public_id,
    'item_id',v_item.id,'item_name',v_item.name,'expires_at',v_expires_at);
end;
$$;
revoke all on function public.admin_grant_shop_item(bigint,text,uuid,text) from public,anon;
grant execute on function public.admin_grant_shop_item(bigint,text,uuid,text) to authenticated;

-- Dedicated, audited moderation entry points for Moments and comments.
grant select on public.moment_reports,public.moment_comment_reports to authenticated;
alter table public.moment_reports enable row level security;
alter table public.moment_comment_reports enable row level security;
drop policy if exists "Staff view moment reports" on public.moment_reports;
create policy "Staff view moment reports" on public.moment_reports
  for select to authenticated using (public.has_staff_permission('moment_moderation'));
drop policy if exists "Staff view moment comment reports" on public.moment_comment_reports;
create policy "Staff view moment comment reports" on public.moment_comment_reports
  for select to authenticated using (public.has_staff_permission('moment_moderation'));

create or replace function public.staff_update_moment_report(p_report_id bigint,p_status text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare v_user uuid := auth.uid();
begin
  if v_user is null or not public.has_staff_permission('moment_moderation') then
    raise exception 'ليست لديك صلاحية إدارة بلاغات اللحظات';
  end if;
  if p_status is null or p_status not in ('pending','reviewing','resolved','dismissed') then
    raise exception 'حالة البلاغ غير صالحة';
  end if;
  update public.moment_reports
    set status=p_status,reviewed_at=now(),reviewed_by=v_user
    where id=p_report_id;
  if not found then return false; end if;
  insert into public.staff_audit_log(staff_user_id,action,target_type,target_id,metadata)
  values(v_user,'update_moment_report','moment_report',p_report_id::text,jsonb_build_object('status',p_status));
  return true;
end;
$$;
revoke all on function public.staff_update_moment_report(bigint,text) from public,anon;
grant execute on function public.staff_update_moment_report(bigint,text) to authenticated;

create or replace function public.staff_update_moment_comment_report(p_report_id bigint,p_status text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare v_user uuid := auth.uid();
begin
  if v_user is null or not public.has_staff_permission('moment_moderation') then
    raise exception 'ليست لديك صلاحية إدارة بلاغات التعليقات';
  end if;
  if p_status is null or p_status not in ('pending','reviewing','resolved','dismissed') then
    raise exception 'حالة البلاغ غير صالحة';
  end if;
  update public.moment_comment_reports
    set status=p_status,reviewed_at=now(),reviewed_by=v_user
    where id=p_report_id;
  if not found then return false; end if;
  insert into public.staff_audit_log(staff_user_id,action,target_type,target_id,metadata)
  values(v_user,'update_moment_comment_report','moment_comment_report',p_report_id::text,jsonb_build_object('status',p_status));
  return true;
end;
$$;
revoke all on function public.staff_update_moment_comment_report(bigint,text) from public,anon;
grant execute on function public.staff_update_moment_comment_report(bigint,text) to authenticated;

create or replace function public.staff_set_moment_visibility(p_moment_id uuid,p_hidden boolean)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare v_user uuid := auth.uid();
begin
  if v_user is null or not public.has_staff_permission('moment_moderation') then
    raise exception 'ليست لديك صلاحية إدارة اللحظات';
  end if;
  if p_moment_id is null or p_hidden is null then raise exception 'بيانات اللحظة غير مكتملة'; end if;
  update public.moments set is_hidden=p_hidden,hidden_at=case when p_hidden then coalesce(hidden_at,now()) else null end where id=p_moment_id;
  if not found then return false; end if;
  insert into public.staff_audit_log(staff_user_id,action,target_type,target_id,metadata)
  values(v_user,case when p_hidden then 'hide_moment' else 'restore_moment' end,
    'moment',p_moment_id::text,jsonb_build_object('hidden',p_hidden));
  return true;
end;
$$;
revoke all on function public.staff_set_moment_visibility(uuid,boolean) from public,anon;
grant execute on function public.staff_set_moment_visibility(uuid,boolean) to authenticated;

-- Keep the legacy toggle/revoke RPC compatible with the expanded permission set.
create or replace function public.assign_staff_permissions(
  p_user_id uuid,
  p_permissions text[],
  p_active boolean default true
) returns public.staff_roles
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_result public.staff_roles;
  v_target_role text;
  v_allowed constant text[] := array[
    'room_moderation','report_review','member_support','event_management',
    'catalog_grant','user_ban','moment_moderation'
  ]::text[];
begin
  if not coalesce(public.is_admin(),false) then
    raise exception 'صلاحية السوبر أدمن مطلوبة لتعيين المسؤولين';
  end if;
  if p_user_id is null then raise exception 'يجب تحديد حساب المسؤول'; end if;
  if p_user_id=auth.uid() then raise exception 'لا يمكن تعيين صلاحيات مسؤول لنفس حساب السوبر أدمن'; end if;
  select role into v_target_role from public.profiles where id=p_user_id;
  if v_target_role is null then raise exception 'الحساب غير موجود'; end if;
  if v_target_role='admin' then raise exception 'لا يمكن منح حساب Super Admin دور مسؤول محدود'; end if;
  if not (coalesce(p_permissions,'{}'::text[]) <@ v_allowed) then
    raise exception 'تتضمن الصلاحيات اختياراً غير مسموح';
  end if;

  insert into public.staff_roles(user_id,permissions,active,assigned_by,updated_at)
  values(p_user_id,coalesce(p_permissions,'{}'::text[]),coalesce(p_active,true),auth.uid(),now())
  on conflict(user_id) do update
    set permissions=excluded.permissions,
        allowed_catalog_items=case
          when 'catalog_grant'=any(excluded.permissions) then public.staff_roles.allowed_catalog_items
          else '{}'::text[]
        end,
        active=excluded.active,assigned_by=excluded.assigned_by,updated_at=now()
  returning * into v_result;

  insert into public.staff_audit_log(staff_user_id,action,target_type,target_id,metadata)
  values(auth.uid(),'assign_staff_permissions','user',p_user_id::text,
    jsonb_build_object('permissions',coalesce(p_permissions,'{}'::text[]),'active',coalesce(p_active,true)));
  return v_result;
end;
$$;
revoke all on function public.assign_staff_permissions(uuid,text[],boolean) from public,anon;
grant execute on function public.assign_staff_permissions(uuid,text[],boolean) to authenticated;
