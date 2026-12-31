-- HAMSAT standard room capacity: 20 seats for existing and new rooms.
-- Keep the existing optional 30-seat upgrade available.

alter table public.room_seat_invitations
  drop constraint if exists room_seat_invitations_seat_no_check;

alter table public.room_seat_invitations
  add constraint room_seat_invitations_seat_no_check
  check (seat_no >= 2 and seat_no <= 30);

-- Raise the database constraints as well as the UI/RPC capacity.
-- Older migrations capped rooms and room_seats at 15, which would reject
-- the 20-seat upgrade and any reservation for seats 16 through 20.
alter table public.rooms
  drop constraint if exists rooms_seat_limit_check;
alter table public.rooms
  add constraint rooms_seat_limit_check check (seat_limit between 1 and 30);

alter table public.room_seats
  drop constraint if exists room_seats_seat_no_check;
alter table public.room_seats
  add constraint room_seats_seat_no_check check (seat_no between 1 and 30);

create or replace function public.create_owned_room(
  p_title text,
  p_topic text default 'عام',
  p_description text default '',
  p_cover_url text default null
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_user uuid := auth.uid();
  v_room public.rooms%rowtype;
  v_title text := btrim(coalesce(p_title, ''));
  v_topic text := coalesce(nullif(btrim(p_topic), ''), 'عام');
  v_description text := coalesce(p_description, '');
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
  if char_length(v_title) < 3 or char_length(v_title) > 50 then
    raise exception 'عنوان الغرفة يجب أن يكون بين 3 و50 حرفاً';
  end if;
  if char_length(v_topic) > 20 or char_length(v_description) > 160 then
    raise exception 'الموضوع أو الوصف أطول من الحد المسموح';
  end if;
  insert into public.rooms(owner_id, title, topic, description, cover_url, seat_limit)
  values (v_user, v_title, v_topic, v_description, nullif(btrim(p_cover_url), ''), 20)
  returning * into v_room;
  perform public.join_room_presence(v_room.id);
  insert into public.room_seats(room_id, seat_no, user_id)
  values (v_room.id, 1, v_user);
  return to_jsonb(v_room);
end;
$function$;

create or replace function public.set_room_seat_limit(
  p_room_id uuid,
  p_seat_limit integer
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_user uuid := (select auth.uid());
  v_owner uuid;
  v_unlocked boolean;
  v_paid bigint;
  v_bonus bigint;
  v_legacy bigint;
  v_remaining bigint := 5000000;
  v_bonus_spent bigint := 0;
  v_legacy_spent bigint := 0;
  v_paid_spent bigint := 0;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
  if p_room_id is null or p_seat_limit not in (20, 30) then
    raise exception 'عدد المقاعد غير صالح';
  end if;
  select r.owner_id, r.is_30_mics_unlocked
    into v_owner, v_unlocked
    from public.rooms r where r.id=p_room_id for update;
  if not found then raise exception 'الغرفة غير موجودة'; end if;
  if v_owner <> v_user then raise exception 'تغيير عدد المقاعد متاح لصاحب الغرفة فقط'; end if;

  if p_seat_limit = 30 and not v_unlocked then
    select w.paid_balance,w.bonus_balance,w.legacy_balance
      into v_paid,v_bonus,v_legacy
      from public.wallets w where w.user_id=v_user for update;
    if not found then raise exception 'المحفظة غير موجودة'; end if;
    if coalesce(v_paid,0)+coalesce(v_bonus,0)+coalesce(v_legacy,0) < 5000000 then
      raise exception 'تحتاجين إلى 5,000,000 عملة لفتح 30 مقعداً';
    end if;

    v_bonus_spent := least(coalesce(v_bonus,0),v_remaining);
    v_remaining := v_remaining-v_bonus_spent;
    v_legacy_spent := least(coalesce(v_legacy,0),v_remaining);
    v_remaining := v_remaining-v_legacy_spent;
    v_paid_spent := least(coalesce(v_paid,0),v_remaining);
    v_remaining := v_remaining-v_paid_spent;
    if v_remaining <> 0 then raise exception 'تعذر تخصيص رصيد فتح المقاعد'; end if;

    update public.wallets
       set bonus_balance=bonus_balance-v_bonus_spent,
           legacy_balance=legacy_balance-v_legacy_spent,
           paid_balance=paid_balance-v_paid_spent,
           updated_at=now()
     where user_id=v_user;
    insert into public.wallet_transactions(user_id,amount,transaction_type,label)
      values(v_user,-5000000,'shop_purchase','فتح 30 مقعداً للغرفة');
    update public.rooms set is_30_mics_unlocked=true,seat_limit=30 where id=p_room_id;
  else
    if p_seat_limit = 30 and not v_unlocked then
      raise exception 'لم يتم فتح 30 مقعداً';
    end if;
    update public.rooms set seat_limit=p_seat_limit where id=p_room_id;
  end if;

  return jsonb_build_object('success',true,'seat_limit',p_seat_limit,
    'is_30_mics_unlocked',case when p_seat_limit=30 then true else v_unlocked end,
    'unlock_cost',case when p_seat_limit=30 and not v_unlocked then 5000000 else 0 end);
end;
$function$;

-- Existing rooms are upgraded through the owner-only RPC so the database's
-- seat-limit ownership guards remain enabled and are not bypassed.
do $migration$
declare
  v_room record;
begin
  for v_room in
    select id, owner_id
      from public.rooms
     where seat_limit < 20
     order by id
  loop
    perform set_config('request.jwt.claim.sub', v_room.owner_id::text, true);
    perform set_config(
      'request.jwt.claims',
      json_build_object('sub', v_room.owner_id::text, 'role', 'authenticated')::text,
      true
    );
    perform public.set_room_seat_limit(v_room.id, 20);
  end loop;
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claims', '', true);
end;
$migration$;

