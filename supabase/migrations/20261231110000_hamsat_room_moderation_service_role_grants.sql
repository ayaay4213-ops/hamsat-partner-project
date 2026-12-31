-- Restore the least-privilege table grants required by the room moderation
-- Edge Function. The function authenticates the caller separately and uses the
-- service-role client only for server-side room lookups and moderation writes.
-- service_role bypasses RLS, but still needs explicit SQL table privileges.

grant select on table
  public.rooms,
  public.profiles,
  public.room_members,
  public.room_seats,
  public.room_moderators,
  public.room_locked_seats,
  public.room_member_bans,
  public.room_participant_mutes
to service_role;

grant insert, update, delete on table
  public.room_moderators,
  public.room_locked_seats,
  public.room_member_bans,
  public.room_participant_mutes
to service_role;

grant delete on table
  public.room_members,
  public.room_seats
to service_role;

grant insert on table public.staff_audit_log to service_role;
