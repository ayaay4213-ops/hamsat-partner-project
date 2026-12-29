create or replace function public.admin_set_room_access(p_room_id uuid,p_is_locked boolean,p_password text default null)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare v_hash text;
begin
  if p_is_locked then
    if p_password is null or char_length(p_password)<4 or char_length(p_password)>64 then
      raise exception 'كلمة المرور يجب أن تكون بين 4 و64 حرفاً';
    end if;
    v_hash:=extensions.crypt(p_password,extensions.gen_salt('bf',12));
  else v_hash:=null; end if;
  update public.rooms set is_locked=p_is_locked,password_hash=v_hash where id=p_room_id;
  if not found then raise exception 'الغرفة غير موجودة'; end if;
  return jsonb_build_object('success',true,'is_locked',p_is_locked);
end;
$$;
revoke all on function public.admin_set_room_access(uuid,boolean,text) from public, anon, authenticated;
grant execute on function public.admin_set_room_access(uuid,boolean,text) to service_role;
