alter table public.hamsat_room_cash_ledger
  alter column source_gift_value_coins type numeric(20,3) using source_gift_value_coins::numeric(20,3),
  alter column amount_coins type numeric(20,3) using amount_coins::numeric(20,3);

alter table public.hamsat_host_target_entries
  drop constraint if exists hamsat_host_target_entries_room_event_id_host_user_id_entry_key;
create unique index if not exists hamsat_host_target_entries_event_host_cycle_kind_key
  on public.hamsat_host_target_entries(room_event_id,host_user_id,cycle_id,entry_kind)
  where room_event_id is not null;

create or replace function private.record_hamsat_gift_finance()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_tx public.gift_transactions%rowtype;
  v_host uuid;
  v_owner uuid;
  v_percent numeric(5,2);
  v_points bigint;
  v_cycle record;
  v_entry_id bigint;
  v_total bigint;
  v_tx_id bigint;
begin
  if new.event_type <> 'gift' then return new; end if;
  begin
    v_tx_id := (new.payload->>'gift_transaction_id')::bigint;
  exception when others then return new;
  end;
  if v_tx_id is null then return new; end if;
  select * into v_tx from public.gift_transactions where id=v_tx_id;
  if not found then return new; end if;

  v_host := nullif(new.payload->>'host_user_id','')::uuid;
  v_owner := nullif(new.payload->>'room_owner_user_id','')::uuid;
  v_total := coalesce(v_tx.total_price,0);

  if v_host is not null and v_total>0 then
    v_percent := case when left(v_tx.gift_id,6)='lucky_' then 10.00 else 100.00 end;
    v_points := floor(v_total*v_percent/100.0)::bigint;
    for v_cycle in
      select c.id from public.hamsat_host_target_cycles c
      where c.host_user_id=v_host and c.status='open'
        and new.created_at>=c.period_start and new.created_at<c.period_end
      order by c.period_end asc for update
    loop
      insert into public.hamsat_host_target_entries(
        cycle_id,host_user_id,room_id,room_event_id,gift_id,gift_category,
        gift_value_coins,target_percent,target_points,entry_kind,idempotency_key
      ) values (
        v_cycle.id,v_host,new.room_id,new.id,v_tx.gift_id,
        case when left(v_tx.gift_id,6)='lucky_' then 'lucky'
             when left(v_tx.gift_id,6)='fixed_' then 'fixed'
             else 'standard' end,
        v_total,v_percent,v_points,'gift',
        'room-gift-target:'||new.id::text||':'||v_cycle.id::text
      ) on conflict do nothing returning id into v_entry_id;
      if v_entry_id is not null then
        update public.hamsat_host_target_cycles
        set achieved_points=achieved_points+v_points where id=v_cycle.id;
      end if;
      v_entry_id:=null;
    end loop;
  end if;

  if v_owner is not null and coalesce(v_tx.paid_amount,0)>0 then
    insert into public.hamsat_room_cash_ledger(
      room_id,room_owner_user_id,room_event_id,source_gift_value_coins,
      owner_percent,amount_coins,entry_kind,idempotency_key
    ) values (
      new.room_id,v_owner,new.id,v_tx.paid_amount,4.00,
      round(v_tx.paid_amount*0.04,3),'gift_share',
      'room-gift-owner-share:'||new.id::text
    ) on conflict do nothing;
  end if;
  return new;
end;
$$;

drop trigger if exists room_gift_records_hamsat_finance on public.room_activity_events;
create trigger room_gift_records_hamsat_finance
after insert on public.room_activity_events
for each row when (new.event_type='gift')
execute function private.record_hamsat_gift_finance();

comment on function private.record_hamsat_gift_finance() is
'Posts room gift target points and 4% paid-funded owner share to internal ledgers only. No cash conversion or payout.';
comment on column public.hamsat_room_cash_ledger.amount_coins is
'Precise internal Coin-denominated 4% share; not a fiat amount and not withdrawable.';
