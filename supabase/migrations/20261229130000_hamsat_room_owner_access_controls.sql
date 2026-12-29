-- HAMSAT room access controls, seat locks, room bans and room moderators.
alter table public.rooms
  add column if not exists is_locked boolean not null default false,
  add column if not exists password_hash text;

create table if not exists public.room_locked_seats (
  room_id uuid not null references public.rooms(id) on delete cascade,
  seat_no smallint not null check (seat_no between 1 and 30),
  locked_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  primary key (room_id, seat_no)
);
alter table public.room_locked_seats enable row level security;
revoke all on public.room_locked_seats from anon, authenticated;

create table if not exists public.room_member_bans (
  room_id uuid not null references public.rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  banned_by uuid not null references auth.users(id) on delete restrict,
  reason text not null default '',
  created_at timestamptz not null default now(),
  primary key (room_id, user_id),
  check (char_length(reason) <= 300)
);
alter table public.room_member_bans enable row level security;
revoke all on public.room_member_bans from anon, authenticated;

create table if not exists public.room_moderators (
  room_id uuid not null references public.rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  permissions text[] not null default array['moderate_members','manage_seats']::text[],
  assigned_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  primary key (room_id, user_id),
  check (user_id <> assigned_by or cardinality(permissions) > 0),
  check (permissions <@ array['moderate_members','manage_seats','manage_access']::text[])
);
alter table public.room_moderators enable row level security;
revoke all on public.room_moderators from anon, authenticated;

drop function if exists public.join_room_presence(uuid);
create function public.join_room_presence(p_room_id uuid, p_password text default null)
returns boolean language plpgsql security definer set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_room public.rooms%rowtype;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
  perform pg_advisory_xact_lock(hashtextextended(v_user::text, 0));
  if not exists (
    select 1 from auth.users u join public.profiles p on p.id=u.id
    where u.id=v_user and not coalesce(u.is_anonymous,false)
      and (u.email_confirmed_at is not null or u.phone_confirmed_at is not null)
      and u.deleted_at is null and (u.banned_until is null or u.banned_until<=now())
      and not coalesce(p.is_banned,false)
  ) then raise exception 'يجب توثيق وسيلة الاتصال للحساب قبل دخول الغرف'; end if;
  select * into v_room from public.rooms where id=p_room_id;
  if not found then raise exception 'الغرفة غير موجودة'; end if;
  if exists(select 1 from public.room_member_bans b where b.room_id=p_room_id and b.user_id=v_user) then
    raise exception 'تم منعك من دخول هذه الغرفة';
  end if;
  if v_room.is_locked and v_room.owner_id<>v_user then
    if v_room.password_hash is null then raise exception 'الغرفة مغلقة حالياً'; end if;
    if p_password is null or extensions.crypt(p_password,v_room.password_hash)<>v_room.password_hash then
      raise exception 'كلمة مرور الغرفة غير صحيحة';
    end if;
  end if;
  delete from public.room_seats where user_id=v_user and room_id<>p_room_id;
  delete from public.room_members where user_id=v_user and room_id<>p_room_id;
  insert into public.room_members(room_id,user_id,last_seen_at) values(p_room_id,v_user,now())
    on conflict(room_id,user_id) do update set last_seen_at=excluded.last_seen_at;
  return true;
end;
$$;
revoke all on function public.join_room_presence(uuid,text) from public, anon;
grant execute on function public.join_room_presence(uuid,text) to authenticated;

create or replace function public.request_room_seat(p_room_id uuid,p_seat_no integer)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare v_user uuid := (select auth.uid()); v_owner uuid; v_limit integer;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
  if p_room_id is null or p_seat_no is null or p_seat_no<1 then raise exception 'رقم مقعد المايك غير صالح'; end if;
  select r.owner_id,r.seat_limit into v_owner,v_limit from public.rooms r where r.id=p_room_id for update;
  if not found then raise exception 'الغرفة غير موجودة'; end if;
  if p_seat_no>v_limit then raise exception 'هذا المقعد غير متاح في إعدادات الغرفة'; end if;
  if not private.is_room_member(p_room_id) then raise exception 'انضمي إلى الغرفة أولاً قبل حجز المايك'; end if;
  if p_seat_no=1 and v_owner<>v_user then raise exception 'المقعد الأول مخصص لمضيف الغرفة'; end if;
  if exists(select 1 from public.room_locked_seats l where l.room_id=p_room_id and l.seat_no=p_seat_no) and v_owner<>v_user then
    raise exception 'هذا المقعد مغلق من مضيف الغرفة';
  end if;
  if exists(select 1 from public.room_seats s where s.room_id=p_room_id and s.seat_no=p_seat_no and s.user_id<>v_user) then
    raise exception 'هذا المقعد محجوز بالفعل';
  end if;
  delete from public.room_seats where room_id=p_room_id and user_id=v_user;
  insert into public.room_seats(room_id,seat_no,user_id) values(p_room_id,p_seat_no,v_user);
  return jsonb_build_object('success',true,'room_id',p_room_id,'seat_no',p_seat_no);
end;
$$;
revoke all on function public.request_room_seat(uuid,integer) from public, anon;
grant execute on function public.request_room_seat(uuid,integer) to authenticated;

create or replace function public.hash_room_access_password(p_password text)
returns text language sql security invoker set search_path = ''
as $$ select extensions.crypt(p_password,extensions.gen_salt('bf',12)); $$;
revoke all on function public.hash_room_access_password(text) from public, anon, authenticated;
grant execute on function public.hash_room_access_password(text) to service_role;

create or replace function public.admin_set_room_access(p_room_id uuid,p_is_locked boolean,p_password text default null)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare v_hash text;
begin
  if p_is_locked then
    if p_password is null or char_length(p_password)<4 or char_length(p_password)>64 then
      raise exception 'كلمة المرور يجب أن تكون بين 4 و64 حرفاً';
    end if;
    v_hash:=extensions.crypt(p_password,extensions.gen_salt('bf',12));
  else v_hash:=null; end if;
  update public.rooms set is_locked=p_is_locked,password_hash=v_hash where id=p_room_id;
  if not found then raise exception 'الغرفة غير موجودة'; end if;
  return jsonb_build_object('success',true,'is_locked',p_is_locked);
end;
$$;
revoke all on function public.admin_set_room_access(uuid,boolean,text) from public, anon, authenticated;
grant execute on function public.admin_set_room_access(uuid,boolean,text) to service_role;
