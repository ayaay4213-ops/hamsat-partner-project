-- Reconcile the production migration that persists each room's seat layout.
-- This migration is already present in the production schema history; keep the
-- exact version and idempotent SQL in source control to prevent drift.

alter table public.rooms
  add column if not exists seat_shape text not null default 'circle',
  add column if not exists seat_columns integer not null default 5;

alter table public.rooms
  drop constraint if exists rooms_seat_shape_check,
  add constraint rooms_seat_shape_check check (seat_shape in ('circle','square')),
  drop constraint if exists rooms_seat_columns_check,
  add constraint rooms_seat_columns_check check (seat_columns in (5,6));

update public.rooms
set seat_shape = coalesce(nullif(seat_shape,''),'circle'),
    seat_columns = case when seat_columns in (5,6) then seat_columns else 5 end;
