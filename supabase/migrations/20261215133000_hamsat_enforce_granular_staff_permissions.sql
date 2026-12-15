-- HAMSAT: enforce the granular staff permission assignments already stored in staff_roles.
-- Source-only on flutter/android-migration until the owner separately approves production rollout.
-- No wallet, inventory, LiveKit, or account data changes.

create or replace function public.has_staff_permission(p_permission text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(public.is_admin(), false)
    or exists (
      select 1
      from public.staff_roles sr
      where sr.user_id = auth.uid()
        and sr.active = true
        and p_permission = any(coalesce(sr.permissions, '{}'::text[]))
    );
$$;

revoke all on function public.has_staff_permission(text) from public, anon;
grant execute on function public.has_staff_permission(text) to authenticated;
