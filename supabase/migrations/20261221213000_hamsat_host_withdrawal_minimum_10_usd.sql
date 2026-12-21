-- Raise the host self-service withdrawal minimum from USD 5 to USD 10.
alter table public.host_withdrawal_requests
  drop constraint if exists host_withdrawal_requests_amount_usd_check;
alter table public.host_withdrawal_requests
  add constraint host_withdrawal_requests_amount_usd_check check (amount_usd >= 10);

create or replace function public.request_host_withdrawal(p_payout_method_id bigint,p_amount_usd numeric)
returns jsonb language plpgsql security definer set search_path='' as $function$
declare
 v_user uuid:=auth.uid(); v_method public.host_payout_methods%rowtype;
 v_available numeric(18,6); v_pending numeric(18,6); v_id bigint;
begin
 if v_user is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
 if p_amount_usd is null or p_amount_usd<10 then raise exception 'الحد الأدنى للسحب هو 10 دولارات'; end if;
 perform 1 from public.profiles where id=v_user for update;
 select * into v_method from public.host_payout_methods where id=p_payout_method_id and user_id=v_user and status='verified';
 if not found then raise exception 'وسيلة السحب غير مضافة أو لم يتم توثيقها بعد'; end if;
 select coalesce(sum(amount_usd),0) into v_available from public.host_earnings_ledger where user_id=v_user and status='confirmed';
 select coalesce(sum(amount_usd),0) into v_pending from public.host_withdrawal_requests where user_id=v_user and status in ('pending','reviewing','approved','processing','paid');
 v_available:=v_available-v_pending;
 if p_amount_usd>v_available then raise exception 'الرصيد القابل للسحب غير كافٍ. المتاح: % USD',round(greatest(v_available,0),2); end if;
 insert into public.host_withdrawal_requests(user_id,payout_method_id,amount_usd,payout_currency_code)
 values(v_user,p_payout_method_id,p_amount_usd,v_method.currency_code) returning id into v_id;
 return jsonb_build_object('success',true,'request_id',v_id,'amount_usd',p_amount_usd,'payout_currency_code',v_method.currency_code,'status','pending','message','تم استلام طلب السحب وهو بانتظار المراجعة والتنفيذ');
end;$function$;
revoke all on function public.request_host_withdrawal(bigint,numeric) from public,anon;
grant execute on function public.request_host_withdrawal(bigint,numeric) to authenticated;
