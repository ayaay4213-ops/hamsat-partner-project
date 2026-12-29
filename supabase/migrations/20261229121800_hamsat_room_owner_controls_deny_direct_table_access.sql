
drop policy if exists "Room locked seats are private to room services" on public.room_locked_seats;
create policy "Room locked seats are private to room services"
  on public.room_locked_seats for all to authenticated
  using (false) with check (false);

drop policy if exists "Room member bans are private to room services" on public.room_member_bans;
create policy "Room member bans are private to room services"
  on public.room_member_bans for all to authenticated
  using (false) with check (false);

drop policy if exists "Room moderators are private to room services" on public.room_moderators;
create policy "Room moderators are private to room services"
  on public.room_moderators for all to authenticated
  using (false) with check (false);
