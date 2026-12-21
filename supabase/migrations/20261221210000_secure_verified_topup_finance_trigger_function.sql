-- Keep the verified top-up recorder callable only by its table trigger.
-- Direct RPC execution is unnecessary and could expose a privileged function.
revoke all on function public.record_verified_external_topup_finance() from public;
revoke all on function public.record_verified_external_topup_finance() from anon;
revoke all on function public.record_verified_external_topup_finance() from authenticated;
