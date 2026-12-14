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
| Flutter foundation | In progress | Existing Flutter project and Supabase client retained |
| Email/password sign-in | Implemented, build verification pending | Native screen and repository |
| Email/password sign-up | Implemented, build verification pending | Uses existing Supabase Auth |
| Password reset request | Implemented, delivery verification pending | Depends on configured redirect URLs |
| Auth session gate | Implemented, build verification pending | Routes authenticated sessions |
| Home/profile | Not started | Temporary post-login screen only |
| Rooms/chat | Not started | API/schema mapping required |
| LiveKit native audio | Not started | Requires Flutter SDK and two-device testing |
| Gifts/wallet/store | Not started | No real-balance tests |
| Messages/notifications | Not started | Pending |
| Games/agencies/admin | Not started | Pending |
| APK/AAB acceptance | Not started | Requires functional acceptance tests |

## Verification gate
Run Flutter format, analyze, widget tests, and Android debug build. Then test sign-in/sign-up/reset using dedicated test accounts. A successful CI build alone does not certify functional acceptance.
