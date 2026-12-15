-- HAMSAT: independent daily rewards for each room.
-- A member may claim once per UTC calendar day in EACH room. This is separate
-- from wallets.daily_claimed_at and public.claim_daily_reward().

create table if not exists public.room_daily_reward_settings (
  singleton boolean primary key default true check (singleton),
  reward_amount bigint not null default 10 check (reward_amount between 1 and 10000),
  active boolean not null default true,
  updated_at timestamptz not null default now()
);

insert into public.room_daily_reward_settings(singleton, reward_amount, active)
values (true, 10, true)
on conflict (singleton) do nothing;

alter table public.room_daily_reward_settings enable row level security;
drop policy if exists "Authenticated users read room daily reward settings" on public.room_daily_reward_settings;
create policy "Authenticated users read room daily reward settings"
  on public.room_daily_reward_settings for select to authenticated using (true);
drop policy if exists "Admins manage room daily reward settings" on public.room_daily_reward_settings;
create policy "Admins manage room daily reward settings"
  on public.room_daily_reward_settings for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

grant select on public.room_daily_reward_settings to authenticated;
grant insert, update, delete on public.room_daily_reward_settings to authenticated;

create table if not exists public.room_daily_reward_claims (
  room_id uuid not null references public.rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  claim_date date not null,
  amount bigint not null check (amount > 0),
  claimed_at timestamptz not null default now(),
  primary key (room_id, user_id, claim_date)
);

create index if not exists room_daily_reward_claims_user_date_idx
  on public.room_daily_reward_claims(user_id, claim_date desc);

alter table public.room_daily_reward_claims enable row level security;
drop policy if exists "Users read their room daily reward claims" on public.room_daily_reward_claims;
create policy "Users read their room daily reward claims"
  on public.room_daily_reward_claims for select to authenticated
  using (auth.uid() = user_id);

grant select on public.room_daily_reward_claims to authenticated;
revoke insert, update, delete, truncate, references, trigger
  on public.room_daily_reward_claims from anon, authenticated;

-- Preserve every existing ledger type and add the independent room reward type.
alter table public.wallet_transactions
  drop constraint if exists wallet_transactions_transaction_type_check;
alter table public.wallet_transactions
  add constraint wallet_transactions_transaction_type_check
  check (transaction_type in (
    'welcome',
    'daily_reward',
    'gift_sent',
    'gift_received',
    'admin_adjustment',
    'shop_purchase',
    'room_bomb_reward',
    'agency_topup',
    'lucky_gift_reward',
    'room_daily_reward'
  ));

create or replace function public.get_room_daily_reward_status(p_room_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_today date := (timezone('utc', now()))::date;
  v_amount bigint := 10;
  v_active boolean := true;
  v_claimed boolean := false;
begin
  if v_user is null then
    raise exception 'يجب تسجيل الدخول أولاً';
  end if;
  if p_room_id is null or not private.is_room_member(p_room_id) then
    raise exception 'يجب الانضمام إلى الغرفة أولاً';
  end if;

  select reward_amount, active
    into v_amount, v_active
    from public.room_daily_reward_settings
   where singleton = true;

  select exists (
    select 1 from public.room_daily_reward_claims
     where room_id = p_room_id
       and user_id = v_user
       and claim_date = v_today
  ) into v_claimed;

  return jsonb_build_object(
    'room_id', p_room_id,
    'amount', coalesce(v_amount, 10),
    'active', coalesce(v_active, true),
    'claimed', v_claimed,
    'claim_date', v_today
  );
end;
$$;

create or replace function public.claim_room_daily_reward(p_room_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_today date := (timezone('utc', now()))::date;
  v_amount bigint := 10;
  v_active boolean := true;
  v_claim_id uuid;
  v_balance bigint;
begin
  if v_user is null then
    raise exception 'يجب تسجيل الدخول أولاً';
  end if;
  if p_room_id is null or not private.is_room_member(p_room_id) then
    raise exception 'يجب الانضمام إلى الغرفة أولاً';
  end if;

  select reward_amount, active
    into v_amount, v_active
    from public.room_daily_reward_settings
   where singleton = true
   for share;

  if not coalesce(v_active, true) then
    raise exception 'مكافأة الغرفة اليومية متوقفة حالياً';
  end if;
  v_amount := coalesce(v_amount, 10);

  -- The composite primary key is the authoritative once-per-day guard.
  insert into public.room_daily_reward_claims(room_id, user_id, claim_date, amount)
  values (p_room_id, v_user, v_today, v_amount)
  on conflict (room_id, user_id, claim_date) do nothing
  returning room_id into v_claim_id;

  if v_claim_id is null then
    raise exception 'لقد استلمت مكافأة هذه الغرفة اليوم بالفعل';
  end if;

  insert into public.wallets(user_id, balance)
  values (v_user, 0)
  on conflict (user_id) do nothing;

  update public.wallets
     set balance = balance + v_amount,
         updated_at = now()
   where user_id = v_user
   returning balance into v_balance;

  insert into public.wallet_transactions(user_id, amount, transaction_type, label)
  values (v_user, v_amount, 'room_daily_reward', 'مكافأة يومية من الغرفة');

  return jsonb_build_object(
    'room_id', p_room_id,
    'amount', v_amount,
    'balance', v_balance,
    'claim_date', v_today
  );
end;
$$;

revoke all on function public.get_room_daily_reward_status(uuid) from public, anon;
grant execute on function public.get_room_daily_reward_status(uuid) to authenticated;
revoke all on function public.claim_room_daily_reward(uuid) from public, anon;
grant execute on function public.claim_room_daily_reward(uuid) to authenticated;
