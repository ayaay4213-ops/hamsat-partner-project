-- HAMSAT: make each room gift traceable to its exact wallet gift transaction.
-- Additive migration. Does not issue target points, room cash, Diamonds, or payouts.
begin;

alter table public.gift_transactions
  add column if not exists room_id uuid references public.rooms(id) on delete set null,
  add column if not exists room_owner_user_id uuid references auth.users(id) on delete set null,
  add column if not exists host_user_id uuid references auth.users(id) on delete set null,
  add column if not exists room_event_id bigint references public.room_activity_events(id) on delete set null,
  add column if not exists funding_source text not null default 'unclassified'
    check (funding_source in ('unclassified','paid','bonus','mixed'));

create unique index if not exists gift_transactions_room_event_uidx
  on public.gift_transactions(room_event_id) where room_event_id is not null;
create index if not exists gift_transactions_room_host_created_idx
  on public.gift_transactions(host_user_id, created_at desc) where host_user_id is not null;
create index if not exists gift_transactions_room_owner_created_idx
  on public.gift_transactions(room_owner_user_id, created_at desc) where room_owner_user_id is not null;

create or replace function public.send_gift(
  p_recipient uuid,
  p_gift_id text,
  p_quantity integer,
  p_request_id uuid
) returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_sender uuid := (select auth.uid());
  v_cached jsonb;
  v_result jsonb;
  v_price bigint;
  v_total bigint;
  v_sender_balance bigint;
  v_recipient_balance bigint;
  v_gift_name text;
  v_gift_transaction_id bigint;
begin
  if v_sender is null then raise exception 'يجب تسجيل الدخول'; end if;
  v_cached := private.claim_gift_request(v_sender,'direct',p_request_id);
  if v_cached is not null then return v_cached; end if;
  if p_recipient is null then raise exception 'المستلم غير صالح'; end if;
  if p_quantity is null or p_quantity<1 or p_quantity>100 then raise exception 'الكمية غير صالحة'; end if;

  select price,name into v_price,v_gift_name
    from public.gifts where id=p_gift_id and active=true;
  if v_price is null then raise exception 'الهدية غير متاحة'; end if;
  v_total := v_price*p_quantity;

  update public.wallets set balance=balance-v_total,updated_at=now()
   where user_id=v_sender and balance>=v_total returning balance into v_sender_balance;
  if v_sender_balance is null then raise exception 'رصيدك غير كافٍ'; end if;

  insert into public.wallets(user_id,balance) values(p_recipient,0)
    on conflict(user_id) do nothing;
  update public.wallets set balance=balance+v_total,updated_at=now()
   where user_id=p_recipient returning balance into v_recipient_balance;
  if v_recipient_balance is null then raise exception 'المستلم غير موجود'; end if;

  insert into public.wallet_transactions(user_id,amount,transaction_type,label)
  values (v_sender,-v_total,'gift_sent','إرسال '||v_gift_name),
         (p_recipient,v_total,'gift_received','استلام '||v_gift_name);

  insert into public.gift_transactions(sender_id,recipient_id,gift_id,quantity,total_price)
  values(v_sender,p_recipient,p_gift_id,p_quantity,v_total)
  returning id into v_gift_transaction_id;

  v_result := jsonb_build_object(
    'sender_balance',v_sender_balance,
    'recipient_balance',v_recipient_balance,
    'total_price',v_total,
    'gift_name',v_gift_name,
    'quantity',p_quantity,
    'gift_transaction_id',v_gift_transaction_id
  );
  perform private.complete_gift_request(v_sender,'direct',p_request_id,v_result);
  return v_result;
end;
$function$;

