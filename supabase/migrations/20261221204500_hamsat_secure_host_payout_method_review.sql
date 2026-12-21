-- Prevent hosts from self-verifying payout methods. Only admins can review or change verification status.
drop policy if exists "Hosts manage own payout methods" on public.host_payout_methods;
drop policy if exists "Hosts read own payout methods" on public.host_payout_methods;
drop policy if exists "Hosts add own pending payout methods" on public.host_payout_methods;
create policy "Hosts read own payout methods" on public.host_payout_methods
 for select to authenticated using(user_id=auth.uid());
create policy "Hosts add own pending payout methods" on public.host_payout_methods
 for insert to authenticated with check(user_id=auth.uid() and status='pending' and reviewed_by is null and reviewed_at is null);
