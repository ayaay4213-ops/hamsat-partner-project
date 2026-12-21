-- Record cash revenue only after an external top-up is explicitly marked paid
-- and carries a verification timestamp. The source tuple makes this idempotent.
create or replace function public.record_verified_external_topup_finance()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'paid' and new.verified_at is not null and new.price_dzd > 0 then
    insert into public.platform_finance_ledger (
      direction,
      category,
      amount_dzd,
      status,
      source_table,
      source_id,
      description,
      external_reference,
      occurred_at,
      confirmed_at
    )
    values (
      'income',
      'verified_topup',
      new.price_dzd,
      'confirmed',
      'external_topup_orders',
      new.id::text,
      'شحن خارجي مؤكد - الطلب ' || left(new.id::text, 8),
      new.provider_reference,
      new.verified_at,
      new.verified_at
    )
    on conflict (source_table, source_id, category)
      where source_table is not null and source_id is not null
    do nothing;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_finance_verified_external_topup
  on public.external_topup_orders;

create trigger trg_finance_verified_external_topup
after insert or update of status, verified_at
on public.external_topup_orders
for each row
when (new.status = 'paid' and new.verified_at is not null)
execute function public.record_verified_external_topup_finance();