create or replace function public.send_room_gift(
  p_room_id uuid,
  p_recipient uuid,
  p_gift_id text,
  p_quantity integer,
  p_request_id uuid
) returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_user uuid := (select auth.uid());
  v_cached jsonb;
  v_result jsonb;
  v_gift_result jsonb;
  v_event_id bigint;
  v_gift_transaction_id bigint;
  v_room_owner uuid;
  v_host uuid;
  v_active_host_count integer := 0;
  v_price bigint;
  v_category text;
  v_roll integer;
  v_entropy bytea;
  v_multiplier integer := 0;
  v_win_amount bigint := 0;
  v_final_balance bigint;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
  v_cached := private.claim_gift_request(v_user,'room',p_request_id);
  if v_cached is not null then return v_cached; end if;
  if p_room_id is null or p_recipient is null then raise exception 'بيانات الهدية غير مكتملة'; end if;
  if p_quantity is null or p_quantity not in (1,10,99) then
    raise exception 'الكمية المتاحة هي 1 أو 10 أو 99';
  end if;
  if not private.is_room_member(p_room_id) then raise exception 'انضمي إلى الغرفة أولاً'; end if;

  if not (
    exists(select 1 from public.room_members m where m.room_id=p_room_id and m.user_id=p_recipient)
    or exists(select 1 from public.room_seats s where s.room_id=p_room_id and s.user_id=p_recipient)
  ) then
    raise exception 'يمكن إرسال هدايا الغرفة إلى الأعضاء الموجودين داخل الغرفة أو على مقاعد المايك فقط';
  end if;

  select r.owner_id into v_room_owner
    from public.rooms r where r.id=p_room_id for share;
  if v_room_owner is null then raise exception 'الغرفة غير موجودة'; end if;

  -- Only resolve a host when exactly one fresh agency host session exists for this room.
  select count(distinct s.host_id), min(s.host_id)
    into v_active_host_count, v_host
    from public.agency_host_sessions s
   where s.room_id=p_room_id
     and s.ended_at is null
     and s.last_heartbeat_at > now()-interval '2 minutes';
  if v_active_host_count <> 1 then v_host := null; end if;

  select g.price,g.category into v_price,v_category
    from public.gifts g where g.id=p_gift_id and g.active=true;
  if v_price is null then raise exception 'الهدية غير متاحة'; end if;

  v_gift_result := public.send_gift(p_recipient,p_gift_id,p_quantity,gen_random_uuid());
  v_gift_transaction_id := (v_gift_result->>'gift_transaction_id')::bigint;

  if v_category='lucky' then
    v_entropy := extensions.gen_random_bytes(4);
    v_roll := ((get_byte(v_entropy,0)::bigint << 24)+(get_byte(v_entropy,1)::bigint << 16)
      +(get_byte(v_entropy,2)::bigint << 8)+get_byte(v_entropy,3)::bigint) % 10000;
    v_multiplier := case when v_roll < 9400 then 0 when v_roll < 9800 then 1
      when v_roll < 9950 then 2 when v_roll < 9995 then 5 else 20 end;
    v_win_amount := v_price*p_quantity*v_multiplier;
    if v_win_amount>0 then
      update public.wallets set balance=balance+v_win_amount,updated_at=now()
       where user_id=v_user returning balance into v_final_balance;
      if v_final_balance is null then raise exception 'تعذرت إضافة ربح الحظ إلى المحفظة'; end if;
      insert into public.wallet_transactions(user_id,amount,transaction_type,label)
       values(v_user,v_win_amount,'lucky_gift_reward','ربح هدية حظ ×'||v_multiplier);
    else
      v_final_balance := (v_gift_result->>'sender_balance')::bigint;
    end if;
  else
    v_final_balance := (v_gift_result->>'sender_balance')::bigint;
  end if;

  insert into public.room_activity_events(room_id,actor_id,target_user_id,event_type,payload)
  values(p_room_id,v_user,p_recipient,'gift',jsonb_build_object(
    'gift_id',p_gift_id,
    'gift_name',v_gift_result->>'gift_name',
    'quantity',p_quantity,
    'total_price',(v_gift_result->>'total_price')::bigint,
    'category',v_category,
    'is_lucky',v_category='lucky',
    'win_multiplier',v_multiplier,
    'win_amount',v_win_amount,
    'gift_transaction_id',v_gift_transaction_id,
    'room_owner_user_id',v_room_owner,
    'host_user_id',v_host
  )) returning id into v_event_id;

  update public.gift_transactions
     set room_id=p_room_id,
         room_owner_user_id=v_room_owner,
         host_user_id=v_host,
         room_event_id=v_event_id
   where id=v_gift_transaction_id;

  v_result := v_gift_result||jsonb_build_object(
    'event_id',v_event_id,
    'category',v_category,
    'is_lucky',v_category='lucky',
    'win_multiplier',v_multiplier,
    'win_amount',v_win_amount,
    'sender_balance',v_final_balance,
    'room_owner_user_id',v_room_owner,
    'host_user_id',v_host
  );
  perform private.complete_gift_request(v_user,'room',p_request_id,v_result);
  return v_result;
end;
$function$;

commit;