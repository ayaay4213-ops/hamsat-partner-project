-- Route all newly-created reward Coins into the non-cashable bonus bucket.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path to ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'display_name', ''))
  on conflict (id) do nothing;
  insert into public.wallets (user_id, bonus_balance)
  values (new.id, 100) on conflict (user_id) do nothing;
  insert into public.wallet_transactions (user_id, amount, transaction_type, label)
  values (new.id, 100, 'welcome', 'مكافأة الترحيب') on conflict do nothing;
  return new;
end;
$$;

create or replace function public.claim_daily_reward()
returns bigint language plpgsql security definer set search_path to ''
as $$
declare v_user uuid := auth.uid(); v_balance bigint;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول'; end if;
  update public.wallets set bonus_balance=bonus_balance+20,daily_claimed_at=now(),updated_at=now()
  where user_id=v_user and (daily_claimed_at is null or daily_claimed_at<=now()-interval '24 hours')
  returning balance into v_balance;
  if v_balance is null then raise exception 'لقد استلمت مكافأة اليوم بالفعل'; end if;
  insert into public.wallet_transactions(user_id,amount,transaction_type,label)
  values(v_user,20,'daily_reward','المكافأة اليومية');
  return v_balance;
end;
$$;

create or replace function public.claim_room_daily_reward(p_room_id uuid)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare
  v_user uuid:=auth.uid(); v_today date:=(timezone('utc',now()))::date;
  v_amount bigint:=10; v_active boolean:=true; v_claim_id uuid; v_balance bigint;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
  if p_room_id is null or not private.is_room_member(p_room_id) then raise exception 'يجب الانضمام إلى الغرفة أولاً'; end if;
  select reward_amount,active into v_amount,v_active from public.room_daily_reward_settings where singleton=true for share;
  if not coalesce(v_active,true) then raise exception 'مكافأة الغرفة اليومية متوقفة حالياً'; end if;
  v_amount:=coalesce(v_amount,10);
  insert into public.room_daily_reward_claims(room_id,user_id,claim_date,amount)
  values(p_room_id,v_user,v_today,v_amount)
  on conflict(room_id,user_id,claim_date) do nothing returning room_id into v_claim_id;
  if v_claim_id is null then raise exception 'لقد استلمت مكافأة هذه الغرفة اليوم بالفعل'; end if;
  insert into public.wallets(user_id,bonus_balance) values(v_user,0) on conflict(user_id) do nothing;
  update public.wallets set bonus_balance=bonus_balance+v_amount,updated_at=now()
  where user_id=v_user returning balance into v_balance;
  insert into public.wallet_transactions(user_id,amount,transaction_type,label)
  values(v_user,v_amount,'room_daily_reward','مكافأة يومية من الغرفة');
  return jsonb_build_object('room_id',p_room_id,'amount',v_amount,'balance',v_balance,'claim_date',v_today);
end;
$$;

create or replace function private.apply_room_bomb_contribution()
returns trigger language plpgsql security definer set search_path to ''
as $$
declare
  v_amount bigint:=greatest(0,coalesce((new.payload->>'total_price')::bigint,0));
  v_bomb public.room_bombs%rowtype; v_config public.room_bomb_levels%rowtype;
  v_member record; v_rank bigint; v_base bigint; v_reward bigint; v_multiplier numeric;
  v_rewards jsonb:='[]'::jsonb;
