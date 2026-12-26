-- Disable the legacy agency recharge RPC until a verified settlement flow replaces it.
-- The legacy function grants Coins and commissions from user-supplied payment references
-- without independently confirming that funds were received.
begin;
revoke all on function public.agent_recharge_user(uuid,bigint,text,text,text)
  from public, anon, authenticated;
comment on function public.agent_recharge_user(uuid,bigint,text,text,text) is
  'DISABLED FOR SECURITY: legacy user-reference recharge path. Do not re-grant until replaced by verified provider/admin settlement.';
commit;
