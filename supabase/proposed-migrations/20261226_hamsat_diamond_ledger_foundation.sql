-- PROPOSAL ONLY — DO NOT APPLY TO PRODUCTION YET.
-- HAMSAT diamond accounting foundation.
-- This file is deliberately outside supabase/migrations until gift pricing,
-- payment settlement and payout conversion have been verified and approved.

begin;

create table if not exists public.platform_finance_config (
  id bigint generated always as identity primary key,
  config_key text not null unique,
  status text not null default 'draft' check (status in ('draft','active','retired')),
  host_share_percent numeric(5,2) not null check (host_share_percent between 0 and 100),
  platform_share_percent numeric(5,2) not null check (platform_share_percent between 0 and 100),
  diamonds_per_usd numeric(18,4) not null check (diamonds_per_usd > 0),
  coin_usd_rate numeric(24,12),
  effective_from timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id),
  constraint finance_config_share_total check (host_share_percent + platform_share_percent = 100),
  constraint finance_config_active_requires_rates check (
    status <> 'active' or (coin_usd_rate is not null and coin_usd_rate > 0 and effective_from is not null)
  )
);

-- Append-only source ledger: one source event can produce at most one host award.
create table if not exists public.host_diamond_ledger (
  id bigint generated always as identity primary key,
  host_user_id uuid not null references auth.users(id) on delete restrict,
  entry_type text not null check (entry_type in ('gift_share','reversal','manual_adjustment')),
  diamonds bigint not null check (diamonds <> 0),
  gift_transaction_id bigint,
  source_table text not null,
  source_id text not null,
  config_id bigint references public.platform_finance_config(id),
  gross_coins bigint,
  gross_usd numeric(18,6),
  host_share_percent numeric(5,2),
  description text,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id),
  unique (source_table, source_id, entry_type)
);

create index if not exists host_diamond_ledger_user_created_idx
  on public.host_diamond_ledger(host_user_id, created_at desc);

alter table public.platform_finance_config enable row level security;
alter table public.host_diamond_ledger enable row level security;

drop policy if exists "Users read own diamond ledger" on public.host_diamond_ledger;
create policy "Users read own diamond ledger"
  on public.host_diamond_ledger for select to authenticated
  using (host_user_id = auth.uid() or public.is_admin());

drop policy if exists "Admins read finance config" on public.platform_finance_config;
create policy "Admins read finance config"
  on public.platform_finance_config for select to authenticated
  using (public.is_admin());

drop policy if exists "Admins manage finance config" on public.platform_finance_config;
create policy "Admins manage finance config"
  on public.platform_finance_config for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- No authenticated direct writes to the ledger. A later, reviewed SECURITY DEFINER
-- function will write entries only after the source gift/payment has been validated.
revoke all on public.host_diamond_ledger from anon, authenticated;
grant select on public.host_diamond_ledger to authenticated;
revoke insert, update, delete, truncate, references, trigger
  on public.platform_finance_config from anon, authenticated;
grant select on public.platform_finance_config to authenticated;

commit;

-- Important: no default active conversion rate is inserted.
-- Proposed commercial values for review only:
-- host_share_percent = 70; platform_share_percent = 30;
-- diamonds_per_usd = 10000 (therefore 100,000 Diamonds = 10 USD).
-- coin_usd_rate must be populated only from the approved live top-up package economics.
-- Do not enable host withdrawal until Diamond balance reservation and payout settlement
-- are implemented atomically with idempotent source references.
