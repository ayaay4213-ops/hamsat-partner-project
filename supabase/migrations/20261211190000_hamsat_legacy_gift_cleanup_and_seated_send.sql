-- HAMSAT: remove the 15 legacy drawings from the fixed-gift tab
-- The room gift picker orders active gifts by price and renders 3 columns.
-- Keep the new fixed/lucky catalogs and all premium gifts untouched.
update public.gifts
set active = false
where id in (
  'heart','coffee','star','golden_rose','moon','gem','moonlight','crown',
  'royal_crown','rocket','diamond_heart','car','royal_fireworks','castle','fireworks'
)
and category = 'app';

-- Allow gifts to be sent to seated room participants even if their
-- room_members presence row is briefly delayed.
CREATE OR REPLACE FUNCTION public.send_room_gift(p_room_id uuid, p_recipient uuid, p_gift_id text, p_quantity integer, p_request_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 v_user uuid := (select auth.uid());
 v_cached jsonb; v_result jsonb; v_gift_result jsonb; v_event_id bigint;
 v_price bigint; v_category text; v_roll integer; v_entropy bytea;
 v_multiplier integer := 0; v_win_amount bigint := 0; v_final_balance bigint;
begin
 if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
 v_cached := private.claim_gift_request(v_user,'room',p_request_id);
 if v_cached is not null then return v_cached; end if;
 if p_room_id is null or p_recipient is null then raise exception 'بيانات الهدية غير مكتملة'; end if;
 if p_quantity is null or p_quantity not in (1,10,99) then raise exception 'الكمية المتاحة هي 1 أو 10 أو 99'; end if;
 if not private.is_room_member(p_room_id) then raise exception 'انضمي إلى الغرفة أولاً'; end if;
 if not (
   exists(select 1 from public.room_members m where m.room_id=p_room_id and m.user_id=p_recipient)
   or exists(select 1 from public.room_seats s where s.room_id=p_room_id and s.user_id=p_recipient)
 ) then
  raise exception 'يمكن إرسال هدايا الغرفة إلى الأعضاء الموجودين داخل الغرفة أو على مقاعد المايك فقط';
 end if;
 select g.price,g.category into v_price,v_category from public.gifts g where g.id=p_gift_id and g.active=true;
 if v_price is null then raise exception 'الهدية غير متاحة'; end if;
 v_gift_result := public.send_gift(p_recipient,p_gift_id,p_quantity,gen_random_uuid());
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
   if v_final_balance is null then raise exception 'تعذرت إضافة ربح هدية الحظ إلى المحفظة'; end if;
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
  'total_price',(v_gift_result->>'total_price')::bigint,'category',v_category,
  'is_lucky',v_category='lucky','win_multiplier',v_multiplier,'win_amount',v_win_amount
 )) returning id into v_event_id;
 v_result := v_gift_result||jsonb_build_object('event_id',v_event_id,'category',v_category,
  'is_lucky',v_category='lucky','win_multiplier',v_multiplier,'win_amount',v_win_amount,
  'sender_balance',v_final_balance);
 perform private.complete_gift_request(v_user,'room',p_request_id,v_result);
 return v_result;
end; $function$;

grant execute on function public.send_room_gift(uuid,uuid,text,integer,uuid) to authenticated;
revoke execute on function public.send_room_gift(uuid,uuid,text,integer,uuid) from public, anon;
