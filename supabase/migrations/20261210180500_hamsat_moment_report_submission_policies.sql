-- Allow signed-in members to submit moment and comment reports safely.
grant insert on public.moment_reports, public.moment_comment_reports to authenticated;

drop policy if exists "Users submit moment reports" on public.moment_reports;
create policy "Users submit moment reports" on public.moment_reports
  for insert to authenticated
  with check (
    reporter_id = (select auth.uid())
    and reported_user_id <> (select auth.uid())
    and exists (
      select 1 from public.moments m
      where m.id = moment_id
        and m.user_id = reported_user_id
        and m.user_id <> (select auth.uid())
    )
  );

drop policy if exists "Users submit moment comment reports" on public.moment_comment_reports;
create policy "Users submit moment comment reports" on public.moment_comment_reports
  for insert to authenticated
  with check (
    reporter_id = (select auth.uid())
    and reported_user_id <> (select auth.uid())
    and exists (
      select 1 from public.moment_comments c
      where c.id = comment_id
        and c.user_id = reported_user_id
        and c.user_id <> (select auth.uid())
    )
  );
