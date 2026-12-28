-- Preserve funding source across a gift transfer.
alter table public.gift_transactions
  add column if not exists paid_amount bigint not null default 0,
  add column if not exists bonus_amount bigint not null default 0,
  add column if not exists legacy_amount bigint not null default 0;
alter table public.gift_transactions drop constraint if exists gift_transactions_funding_source_check;
alter table public.gift_transactions add constraint gift_transactions_funding_source_check
  check (funding_source = any(array['unclassified','paid','bonus','legacy','mixed']));

create or replace function public.send_gift(
  p_recipient uuid,p_gift_id text,p_quantity integer,p_request_id uuid
) returns jsonb language plpgsql security definer set search_path to ''
as $$
declare
  v_sender uuid:=auth.uid(); v_cached jsonb; v_result jsonb; v_price bigint; v_total bigint;
  v_sender_balance bigint; v_recipient_balance bigint; v_gift_name text; v_gift_transaction_id bigint;
  v_paid bigint; v_bonus bigint; v_legacy bigint;
  v_paid_spent bigint:=0; v_bonus_spent bigint:=0; v_legacy_spent bigint:=0;
  v_remaining bigint; v_funding_source text;
begin
  if v_sender is null then raise exception 'يجب تسجيل الدخول'; end if;
  v_cached:=private.claim_gift_request(v_sender,'direct',p_request_id);
  if v_cached is not null then return v_cached; end if;
  if p_recipient is null then raise exception 'المستلم غير صالح'; end if;
  if p_recipient=v_sender then raise exception 'لا يمكن إرسال هدية إلى نفسك'; end if;
  if p_quantity is null or p_quantity<1 or p_quantity>100 then raise exception 'الكمية غير صالحة'; end if;
  select price,name into v_price,v_gift_name from public.gifts where id=p_gift_id and active=true;
  if v_price is null then raise exception 'الهدية غير متاحة'; end if;
  v_total:=v_price*p_quantity;
  select paid_balance,bonus_balance,legacy_balance into v_paid,v_bonus,v_legacy
  from public.wallets where user_id=v_sender for update;
  if not found then raise exception 'المحفظة غير موجودة'; end if;
  if v_paid+v_bonus+v_legacy<v_total then raise exception 'رصيدك غير كافٍ'; end if;

  -- Spend bonus first, then legacy/unclassified, then verified paid.
  v_remaining:=v_total;
  v_bonus_spent:=least(v_bonus,v_remaining); v_remaining:=v_remaining-v_bonus_spent;
  v_legacy_spent:=least(v_legacy,v_remaining); v_remaining:=v_remaining-v_legacy_spent;
  v_paid_spent:=least(v_paid,v_remaining); v_remaining:=v_remaining-v_paid_spent;
  if v_remaining<>0 then raise exception 'تعذر تخصيص مصدر رصيد الهدية'; end if;

  update public.wallets set paid_balance=paid_balance-v_paid_spent,
    bonus_balance=bonus_balance-v_bonus_spent,legacy_balance=legacy_balance-v_legacy_spent,updated_at=now()
  where user_id=v_sender returning balance into v_sender_balance;
  insert into public.wallets(user_id,paid_balance,bonus_balance,legacy_balance)
  values(p_recipient,0,0,0) on conflict(user_id) do nothing;
  update public.wallets set paid_balance=paid_balance+v_paid_spent,
    bonus_balance=bonus_balance+v_bonus_spent,legacy_balance=legacy_balance+v_legacy_spent,updated_at=now()
  where user_id=p_recipient returning balance into v_recipient_balance;
  if v_recipient_balance is null then raise exception 'المستلم غير موجود'; end if;

  v_funding_source:=case
    when v_paid_spent>0 and v_bonus_spent=0 and v_legacy_spent=0 then 'paid'
    when v_bonus_spent>0 and v_paid_spent=0 and v_legacy_spent=0 then 'bonus'
    when v_legacy_spent>0 and v_paid_spent=0 and v_bonus_spent=0 then 'legacy'
    else 'mixed' end;
  insert into public.wallet_transactions(user_id,amount,transaction_type,label)
  values(v_sender,-v_total,'gift_sent','إرسال '||v_gift_name),
    (p_recipient,v_total,'gift_received','استلام '||v_gift_name);
  insert into public.gift_transactions(sender_id,recipient_id,gift_id,quantity,total_price,
    paid_amount,bonus_amount,legacy_amount,funding_source)
  values(v_sender,p_recipient,p_gift_id,p_quantity,v_total,
    v_paid_spent,v_bonus_spent,v_legacy_spent,v_funding_source)
  returning id into v_gift_transaction_id;
  v_result:=jsonb_build_object('sender_balance',v_sender_balance,'recipient_balance',v_recipient_balance,
    'total_price',v_total,'gift_name',v_gift_name,'quantity',p_quantity,
    'gift_transaction_id',v_gift_transaction_id,'funding_source',v_funding_source);
  perform private.complete_gift_request(v_sender,'direct',p_request_id,v_result);
  return v_result;
end;
$$;
