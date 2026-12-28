alter table public.wallets
  drop constraint if exists wallets_balance_bucket_invariant;
alter table public.wallets
  add constraint wallets_balance_bucket_invariant
  check (
    paid_balance >= 0 and bonus_balance >= 0 and legacy_balance >= 0
    and balance = paid_balance + bonus_balance + legacy_balance
  );
