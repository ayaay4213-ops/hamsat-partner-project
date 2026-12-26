-- Keep financial configuration versioned and Diamond ledger append-only.
-- Server-side settlement may append entries, but cannot rewrite/delete history.

revoke update, delete, truncate, references, trigger
  on table public.host_diamond_ledger from service_role;
revoke update, delete, truncate, references, trigger
  on table public.platform_finance_config from service_role;

grant select, insert on table public.host_diamond_ledger to service_role;
grant select, insert on table public.platform_finance_config to service_role;
