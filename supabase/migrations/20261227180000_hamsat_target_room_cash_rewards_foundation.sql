-- HAMSAT finance foundation: targets, room cash, host levels and rewards.
-- Additive only. No wallet mutation, payouts, active rates, or automatic gift settlement.
begin;

create table if not exists public.hamsat_host_level_config (
  level_no smallint primary key check (level_no between 1 and 19),
  level_code text not null unique,
  level_name_ar text not null,
  target_points bigint,
  reward_usd numeric(14,2),
  status text not null default 'draft' check (status in ('draft','active','retired')),
  effective_from timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (target_points is null or target_points > 0),
  check (reward_usd is null or reward_usd >= 0),
  check (status <> 'active' or (target_points is not null and reward_usd is not null and effective_from is not null))
);

insert into public.hamsat_host_level_config(level_no,level_code,level_name_ar)
values
 (1,'H01','مبتدئ 1'),(2,'H02','مبتدئ 2'),(3,'H03','مبتدئ 3'),
 (4,'H04','برونزي 1'),(5,'H05','برونزي 2'),(6,'H06','برونزي 3'),
 (7,'H07','فضي 1'),(8,'H08','فضي 2'),(9,'H09','فضي 3'),
 (10,'H10','ذهبي 1'),(11,'H11','ذهبي 2'),(12,'H12','ذهبي 3'),
 (13,'H13','بلاتيني 1'),(14,'H14','بلاتيني 2'),(15,'H15','بلاتيني 3'),
 (16,'H16','ماسي 1'),(17,'H17','ماسي 2'),(18,'H18','ماسي 3'),
 (19,'H19','نخبة')
on conflict (level_no) do nothing;

create table if not exists public.hamsat_host_target_cycles (
  id uuid primary key default gen_random_uuid(),
  host_user_id uuid not null references auth.users(id) on delete restrict,
  period_kind text not null check (period_kind in ('daily','weekly','monthly','custom')),
  period_start timestamptz not null,
  period_end timestamptz not null,
  target_points bigint not null check (target_points > 0),
  achieved_points bigint not null default 0 check (achieved_points >= 0),
  status text not null default 'draft' check (status in ('draft','open','closed','cancelled')),
  level_no smallint references public.hamsat_host_level_config(level_no),
  closed_at timestamptz,
  closed_by uuid references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  check (period_end > period_start),
  check ((status = 'closed' and closed_at is not null) or status <> 'closed'),
  unique(host_user_id, period_kind, period_start, period_end)
);
create index if not exists hamsat_host_target_cycles_host_period_idx
 on public.hamsat_host_target_cycles(host_user_id, period_start desc);

create table if not exists public.hamsat_host_target_entries (
  id bigint generated always as identity primary key,
  cycle_id uuid not null references public.hamsat_host_target_cycles(id) on delete restrict,
  host_user_id uuid not null references auth.users(id) on delete restrict,
  room_id uuid not null,
  room_event_id bigint not null,
  gift_id text not null,
  gift_category text not null,
  gift_value_coins bigint not null check (gift_value_coins > 0),
  target_percent numeric(5,2) not null check (target_percent between 0 and 100),
  target_points bigint not null check (target_points >= 0),
  entry_kind text not null default 'gift' check (entry_kind in ('gift','reversal','manual_adjustment')),
  related_entry_id bigint references public.hamsat_host_target_entries(id) on delete restrict,
  idempotency_key text not null unique,
  created_at timestamptz not null default now(),
  unique(room_event_id, host_user_id, entry_kind)
);
create index if not exists hamsat_host_target_entries_host_created_idx
 on public.hamsat_host_target_entries(host_user_id, created_at desc);
create index if not exists hamsat_host_target_entries_cycle_idx
 on public.hamsat_host_target_entries(cycle_id, created_at);

