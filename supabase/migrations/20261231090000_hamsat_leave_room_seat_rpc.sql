-- Explicitly release the authenticated user's microphone seat.
-- The client must use this RPC because room_seats is protected by RLS.
create or replace function public.leave_room_seat(p_room_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
begin
  if v_user is null then
    raise exception 'يجب تسجيل الدخول أولاً';
  end if;
  if p_room_id is null then
    raise exception 'الغرفة غير محددة';
  end if;

  delete from public.room_seats
   where room_id = p_room_id
     and user_id = v_user;

  return true;
end;
$$;

revoke all on function public.leave_room_seat(uuid) from public, anon;
grant execute on function public.leave_room_seat(uuid) to authenticated;
