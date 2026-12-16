-- Permit the server-validated royal video entrance event in room activity history.
alter table public.room_activity_events
  drop constraint if exists room_activity_events_event_type_check;

alter table public.room_activity_events
  add constraint room_activity_events_event_type_check
  check (event_type = any (array['gift','emoji','game','bomb','system','user_video_entrance']::text[]));
