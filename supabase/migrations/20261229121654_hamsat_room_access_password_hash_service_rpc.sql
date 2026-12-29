create or replace function public.hash_room_access_password(p_password text)
returns text language sql security invoker set search_path = ''
as $$ select extensions.crypt(p_password,extensions.gen_salt('bf',12)); $$;
revoke all on function public.hash_room_access_password(text) from public, anon, authenticated;
grant execute on function public.hash_room_access_password(text) to service_role;
