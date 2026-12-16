-- HAMSAT Lucky Gifts: server-authoritative weighted RNG and atomic wallet rewards.
-- Branch-only migration. It is not applied to Supabase until explicitly deployed.
-- Conservative Lucky Gifts economy: 94% x0, 4% x1, 1.5% x2, 0.45% x5, 0.05% x20.
-- Expected sender bonus payout = 10.25% of gift cost; 6% chance of any reward.

-- Stage the 12 supplied Fixed Gift PNGs. Keep original transparent assets unchanged.
insert into public.gifts(id,name,price,icon,description,image_url,category,active)
values
  ('fixed_01','هدية ثابتة 01',50000,'🎁','هدية ثابتة من كتالوج همسات','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D8%A7%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9%20Picsart_26-12-09_10-20-55-870.png','app',true),
  ('fixed_02','هدية ثابتة 02',75000,'🎁','هدية ثابتة من كتالوج همسات','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9%20Picsart_26-12-08_16-55-41-462.png','app',true),
  ('fixed_03','هدية ثابتة 03',100000,'🎁','هدية ثابتة من كتالوج همسات','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9%20Picsart_26-12-09_10-37-53-392.png','app',true),
  ('fixed_04','هدية ثابتة 04',150000,'🎁','هدية ثابتة من كتالوج همسات','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9%20Picsart_26-12-09_10-58-22-173.png','app',true),
  ('fixed_05','هدية ثابتة 05',200000,'🎁','هدية ثابتة من كتالوج همسات','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9Picsart_26-12-08_16-52-41-821.png','app',true),
  ('fixed_06','هدية ثابتة 06',300000,'🎁','هدية ثابتة من كتالوج همسات','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9Picsart_26-12-08_16-54-56-730.png','app',true),
  ('fixed_07','هدية ثابتة 07',450000,'🎁','هدية ثابتة من كتالوج همسات','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9Picsart_26-12-09_10-39-22-579.png','app',true),
  ('fixed_08','هدية ثابتة 08',600000,'🎁','هدية ثابتة من كتالوج همسات','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9Picsart_26-12-09_11-01-31-407.png','app',true),
  ('fixed_09','هدية ثابتة 09',800000,'🎁','هدية ثابتة من كتالوج همسات','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9%20Picsart_26-12-09_11-03-03-027.png','app',true),
  ('fixed_10','هدية ثابتة 10',1200000,'🎁','هدية ثابتة من كتالوج همسات','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9%20Picsart_26-12-08_16-52-02-369.png','app',true),
  ('fixed_11','هدية ثابتة 11',2000000,'🎁','هدية ثابتة من كتالوج همسات','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9Picsart_26-12-09_10-18-01-315.png','app',true),
  ('fixed_12','هدية ثابتة 12',3000000,'🎁','هدية ثابتة من كتالوج همسات','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D9%8A%D8%A9%20%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9Picsart_26-12-09_10-11-31-721.png','app',true)
on conflict (id) do update set
  name=excluded.name,price=excluded.price,icon=excluded.icon,
  description=excluded.description,image_url=excluded.image_url,
  category=excluded.category,active=true;

-- Stage the 12 supplied Lucky Gift PNGs in catalog order. Images remain untouched.
-- Hide every legacy catalog item from the active gift picker (soft-deactivate only; preserve rows and financial history).
update public.gifts
   set active=false
 where id !~ '^(fixed|lucky)_[0-9]{2}$';

