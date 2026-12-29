
create table if not exists private.room_access_secrets (
  room_id uuid primary key references public.rooms(id) on delete cascade,
  password_hash text not null,
  updated_at timestamptz not null default now()
);
alter table private.room_access_secrets enable row level security;
revoke all on private.room_access_secrets from public, anon, authenticated;

alter table public.rooms drop column if exists password_hash;

create or replace function public.join_room_presence(p_room_id uuid, p_password text default null)
returns boolean language plpgsql security definer set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_room public.rooms%rowtype;
  v_password_hash text;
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
    select s.password_hash into v_password_hash from private.room_access_secrets s where s.room_id=p_room_id;
    if v_password_hash is null then raise exception 'الغرفة مغلقة حالياً'; end if;
    if p_password is null or extensions.crypt(p_password,v_password_hash)<>v_password_hash then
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

create or replace function public.admin_set_room_access(p_room_id uuid,p_is_locked boolean,p_password text default null)
returns jsonb language plpgsql security definer set search_path = ''
as $$
begin
  if p_is_locked then
    if p_password is null or char_length(p_password)<4 or char_length(p_password)>64 then
      raise exception 'كلمة المرور يجب أن تكون بين 4 و64 حرفاً';
    end if;
    insert into private.room_access_secrets(room_id,password_hash,updated_at)
    values(p_room_id,extensions.crypt(p_password,extensions.gen_salt('bf',12)),now())
    on conflict(room_id) do update set password_hash=excluded.password_hash,updated_at=excluded.updated_at;
  else
    delete from private.room_access_secrets where room_id=p_room_id;
  end if;
  update public.rooms set is_locked=p_is_locked where id=p_room_id;
  if not found then raise exception 'الغرفة غير موجودة'; end if;
  return jsonb_build_object('success',true,'is_locked',p_is_locked);
end;
$$;
revoke all on function public.admin_set_room_access(uuid,boolean,text) from public, anon, authenticated;
grant execute on function public.admin_set_room_access(uuid,boolean,text) to service_role;
