-- Prevent new host withdrawal requests until the Diamond ledger,
-- approved Diamond-to-fiat conversion, and verified payout rails exist.
REVOKE ALL ON FUNCTION public.request_host_withdrawal(bigint, numeric)
  FROM PUBLIC, anon, authenticated;

COMMENT ON FUNCTION public.request_host_withdrawal(bigint, numeric) IS
  'Temporarily disabled: HAMSAT must activate the Diamond ledger, approve the Diamond-to-fiat conversion, and verify payout rails before accepting withdrawals.';