begin
  if new.event_type<>'gift' or v_amount<=0 then return new; end if;
  insert into public.room_bombs(room_id) values(new.room_id) on conflict(room_id) do nothing;
  select * into v_bomb from public.room_bombs where room_id=new.room_id for update;
  if v_bomb.ends_at<=now() then
    update public.room_bombs set level=1,progress=0,started_at=now(),ends_at=now()+interval '24 hours',updated_at=now()
    where room_id=new.room_id;
    delete from public.room_bomb_contributions where room_id=new.room_id;
    select * into v_bomb from public.room_bombs where room_id=new.room_id;
  end if;
  insert into public.room_bomb_contributions(room_id,user_id,points) values(new.room_id,new.actor_id,v_amount)
  on conflict(room_id,user_id) do update set points=public.room_bomb_contributions.points+excluded.points,updated_at=now();
  update public.room_bombs set progress=progress+v_amount,updated_at=now() where room_id=new.room_id returning * into v_bomb;
  select * into v_config from public.room_bomb_levels where level=v_bomb.level and active=true;
  if not found or v_bomb.progress<v_config.threshold then return new; end if;
  for v_member in select m.user_id from public.room_members m where m.room_id=new.room_id loop
    v_base:=v_config.reward_min+floor(random()*(v_config.reward_max-v_config.reward_min+1))::bigint;
    select ranked.position into v_rank from (
      select user_id,row_number() over(order by points desc,user_id) as position
      from public.room_bomb_contributions where room_id=new.room_id
    ) ranked where ranked.user_id=v_member.user_id;
    v_multiplier:=case v_rank when 1 then 2.0 when 2 then 1.5 when 3 then 1.25 else 1.0 end;
    v_reward:=floor(v_base*v_multiplier)::bigint;
    insert into public.wallets(user_id,bonus_balance) values(v_member.user_id,0) on conflict(user_id) do nothing;
    update public.wallets set bonus_balance=bonus_balance+v_reward,updated_at=now() where user_id=v_member.user_id;
    insert into public.wallet_transactions(user_id,amount,transaction_type,label)
    values(v_member.user_id,v_reward,'room_bomb_reward','جائزة قنبلة الغرفة');
    insert into public.room_bomb_rewards(room_id,user_id,level,amount) values(new.room_id,v_member.user_id,v_bomb.level,v_reward);
    v_rewards:=v_rewards||jsonb_build_array(jsonb_build_object('amount',v_reward,'rank',v_rank));
  end loop;
  insert into public.room_activity_events(room_id,actor_id,event_type,payload)
  values(new.room_id,new.actor_id,'bomb',jsonb_build_object('level_completed',v_bomb.level,
    'next_level',case when v_bomb.level=5 then 1 else v_bomb.level+1 end,'threshold',v_config.threshold,'rewards',v_rewards));
  if v_bomb.level=5 then
    update public.room_bombs set level=1,progress=0,started_at=now(),ends_at=now()+interval '24 hours',updated_at=now() where room_id=new.room_id;
    delete from public.room_bomb_contributions where room_id=new.room_id;
  else
    update public.room_bombs set level=level+1,progress=0,updated_at=now() where room_id=new.room_id;
  end if;
  return new;
end;
$$;

-- Lucky-gift reward is non-cashable bonus Coins.
create or replace function public.send_room_gift(
  p_room_id uuid,p_recipient uuid,p_gift_id text,p_quantity integer,p_request_id uuid
) returns jsonb language plpgsql security definer set search_path to ''
as $$
declare
  v_user uuid:=auth.uid(); v_cached jsonb; v_result jsonb; v_gift_result jsonb;
  v_event_id bigint; v_gift_transaction_id bigint; v_room_owner uuid; v_host uuid;
  v_active_host_count integer:=0; v_price bigint; v_category text; v_roll integer;
  v_entropy bytea; v_multiplier integer:=0; v_win_amount bigint:=0; v_final_balance bigint;
