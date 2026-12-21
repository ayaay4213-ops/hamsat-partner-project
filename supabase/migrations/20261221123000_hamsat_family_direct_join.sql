create table if not exists public.families (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 2 and 40),
  invite_code text not null unique,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  member_limit integer not null default 50 check (member_limit between 2 and 50),
  created_at timestamptz not null default now()
);

create table if not exists public.family_members (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families(id) on delete cascade,
  user_id uuid not null unique references public.profiles(id) on delete cascade,
  member_role text not null default 'member' check (member_role in ('owner','member')),
  joined_at timestamptz not null default now(),
  unique (family_id, user_id)
);
create index if not exists family_members_family_id_idx on public.family_members(family_id);

alter table public.families enable row level security;
alter table public.family_members enable row level security;

create or replace function public.is_family_member(p_family_id uuid)
returns boolean language sql stable security definer set search_path = public
as $$
  select exists (select 1 from public.family_members fm
    where fm.family_id = p_family_id and fm.user_id = auth.uid());
$$;
revoke all on function public.is_family_member(uuid) from public, anon;
grant execute on function public.is_family_member(uuid) to authenticated;

drop policy if exists families_read_for_members on public.families;
create policy families_read_for_members on public.families
for select to authenticated using (public.is_family_member(id));
drop policy if exists family_members_read_for_family on public.family_members;
create policy family_members_read_for_family on public.family_members
for select to authenticated using (public.is_family_member(family_id));

revoke all on public.families from anon, authenticated;
revoke all on public.family_members from anon, authenticated;
grant select on public.families to authenticated;
grant select on public.family_members to authenticated;

create or replace function public.create_family(p_name text)
returns jsonb language plpgsql security definer set search_path = public, extensions
as $$
declare
  v_user uuid := auth.uid();
  v_family public.families%rowtype;
  v_code text;
  v_attempt integer := 0;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
  if char_length(btrim(coalesce(p_name,''))) not between 2 and 40 then
    raise exception 'اسم العائلة يجب أن يكون بين حرفين و40 حرفاً';
  end if;
  if exists (select 1 from public.family_members where user_id = v_user) then
    raise exception 'أنت عضو في عائلة بالفعل';
  end if;
  loop
    v_code := upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 10));
    begin
      insert into public.families(name, invite_code, owner_id)
      values (btrim(p_name), v_code, v_user) returning * into v_family;
      exit;
    exception when unique_violation then
      v_attempt := v_attempt + 1;
      if v_attempt > 5 then raise exception 'تعذر إنشاء كود فريد، حاول مجدداً'; end if;
    end;
  end loop;
  insert into public.family_members(family_id, user_id, member_role)
  values (v_family.id, v_user, 'owner');
  return jsonb_build_object('id',v_family.id,'name',v_family.name,
    'invite_code',v_family.invite_code,'owner_id',v_family.owner_id,
    'member_limit',v_family.member_limit,'member_count',1);
end;
$$;

create or replace function public.join_family_by_code(p_code text)
returns jsonb language plpgsql security definer set search_path = public, extensions
as $$
declare
  v_user uuid := auth.uid();
  v_family public.families%rowtype;
  v_count integer;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
  if char_length(btrim(coalesce(p_code,''))) < 6 then raise exception 'كود العائلة غير صحيح'; end if;
  if exists (select 1 from public.family_members where user_id = v_user) then
    raise exception 'أنت عضو في عائلة بالفعل';
  end if;
  select * into v_family from public.families
    where invite_code = upper(btrim(p_code)) for update;
  if not found then raise exception 'لم يتم العثور على عائلة بهذا الكود'; end if;
  select count(*) into v_count from public.family_members where family_id = v_family.id;
  if v_count >= v_family.member_limit then raise exception 'اكتمل عدد أعضاء هذه العائلة'; end if;
  insert into public.family_members(family_id, user_id, member_role)
    values (v_family.id, v_user, 'member');
  return jsonb_build_object('id',v_family.id,'name',v_family.name,
    'invite_code',v_family.invite_code,'owner_id',v_family.owner_id,
    'member_limit',v_family.member_limit,'member_count',v_count + 1);
end;
$$;

create or replace function public.get_my_family()
returns jsonb language plpgsql security definer set search_path = public, extensions
as $$
declare
  v_user uuid := auth.uid();
  v_family public.families%rowtype;
  v_count integer;
  v_members jsonb;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
  select f.* into v_family from public.families f
    join public.family_members fm on fm.family_id = f.id
    where fm.user_id = v_user limit 1;
  if not found then return null; end if;
  select count(*) into v_count from public.family_members where family_id = v_family.id;
  select coalesce(jsonb_agg(jsonb_build_object(
    'user_id',fm.user_id,'member_role',fm.member_role,'joined_at',fm.joined_at,
    'display_name',p.display_name,'public_id',p.public_id,'avatar_url',p.avatar_url
  ) order by (fm.member_role = 'owner') desc, fm.joined_at asc), '[]'::jsonb)
  into v_members from public.family_members fm
  join public.profiles p on p.id = fm.user_id where fm.family_id = v_family.id;
  return jsonb_build_object('id',v_family.id,'name',v_family.name,
    'invite_code',v_family.invite_code,'owner_id',v_family.owner_id,
    'member_limit',v_family.member_limit,'member_count',v_count,'members',v_members);
end;
$$;

revoke all on function public.create_family(text) from public, anon;
revoke all on function public.join_family_by_code(text) from public, anon;
revoke all on function public.get_my_family() from public, anon;
grant execute on function public.create_family(text) to authenticated;
grant execute on function public.join_family_by_code(text) to authenticated;
grant execute on function public.get_my_family() to authenticated;

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.families;
    alter publication supabase_realtime add table public.family_members;
  end if;
exception when duplicate_object then null;
end $$;