insert into public.gifts(id,name,price,icon,description,image_url,category,active)
values
  ('lucky_01','هدية الحظ 01',10,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_16-53-24-649.png','lucky',true),
  ('lucky_02','هدية الحظ 02',20,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_17-13-19-658.png','lucky',true),
  ('lucky_03','هدية الحظ 03',40,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_17-24-07-849.png','lucky',true),
  ('lucky_04','هدية الحظ 04',60,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_17-30-00-203.png','lucky',true),
  ('lucky_05','هدية الحظ 05',80,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_17-41-51-518.png','lucky',true),
  ('lucky_06','هدية الحظ 06',100,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_02-39-42-619.png','lucky',true),
  ('lucky_07','هدية الحظ 07',150,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-08-01-375.png','lucky',true),
  ('lucky_08','هدية الحظ 08',200,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-09-41-999.png','lucky',true),
  ('lucky_09','هدية الحظ 09',300,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-13-12-862.png','lucky',true),
  ('lucky_10','هدية الحظ 10',400,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-20-24-634.png','lucky',true),
  ('lucky_11','هدية الحظ 11',600,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-35-49-680.png','lucky',true),
  ('lucky_12','هدية الحظ 12',800,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-27-26-489.png','lucky',true)
on conflict (id) do update set
  name=excluded.name,price=excluded.price,icon=excluded.icon,
  description=excluded.description,image_url=excluded.image_url,
  category=excluded.category,active=true;

-- Economy guardrail: Lucky Gift expected bonus payout is 10.25% of cost.
-- Fixed gift prices are premium-tiered from 50,000 to 3,000,000 Coins; Lucky Gifts remain mid-tier at 10 to 800 Coins.
-- Apply to production only after owner review and end-to-end ledger testing.

alter table public.wallet_transactions
  drop constraint if exists wallet_transactions_transaction_type_check;
alter table public.wallet_transactions
  add constraint wallet_transactions_transaction_type_check
  check (transaction_type in (
    'welcome','daily_reward','gift_sent','gift_received','admin_adjustment',
    'shop_purchase','room_bomb_reward','agency_topup','lucky_gift_reward'
  ));

create or replace function public.send_room_gift(
  p_room_id uuid,p_recipient uuid,p_gift_id text,p_quantity integer,p_request_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $$
declare
  v_user uuid := (select auth.uid());
  v_cached jsonb;
  v_result jsonb;
  v_gift_result jsonb;
  v_event_id bigint;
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
  if p_quantity is null or p_quantity not in (1,10,99) then raise exception 'الكمية المتاحة هي 1 أو 10 أو 99'; end if;
  if not private.is_room_member(p_room_id) then raise exception 'انضمي إلى الغرفة أولاً'; end if;
  if not exists(select 1 from public.room_members m where m.room_id=p_room_id and m.user_id=p_recipient) then
    raise exception 'يمكن إرسال هدايا الغرفة إلى الأعضاء الموجودين داخل الغرفة فقط';
  end if;

  select g.price,g.category into v_price,v_category
    from public.gifts g where g.id=p_gift_id and g.active=true;
  if v_price is null then raise exception 'الهدية غير متاحة'; end if;

  -- The existing gift RPC remains the single source of truth for gift debit,
  -- recipient credit, gift_transactions and the idempotent inner ledger.
  v_gift_result := public.send_gift(p_recipient,p_gift_id,p_quantity,gen_random_uuid());

  if v_category='lucky' then
    -- Use fresh server-generated UUID entropy; the client never supplies the roll.
    v_entropy := extensions.gen_random_bytes(4);
    v_roll := ((get_byte(v_entropy,0)::bigint << 24)
      + (get_byte(v_entropy,1)::bigint << 16)
      + (get_byte(v_entropy,2)::bigint << 8)
      + get_byte(v_entropy,3)::bigint) % 10000)::integer;
    v_multiplier := case
      when v_roll < 9400 then 0
      when v_roll < 9800 then 1
      when v_roll < 9950 then 2
      when v_roll < 9995 then 5
      else 20
    end;
    v_win_amount := v_price * p_quantity * v_multiplier;
    if v_win_amount > 0 then
      update public.wallets
         set balance=balance+v_win_amount,updated_at=now()
       where user_id=v_user
       returning balance into v_final_balance;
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
    'gift_id',p_gift_id,'gift_name',v_gift_result->>'gift_name','quantity',p_quantity,
    'total_price',(v_gift_result->>'total_price')::bigint,
    'category',v_category,'is_lucky',v_category='lucky',
    'win_multiplier',v_multiplier,'win_amount',v_win_amount
  )) returning id into v_event_id;

  v_result := v_gift_result||jsonb_build_object(
    'event_id',v_event_id,'category',v_category,'is_lucky',v_category='lucky',
    'win_multiplier',v_multiplier,'win_amount',v_win_amount,'sender_balance',v_final_balance
  );
  perform private.complete_gift_request(v_user,'room',p_request_id,v_result);
  return v_result;
end;
$$;

revoke all on function public.send_room_gift(uuid,uuid,text,integer,uuid) from public,anon;
grant execute on function public.send_room_gift(uuid,uuid,text,integer,uuid) to authenticated;

create or replace function public.send_room_gift_to_all(
  p_room_id uuid,p_gift_id text,p_quantity integer,p_request_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $$
declare
  v_user uuid := (select auth.uid());
  v_cached jsonb;
  v_result jsonb;
  v_recipient uuid;
  v_gift_result jsonb;
  v_event_id bigint;
  v_count integer := 0;
  v_total bigint := 0;
  v_total_win bigint := 0;
  v_win_multiplier integer := 0;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
  v_cached := private.claim_gift_request(v_user,'room_all',p_request_id);
  if v_cached is not null then return v_cached; end if;
  if p_room_id is null or p_quantity is null or p_quantity not in (1,10,99) then
    raise exception 'بيانات الهدية أو الكمية غير صالحة';
  end if;
  if not private.is_room_member(p_room_id) then raise exception 'انضمي إلى الغرفة أولاً'; end if;

  for v_recipient in
    select distinct s.user_id from public.room_seats s
     where s.room_id=p_room_id and s.user_id<>v_user order by s.user_id
  loop
    v_gift_result := public.send_room_gift(p_room_id,v_recipient,p_gift_id,p_quantity,gen_random_uuid());
    v_total := v_total+(v_gift_result->>'total_price')::bigint;
    v_total_win := v_total_win+coalesce((v_gift_result->>'win_amount')::bigint,0);
    v_win_multiplier := greatest(v_win_multiplier,coalesce((v_gift_result->>'win_multiplier')::integer,0));
    v_event_id := (v_gift_result->>'event_id')::bigint;
    update public.room_activity_events
       set payload=payload||jsonb_build_object('all_recipients',true)
     where id=v_event_id;
    v_count := v_count+1;
  end loop;
  if v_count=0 then raise exception 'لا يوجد أعضاء آخرون على مقاعد المايك'; end if;
  v_result := jsonb_build_object(
    'success',true,'recipients_count',v_count,'total_price',v_total,
    'quantity',p_quantity,'win_amount',v_total_win,'win_multiplier',v_win_multiplier
  );
  perform private.complete_gift_request(v_user,'room_all',p_request_id,v_result);
  return v_result;
end;
$$;

revoke all on function public.send_room_gift_to_all(uuid,text,integer,uuid) from public,anon;
grant execute on function public.send_room_gift_to_all(uuid,text,integer,uuid) to authenticated;
;

insert into public.gifts(id,name,price,icon,description,image_url,category,active)
values
  ('lucky_01','هدية الحظ 01',10,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_16-53-24-649.png','lucky',true),
  ('lucky_02','هدية الحظ 02',20,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_17-13-19-658.png','lucky',true),
  ('lucky_03','هدية الحظ 03',40,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_17-24-07-849.png','lucky',true),
  ('lucky_04','هدية الحظ 04',60,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_17-30-00-203.png','lucky',true),
  ('lucky_05','هدية الحظ 05',80,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_17-41-51-518.png','lucky',true),
  ('lucky_06','هدية الحظ 06',100,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_02-39-42-619.png','lucky',true),
  ('lucky_07','هدية الحظ 07',150,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-08-01-375.png','lucky',true),
  ('lucky_08','هدية الحظ 08',200,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-09-41-999.png','lucky',true),
  ('lucky_09','هدية الحظ 09',300,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-13-12-862.png','lucky',true),
  ('lucky_10','هدية الحظ 10',400,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-20-24-634.png','lucky',true),
  ('lucky_11','هدية الحظ 11',600,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-35-49-680.png','lucky',true),
  ('lucky_12','هدية الحظ 12',800,'🎁','هدايا الحظ · جائزة عشوائية حسب نتيجة السيرفر','https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-27-26-489.png','lucky',true)
on conflict (id) do update set
  name=excluded.name,price=excluded.price,icon=excluded.icon,
  description=excluded.description,image_url=excluded.image_url,
  category=excluded.category,active=true;

-- Economy guardrail: Lucky Gift expected bonus payout is 10.25% of cost.
-- Fixed gift prices are premium-tiered from 50,000 to 3,000,000 Coins; Lucky Gifts remain mid-tier at 10 to 800 Coins.
-- Apply to production only after owner review and end-to-end ledger testing.

alter table public.wallet_transactions
  drop constraint if exists wallet_transactions_transaction_type_check;
alter table public.wallet_transactions
  add constraint wallet_transactions_transaction_type_check
  check (transaction_type in (
    'welcome','daily_reward','gift_sent','gift_received','admin_adjustment',
    'shop_purchase','room_bomb_reward','agency_topup','lucky_gift_reward'
  ));

create or replace function public.send_room_gift(
  p_room_id uuid,p_recipient uuid,p_gift_id text,p_quantity integer,p_request_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $$
declare
  v_user uuid := (select auth.uid());
  v_cached jsonb;
  v_result jsonb;
  v_gift_result jsonb;
  v_event_id bigint;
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
  if p_quantity is null or p_quantity not in (1,10,99) then raise exception 'الكمية المتاحة هي 1 أو 10 أو 99'; end if;
  if not private.is_room_member(p_room_id) then raise exception 'انضمي إلى الغرفة أولاً'; end if;
  if not exists(select 1 from public.room_members m where m.room_id=p_room_id and m.user_id=p_recipient) then
    raise exception 'يمكن إرسال هدايا الغرفة إلى الأعضاء الموجودين داخل الغرفة فقط';
  end if;

  select g.price,g.category into v_price,v_category
    from public.gifts g where g.id=p_gift_id and g.active=true;
  if v_price is null then raise exception 'الهدية غير متاحة'; end if;

  -- The existing gift RPC remains the single source of truth for gift debit,
  -- recipient credit, gift_transactions and the idempotent inner ledger.
  v_gift_result := public.send_gift(p_recipient,p_gift_id,p_quantity,gen_random_uuid());

  if v_category='lucky' then
    -- Use fresh server-generated UUID entropy; the client never supplies the roll.
    v_entropy := extensions.gen_random_bytes(4);
    v_roll := ((get_byte(v_entropy,0)::bigint << 24)
      + (get_byte(v_entropy,1)::bigint << 16)
      + (get_byte(v_entropy,2)::bigint << 8)
      + get_byte(v_entropy,3)::bigint) % 10000)::integer;
    v_multiplier := case
      when v_roll < 9400 then 0
      when v_roll < 9800 then 1
      when v_roll < 9950 then 2
      when v_roll < 9995 then 5
      else 20
    end;
    v_win_amount := v_price * p_quantity * v_multiplier;
    if v_win_amount > 0 then
      update public.wallets
         set balance=balance+v_win_amount,updated_at=now()
       where user_id=v_user
       returning balance into v_final_balance;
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
    'gift_id',p_gift_id,'gift_name',v_gift_result->>'gift_name','quantity',p_quantity,
    'total_price',(v_gift_result->>'total_price')::bigint,
    'category',v_category,'is_lucky',v_category='lucky',
    'win_multiplier',v_multiplier,'win_amount',v_win_amount
  )) returning id into v_event_id;

  v_result := v_gift_result||jsonb_build_object(
    'event_id',v_event_id,'category',v_category,'is_lucky',v_category='lucky',
    'win_multiplier',v_multiplier,'win_amount',v_win_amount,'sender_balance',v_final_balance
  );
  perform private.complete_gift_request(v_user,'room',p_request_id,v_result);
  return v_result;
end;
$$;

revoke all on function public.send_room_gift(uuid,uuid,text,integer,uuid) from public,anon;
grant execute on function public.send_room_gift(uuid,uuid,text,integer,uuid) to authenticated;

create or replace function public.send_room_gift_to_all(
  p_room_id uuid,p_gift_id text,p_quantity integer,p_request_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $$
declare
  v_user uuid := (select auth.uid());
  v_cached jsonb;
  v_result jsonb;
  v_recipient uuid;
  v_gift_result jsonb;
  v_event_id bigint;
  v_count integer := 0;
  v_total bigint := 0;
  v_total_win bigint := 0;
  v_win_multiplier integer := 0;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
  v_cached := private.claim_gift_request(v_user,'room_all',p_request_id);
  if v_cached is not null then return v_cached; end if;
  if p_room_id is null or p_quantity is null or p_quantity not in (1,10,99) then
    raise exception 'بيانات الهدية أو الكمية غير صالحة';
  end if;
  if not private.is_room_member(p_room_id) then raise exception 'انضمي إلى الغرفة أولاً'; end if;

  for v_recipient in
    select distinct s.user_id from public.room_seats s
     where s.room_id=p_room_id and s.user_id<>v_user order by s.user_id
  loop
    v_gift_result := public.send_room_gift(p_room_id,v_recipient,p_gift_id,p_quantity,gen_random_uuid());
    v_total := v_total+(v_gift_result->>'total_price')::bigint;
    v_total_win := v_total_win+coalesce((v_gift_result->>'win_amount')::bigint,0);
    v_win_multiplier := greatest(v_win_multiplier,coalesce((v_gift_result->>'win_multiplier')::integer,0));
    v_event_id := (v_gift_result->>'event_id')::bigint;
    update public.room_activity_events
       set payload=payload||jsonb_build_object('all_recipients',true)
     where id=v_event_id;
    v_count := v_count+1;
  end loop;
  if v_count=0 then raise exception 'لا يوجد أعضاء آخرون على مقاعد المايك'; end if;
  v_result := jsonb_build_object(
    'success',true,'recipients_count',v_count,'total_price',v_total,
    'quantity',p_quantity,'win_amount',v_total_win,'win_multiplier',v_win_multiplier
  );
  perform private.complete_gift_request(v_user,'room_all',p_request_id,v_result);
  return v_result;
end;
$$;

revoke all on function public.send_room_gift_to_all(uuid,text,integer,uuid) from public,anon;
grant execute on function public.send_room_gift_to_all(uuid,text,integer,uuid) to authenticated;