begin
  if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
  v_cached:=private.claim_gift_request(v_user,'room',p_request_id);
  if v_cached is not null then return v_cached; end if;
  if p_room_id is null or p_recipient is null then raise exception 'بيانات الهدية غير مكتملة'; end if;
  if p_quantity is null or p_quantity not in (1,10,99) then raise exception 'الكمية المتاحة هي 1 أو 10 أو 99'; end if;
  if not private.is_room_member(p_room_id) then raise exception 'انضمي إلى الغرفة أولاً'; end if;
  if not (exists(select 1 from public.room_members m where m.room_id=p_room_id and m.user_id=p_recipient)
    or exists(select 1 from public.room_seats s where s.room_id=p_room_id and s.user_id=p_recipient)) then
    raise exception 'يمكن إرسال هدايا الغرفة إلى الأعضاء الموجودين داخل الغرفة أو على مقاعد المايك فقط';
  end if;
  select r.owner_id into v_room_owner from public.rooms r where r.id=p_room_id for share;
  if v_room_owner is null then raise exception 'الغرفة غير موجودة'; end if;
  select count(distinct s.host_id),min(s.host_id) into v_active_host_count,v_host
  from public.agency_host_sessions s where s.room_id=p_room_id and s.ended_at is null
    and s.last_heartbeat_at>now()-interval '2 minutes';
  if v_active_host_count<>1 then v_host:=null; end if;
  select g.price,g.category into v_price,v_category from public.gifts g where g.id=p_gift_id and g.active=true;
  if v_price is null then raise exception 'الهدية غير متاحة'; end if;
  v_gift_result:=public.send_gift(p_recipient,p_gift_id,p_quantity,gen_random_uuid());
  v_gift_transaction_id:=(v_gift_result->>'gift_transaction_id')::bigint;
  if v_category='lucky' then
    v_entropy:=extensions.gen_random_bytes(4);
    v_roll:=((get_byte(v_entropy,0)::bigint<<24)+(get_byte(v_entropy,1)::bigint<<16)
      +(get_byte(v_entropy,2)::bigint<<8)+get_byte(v_entropy,3)::bigint)%10000;
    v_multiplier:=case when v_roll<9400 then 0 when v_roll<9800 then 1 when v_roll<9950 then 2 when v_roll<9995 then 5 else 20 end;
    v_win_amount:=v_price*p_quantity*v_multiplier;
    if v_win_amount>0 then
      update public.wallets set bonus_balance=bonus_balance+v_win_amount,updated_at=now()
      where user_id=v_user returning balance into v_final_balance;
      if v_final_balance is null then raise exception 'تعذرت إضافة ربح الحظ إلى المحفظة'; end if;
      insert into public.wallet_transactions(user_id,amount,transaction_type,label)
      values(v_user,v_win_amount,'lucky_gift_reward','ربح هدية حظ ×'||v_multiplier);
    else
      v_final_balance:=(v_gift_result->>'sender_balance')::bigint;
    end if;
  else
    v_final_balance:=(v_gift_result->>'sender_balance')::bigint;
  end if;
  insert into public.room_activity_events(room_id,actor_id,target_user_id,event_type,payload)
  values(p_room_id,v_user,p_recipient,'gift',jsonb_build_object(
    'gift_id',p_gift_id,'gift_name',v_gift_result->>'gift_name','quantity',p_quantity,
    'total_price',(v_gift_result->>'total_price')::bigint,'category',v_category,'is_lucky',v_category='lucky',
    'win_multiplier',v_multiplier,'win_amount',v_win_amount,'gift_transaction_id',v_gift_transaction_id,
    'room_owner_user_id',v_room_owner,'host_user_id',v_host)) returning id into v_event_id;
  update public.gift_transactions set room_id=p_room_id,room_owner_user_id=v_room_owner,
    host_user_id=v_host,room_event_id=v_event_id where id=v_gift_transaction_id;
  v_result:=v_gift_result||jsonb_build_object('event_id',v_event_id,'category',v_category,
    'is_lucky',v_category='lucky','win_multiplier',v_multiplier,'win_amount',v_win_amount,
    'sender_balance',v_final_balance,'room_owner_user_id',v_room_owner,'host_user_id',v_host);
  perform private.complete_gift_request(v_user,'room',p_request_id,v_result);
  return v_result;
end;
$$;
