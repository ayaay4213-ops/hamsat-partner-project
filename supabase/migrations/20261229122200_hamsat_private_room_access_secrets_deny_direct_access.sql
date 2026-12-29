
drop policy if exists "Room access secrets are private to room services" on private.room_access_secrets;
create policy "Room access secrets are private to room services"
  on private.room_access_secrets for all to anon, authenticated
  using (false) with check (false);
