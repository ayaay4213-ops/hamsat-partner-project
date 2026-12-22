# HAMSAT — Remaining Work and Verification Snapshot

Last checked: 2026-12-22
Working branch: `flutter/android-migration`
Reference branch: `hamsat-official` (read-only)

This file records observed state only. Source code, schema objects, or a successful APK build do not by themselves prove end-to-end functionality.

## Latest code changes in this pass

- Admin finance now shows the count of active transaction currencies, country/currency mappings, and the latest saved FX rows with source and timestamps.
- The currency count excludes fund/special codes from the transaction-currency count.
- The incomplete native VIP placeholder was removed from the profile route; VIP returns to the original web route until a native implementation matches the real feature set.
- The native invite page remains available, but referral rewards are not claimed or enabled.

## Live database snapshot

| Item | Observed rows / value | Meaning |
|---|---:|---|
| Finance split | 30% / 50% / 20% | Stored in the singleton finance settings row |
| Active currency codes | 168 | Includes fund/special codes |
| Active transaction currencies | 145 | Excludes fund/special codes |
| Country/currency mappings | 81 | Not complete for all countries/territories |
| FX rate rows | 0 | No currency conversion quote is currently available |
| Top-up packages | 0 | No real recharge package/price table is configured |
| Agencies | 0 | No live agency records exist |
| Staff roles | 0 | No moderator/staff assignments exist |
| Gift catalog | 46 | Catalog records exist; not proof of full visual/effect testing |
| Gift transactions | 4 | Coin-denominated transactions; not proof of cash revenue |
| Host earnings ledger | 0 | No confirmed withdrawable host earnings exist |
| Host payout methods | 0 | No host payout destination is registered |
| Host withdrawal requests | 0 | No real withdrawal has been submitted |
| Platform finance ledger | 0 | No confirmed DZD income/expense entries exist |
| Monthly finance closings | 0 | No real monthly close has been performed |

## Work still required

### Rooms and LiveKit
- Compare Flutter room screenshots against the original HAMSAT reference at matching device dimensions.
- Verify room header, announcement, seat stage, listener list, chat tabs/feed, gift panel, animations, and bottom tool dock.
- Verify seats, invitations, mute/unmute, reconnect, minimize/restore, and permission handling on two real devices and two separate accounts.
- Do not change LiveKit configuration or the existing audio path during visual work.

### Profile and VIP
- Continue matching the original profile header, levels, badges, wallet, service order, icon scale, and spacing.
- VIP intentionally remains on the original web route until a native replacement supports the same membership catalog, benefits, eligibility, purchase, and ownership checks.

### Admin panel
- Compare section order and density with the original manager panel.
- Verify gifts, shop catalog, recharge packages, agencies, staff roles, permissions, moderation, finance, and audit logs against real database rows.
- Empty tables must remain visibly empty; do not seed demo prices, commissions, packages, agencies, or roles into production.

### Currency and payments
- Complete ISO country/currency coverage and validate current/legacy/special codes.
- Connect a reliable FX provider and persist source, effective timestamp, fetched timestamp, and base currency for every quote.
- Reject missing, stale, or unsupported quotes; do not allow international conversion or payout calculations when no current rate exists.
- Configure real top-up packages and a verified payment-provider flow before recording external top-up income.

### Host earnings and withdrawals
- Keep Diamonds, Coins, and cash accounting separate.
- Define and approve the Diamonds-to-USD valuation and host share policy before creating earnings from gift activity.
- A gift transaction's `total_price` is a coin amount, not a cash amount; do not convert it to USD or record it as revenue without a verified funding/settlement chain.
- Test the minimum USD 10 withdrawal, verified payout method, approval, processing, paid reference, and duplicate-request prevention with controlled test accounts and a test payment flow.

### Messaging, family, search, follows
- Test with two accounts: send/receive, privacy isolation, follow/unfollow, friend requests, family create/join, and search.
- Verify notifications and media upload/download permissions.

## CI and device acceptance

The latest Flutter analysis and Android release workflows for the current code are running:
- Quality run: https://github.com/ayaay4213-ops/hamsat-partner-project/actions/runs/50999312646
- Android APK run: https://github.com/ayaay4213-ops/hamsat-partner-project/actions/runs/50999312593

No claim is made here that those runs have passed until GitHub reports a completed success. A real-device install/update, audio, and two-account test is still required after a successful build.

## Completion rule

Do not mark migration complete, remove remaining web fallbacks, or publish a final-ready APK until visual parity, native feature behavior, database permissions, payment safety, two-account tests, and Android install/update tests have recorded passing results.
