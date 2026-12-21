-- Keep this migration in source control; it was applied to the HAMSAT Supabase project.
-- Enable realtime updates for wallet and social screens.
do $$
declare
  v_table text;
begin
  foreach v_table in array array['wallets','wallet_transactions','friend_requests','user_follows'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = v_table
    ) then
      execute format('alter publication supabase_realtime add table public.%I', v_table);
    end if;
  end loop;
end $$;
