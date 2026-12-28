-- HAMSAT wallet balance buckets foundation.
-- Historical balances are preserved as legacy/unclassified; no paid balance is inferred.
alter table public.wallets
  add column if not exists paid_balance bigint not null default 0,
  add column if not exists bonus_balance bigint not null default 0,
  add column if not exists legacy_balance bigint not null default 0;

update public.wallets
set legacy_balance = balance,
    paid_balance = 0,
    bonus_balance = 0
where paid_balance = 0 and bonus_balance = 0 and legacy_balance = 0 and balance <> 0;

create or replace function private.sync_wallet_balance_buckets()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_delta bigint;
  v_take bigint;
begin
  if tg_op = 'INSERT' then
    if new.paid_balance <> 0 or new.bonus_balance <> 0 or new.legacy_balance <> 0 then
      new.balance := new.paid_balance + new.bonus_balance + new.legacy_balance;
    else
      new.legacy_balance := new.balance;
    end if;
    return new;
  end if;

  if new.paid_balance is distinct from old.paid_balance
     or new.bonus_balance is distinct from old.bonus_balance
     or new.legacy_balance is distinct from old.legacy_balance then
    if new.paid_balance < 0 or new.bonus_balance < 0 or new.legacy_balance < 0 then
      raise exception 'رصيد المحفظة لا يمكن أن يكون سالباً';
    end if;
    new.balance := new.paid_balance + new.bonus_balance + new.legacy_balance;
    return new;
  end if;

  if new.balance is distinct from old.balance then
    v_delta := new.balance - old.balance;
    if v_delta > 0 then
      new.legacy_balance := old.legacy_balance + v_delta;
    elsif v_delta < 0 then
      v_delta := -v_delta;
      v_take := least(new.bonus_balance, v_delta);
      new.bonus_balance := new.bonus_balance - v_take;
      v_delta := v_delta - v_take;
      v_take := least(new.legacy_balance, v_delta);
      new.legacy_balance := new.legacy_balance - v_take;
      v_delta := v_delta - v_take;
      v_take := least(new.paid_balance, v_delta);
      new.paid_balance := new.paid_balance - v_take;
      v_delta := v_delta - v_take;
      if v_delta > 0 then raise exception 'رصيد المحفظة غير كافٍ'; end if;
    end if;
  end if;
  if new.paid_balance < 0 or new.bonus_balance < 0 or new.legacy_balance < 0 then
    raise exception 'رصيد المحفظة لا يمكن أن يكون سالباً';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_sync_wallet_balance_buckets on public.wallets;
create trigger trg_sync_wallet_balance_buckets
before insert or update of balance, paid_balance, bonus_balance, legacy_balance
on public.wallets
for each row execute function private.sync_wallet_balance_buckets();

comment on column public.wallets.paid_balance is 'Coins from verified paid topups only; do not populate from legacy records.';
comment on column public.wallets.bonus_balance is 'Non-cashable bonus Coins and rewards.';
comment on column public.wallets.legacy_balance is 'Historical or not-yet-classified balance preserved without assuming paid origin.';
