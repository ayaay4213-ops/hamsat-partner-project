-- HAMSAT Diamond ledger foundation.
-- Additive only: no active exchange rate, no automatic gift awards, no withdrawals.
-- All writes are reserved for reviewed server-side settlement functions.

begin;

create table if not exists public.platform_finance_config (
  id bigint generated always as identity primary key,
  config_key text not null unique,
  status text not null default 'draft'
    check (status in ('draft','active','retired')),
  host_share_percent numeric(5,2),
  platform_share_percent numeric(5,2),
  share_basis text
    check (share_basis in ('net_cash_after_fees','gross_coin_value')),
  diamonds_per_usd numeric(18,4),
  coin_usd_rate numeric(24,12),
  effective_from timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id),
  constraint finance_config_share_pair check (
    (host_share_percent is null and platform_share_percent is null)
    or (
      host_share_percent between 0 and 100
      and platform_share_percent between 0 and 100
      and host_share_percent + platform_share_percent = 100
    )
  ),
  constraint finance_config_active_requires_rates check (
    status <> 'active'
    or (
      host_share_percent is not null
      and platform_share_percent is not null
      and share_basis is not null
      and diamonds_per_usd is not null and diamonds_per_usd > 0
      and coin_usd_rate is not null and coin_usd_rate > 0
      and effective_from is not null
    )
  )
);

create table if not exists public.host_diamond_ledger (
  id bigint generated always as identity primary key,
  host_user_id uuid not null references auth.users(id) on delete restrict,
  entry_type text not null
    check (entry_type in ('gift_share','reversal','manual_adjustment')),
  diamonds bigint not null check (diamonds <> 0),
  source_kind text not null,
  source_id text not null,
  idempotency_key text not null unique,
  related_entry_id bigint references public.host_diamond_ledger(id),
  config_id bigint references public.platform_finance_config(id),
  gross_coins bigint check (gross_coins is null or gross_coins >= 0),
  net_cash_minor bigint check (net_cash_minor is null or net_cash_minor >= 0),
  currency_code text,
  host_share_percent numeric(5,2)
    check (host_share_percent is null or host_share_percent between 0 and 100),
  share_basis text
    check (share_basis is null or share_basis in ('net_cash_after_fees','gross_coin_value')),
  description text,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id),
  constraint diamond_entry_sign check (
    (entry_type = 'gift_share' and diamonds > 0)
    or (entry_type = 'reversal' and diamonds < 0)
    or entry_type = 'manual_adjustment'
  )
);

create unique index if not exists host_diamond_one_gift_award_per_source
  on public.host_diamond_ledger(source_kind, source_id)
  where entry_type = 'gift_share';

create index if not exists host_diamond_ledger_host_created_idx
  on public.host_diamond_ledger(host_user_id, created_at desc, id desc);

create index if not exists host_diamond_ledger_source_idx
  on public.host_diamond_ledger(source_kind, source_id);

alter table public.platform_finance_config enable row level security;
alter table public.host_diamond_ledger enable row level security;

drop policy if exists hamsat_finance_config_admin_read
  on public.platform_finance_config;
create policy hamsat_finance_config_admin_read
  on public.platform_finance_config
  for select to authenticated
  using (public.is_admin());

drop policy if exists hamsat_diamond_ledger_owner_admin_read
  on public.host_diamond_ledger;
create policy hamsat_diamond_ledger_owner_admin_read
  on public.host_diamond_ledger
  for select to authenticated
  using (host_user_id = (select auth.uid()) or public.is_admin());

revoke all on public.platform_finance_config from public, anon, authenticated;
revoke all on public.host_diamond_ledger from public, anon, authenticated;
grant select on public.platform_finance_config to authenticated;
grant select on public.host_diamond_ledger to authenticated;
grant all on public.platform_finance_config to service_role;
grant all on public.host_diamond_ledger to service_role;
grant usage, select on all sequences in schema public to service_role;

commit;

-- Intentionally no seed row: the 70/30 split, its calculation basis,
-- Diamonds/USD conversion, and paid Coins/USD mapping remain draft decisions.
-- No gift RPC writes to this ledger until its source economics are approved.
