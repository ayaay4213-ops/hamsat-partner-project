-- Attribute room gift volume to the active room host, never to the gift recipient by accident.
begin;

create or replace function private.record_agency_host_gift()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_amount bigint := greatest(0,coalesce((new.payload->>'total_price')::bigint,0));
  v_host uuid := nullif(new.payload->>'host_user_id','')::uuid;
  v_member record;
begin
  if new.event_type <> 'gift' or v_host is null or v_amount <= 0 then
    return new;
  end if;

  for v_member in
    select m.agency_id
      from public.agency_members m
      join public.agencies a on a.id=m.agency_id
     where m.user_id=v_host
       and m.member_role='host'
       and m.status='active'
       and a.status='active'
       and a.agency_type in ('hosts','both')
  loop
    insert into public.agency_host_daily_stats(agency_id,host_id,stat_date,gift_coins)
    values(v_member.agency_id,v_host,(now() at time zone 'Africa/Algiers')::date,v_amount)
    on conflict(agency_id,host_id,stat_date) do update
      set gift_coins=public.agency_host_daily_stats.gift_coins+excluded.gift_coins,
          updated_at=now();
  end loop;

  return new;
end;
$function$;

commit;