create table if not exists public.hamsat_room_cash_ledger (
  id bigint generated always as identity primary key,
  room_id uuid not null,
  room_owner_user_id uuid not null references auth.users(id) on delete restrict,
  room_event_id bigint not null,
  source_gift_value_coins bigint not null check (source_gift_value_coins > 0),
  owner_percent numeric(5,2) not null default 4.00 check (owner_percent between 0 and 100),
  amount_coins bigint not null check (amount_coins >= 0),
  entry_kind text not null default 'gift_share' check (entry_kind in ('gift_share','reversal','manual_adjustment')),
  related_entry_id bigint references public.hamsat_room_cash_ledger(id) on delete restrict,
  idempotency_key text not null unique,
  created_at timestamptz not null default now(),
  unique(room_event_id, room_owner_user_id, entry_kind)
);
create index if not exists hamsat_room_cash_owner_created_idx
 on public.hamsat_room_cash_ledger(room_owner_user_id, created_at desc);
create index if not exists hamsat_room_cash_room_created_idx
 on public.hamsat_room_cash_ledger(room_id, created_at desc);

create table if not exists public.hamsat_host_reward_ledger (
  id bigint generated always as identity primary key,
  host_user_id uuid not null references auth.users(id) on delete restrict,
  cycle_id uuid not null references public.hamsat_host_target_cycles(id) on delete restrict,
  level_no smallint references public.hamsat_host_level_config(level_no),
  amount_usd numeric(14,2) not null check (amount_usd >= 0),
  currency_code text not null default 'USD' check (currency_code = 'USD'),
  status text not null default 'pending_review' check (status in ('pending_review','approved','paid','reversed','rejected')),
  source_key text not null unique,
  approved_by uuid references auth.users(id) on delete restrict,
  approved_at timestamptz,
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  check (status not in ('approved','paid') or (approved_by is not null and approved_at is not null)),
  check (status <> 'paid' or paid_at is not null)
);
create index if not exists hamsat_host_reward_ledger_host_idx
 on public.hamsat_host_reward_ledger(host_user_id, created_at desc);

alter table public.hamsat_host_level_config enable row level security;
alter table public.hamsat_host_target_cycles enable row level security;
alter table public.hamsat_host_target_entries enable row level security;
alter table public.hamsat_room_cash_ledger enable row level security;
alter table public.hamsat_host_reward_ledger enable row level security;

drop policy if exists hamsat_host_levels_admin_read on public.hamsat_host_level_config;
create policy hamsat_host_levels_admin_read on public.hamsat_host_level_config
 for select to authenticated using (public.is_admin());

drop policy if exists hamsat_target_cycles_owner_read on public.hamsat_host_target_cycles;
create policy hamsat_target_cycles_owner_read on public.hamsat_host_target_cycles
 for select to authenticated using (host_user_id = (select auth.uid()) or public.is_admin());

drop policy if exists hamsat_target_entries_owner_read on public.hamsat_host_target_entries;
create policy hamsat_target_entries_owner_read on public.hamsat_host_target_entries
 for select to authenticated using (host_user_id = (select auth.uid()) or public.is_admin());

drop policy if exists hamsat_room_cash_owner_read on public.hamsat_room_cash_ledger;
create policy hamsat_room_cash_owner_read on public.hamsat_room_cash_ledger
 for select to authenticated using (room_owner_user_id = (select auth.uid()) or public.is_admin());

drop policy if exists hamsat_host_reward_owner_read on public.hamsat_host_reward_ledger;
create policy hamsat_host_reward_owner_read on public.hamsat_host_reward_ledger
 for select to authenticated using (host_user_id = (select auth.uid()) or public.is_admin());

revoke all on public.hamsat_host_level_config, public.hamsat_host_target_cycles,
 public.hamsat_host_target_entries, public.hamsat_room_cash_ledger,
 public.hamsat_host_reward_ledger from anon, authenticated;
grant select on public.hamsat_host_target_cycles, public.hamsat_host_target_entries,
 public.hamsat_room_cash_ledger, public.hamsat_host_reward_ledger to authenticated;
grant select on public.hamsat_host_level_config to authenticated;
grant select, insert, update on public.hamsat_host_target_cycles to service_role;
grant select, insert on public.hamsat_host_level_config, public.hamsat_host_target_entries,
 public.hamsat_room_cash_ledger, public.hamsat_host_reward_ledger to service_role;

revoke update, delete, truncate, references, trigger on public.hamsat_host_target_entries,
 public.hamsat_room_cash_ledger, public.hamsat_host_reward_ledger from service_role;
revoke delete, truncate, references, trigger on public.hamsat_host_target_cycles from service_role;

commit;