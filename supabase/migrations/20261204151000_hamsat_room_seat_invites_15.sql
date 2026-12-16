alter table public.room_seat_invitations drop constraint if exists room_seat_invitations_seat_no_check;
alter table public.room_seat_invitations add constraint room_seat_invitations_seat_no_check check (seat_no between 2 and 15);
