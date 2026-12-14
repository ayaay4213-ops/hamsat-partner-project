# HAMSAT Native Flutter Migration — Progress

Last updated: 2026-12-14

## Safety boundaries
- Source branch: `hamsat-official` (read-only).
- Implementation branch: `flutter/android-migration`.
- No changes to production branch, Supabase schema/settings/data, LiveKit project settings, or Vercel.
- Native Flutter only; no WebView.
- Preserve the existing Android signing keystore.

## Feature status
| Area | Status | Notes |
|---|---|---|
| Flutter foundation | Implemented, CI verification pending | Supabase client, native app shell, Android permissions and auth deep link |
| Branding/splash/icon | Partially implemented, CI verification pending | First-launch welcome video now plays once with sound; approved HAMSAT launcher icon still needs its original image asset |
| Email magic-link sign-in | Implemented, CI and deep-link allowlist verification pending | Native email-only flow; Android callback scheme `hamsat://auth-callback/` |
| Email-based account creation | Implemented, CI verification pending | Uses Supabase email OTP with account creation enabled |
| Password reset | Not applicable to passwordless flow | Email magic link is used instead of passwords |
| Auth session gate | Implemented, CI verification pending | Routes authenticated sessions |
| Home/profile | Implemented, CI verification pending | Loads profile, wallet summary, room directory; edit profile |
| Rooms/presence/seats/chat | Partially implemented, CI verification pending | Native presence, seat requests, owner settings, realtime chat, room-member gifts and room bomb meter; advanced room controls pending |
| LiveKit native audio | Implemented, CI and device verification pending | Calls existing livekit-token function; requires two-device audio/permission tests |
| Gifts | Implemented, CI verification pending | Catalog and explicit-confirm send via existing send_gift RPC |
| Wallet | Implemented, CI verification pending | Balance, transaction list, daily claim |
| Store/inventory | Implemented, CI verification pending | Catalogue, purchase confirmation, equip |
| People/following | Implemented, CI verification pending | Search by handle or public ID and follow/unfollow |
| Messages | Implemented, CI verification pending | Inbox, conversation creation, text chat; private media and voice notes pending |
| Notifications | Implemented, CI verification pending | Read list, mark read/all read |
| Moments | Partially implemented, CI verification pending | Text feed, create, like, comment permission check; media upload/video playback pending |
| Games | Implemented, CI verification pending | Synchronized room quiz sessions through existing RPCs; needs multi-device playtest |
| Agencies | Partially implemented, CI verification pending | Member dashboard, balances, member list, recharge history; agent operations pending |
| Super Admin/moderation | Not started | Must preserve server-side admin authorization |
| Safety/reporting | Implemented, CI verification pending | Member, room reports and user feedback via existing RPCs |
| Super Admin/moderation | Partially implemented, CI verification pending | Server-verified owner gate, overview, user/room report review, catalog item grants; advanced users, room moderation, staff roles, agencies and moment moderation pending |
| APK/AAB acceptance | Not started | Requires functional acceptance tests; current workflow builds APK only |

## Verification gate
Run Dart format, analyze, widget tests, and Android release build. Then test email magic-link login, account creation, profile, rooms, LiveKit audio on two devices, gifts, wallet, messages, games and permissions with dedicated test accounts. A successful CI build alone does not certify functional acceptance.
