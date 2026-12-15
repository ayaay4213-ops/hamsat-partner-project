# HAMSAT Native Flutter Migration — Progress

Last updated: 2026-12-14 (room reliability and status audit)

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
| Branding/splash/icon | In implementation, CI/device verification pending | Animated HAMSAT wordmark splash precedes the separate welcome video; launcher icon generation uses the existing approved HAMSAT branding asset. Verify the installed icon against the user's approved original image before acceptance |
| Email magic-link sign-in | Implemented, CI and deep-link allowlist verification pending | Native email-only flow; Android callback scheme `hamsat://auth-callback/` |
| Email-based account creation | Implemented, CI verification pending | Uses Supabase email OTP with account creation enabled |
| Password reset | Not applicable to passwordless flow | Email magic link is used instead of passwords |
| Auth session gate | Implemented, CI verification pending | Routes authenticated sessions |
| Home/profile | Partially implemented, CI verification pending | Loads profile, wallet summary and room directory; edit profile works in code. Persistent bottom navigation and full home parity are still pending |
| Rooms/presence/seats/chat | Partially implemented, CI/device verification pending | Added cleanup for late room joins, made optional bomb failures non-blocking, refreshes LiveKit publish permissions after leaving a seat, and restricts seat 1 to the room owner. Still needs verified `leave_room_seat` backend availability, invitation flow, host moderation controls and two-device tests |
| LiveKit native audio | Partially implemented, CI and device verification pending | Calls existing livekit-token function; permission refresh is wired to seat leave/join. Requires microphone permission, reconnect, mute/unmute and two-device network tests |
| Gifts | Implemented, CI verification pending | Catalog and explicit-confirm send via existing send_gift RPC |
| Wallet | Implemented, CI verification pending | Balance, transaction list, daily claim |
| Store/inventory | Implemented, CI verification pending | Catalogue, purchase confirmation, equip |
| People/following | Implemented, CI verification pending | Search by handle or public ID and follow/unfollow |
| Messages | Implemented, CI verification pending | Inbox, conversation creation, text chat; private media and voice notes pending |
| Notifications | Implemented, CI verification pending | Read list, mark read/all read |
| Moments | Partially implemented, CI verification pending | Text feed, create, like, comment permission check; media upload/video playback pending |
| Games | Implemented, CI verification pending | Synchronized room quiz sessions through existing RPCs; needs multi-device playtest |
| Agencies | Partially implemented, CI verification pending | Member dashboard, balances, member list, recharge history; agent operations pending |
| Safety/reporting | Implemented, CI verification pending | Member, room reports and user feedback via existing RPCs |
| Super Admin/moderation | Partially implemented, CI verification pending | Server-verified owner gate, overview, user/room report review, catalog item grants; advanced users, room moderation, staff roles, agencies and moment moderation pending |
| APK/AAB acceptance | Not started | Requires functional acceptance tests; current workflow builds APK only |

## Findings requiring backend review (not changed)
- `leave_room_seat` is called by both the web and Flutter clients, but its definition was not located in the active migration files reviewed. Verify the live database function and grants before changing anything; no database changes were applied.
- The room-seat invitation migration expands the invitation column constraint to seats 2–15, but the invitation/acceptance function bodies in the earlier migration still allocate with `generate_series(2,10)`. The Flutter client does not yet expose the complete host invite/recipient response flow. Any SQL correction must be reviewed and explicitly applied separately; it is not deployed by this branch.
- The database currently permits up to 15 seats, while the approved Flutter room UI and owner settings intentionally cap the displayed/configurable layout at 12. Do not silently change the production schema.

## Newly reported visual defect / acceptance requirement
- User reports the installed Flutter screen is split into two halves: one half white and the other displaying HAMSAT. Treat this as a release-blocking visual defect. Target is one full-screen HAMSAT interface with the approved dark luxury background (#120e0a), gold/teal accents, and no white half/pane. Do not guess the root cause or mark fixed until a screenshot/device reproduction and visual verification are available.
- User has approved email + password as the normal sign-in method. Passwordless email magic-link sign-in should no longer be the normal login UI. Existing passwordless accounts need a one-time password setup/recovery flow. Normal sign-in must stay inside the installed app; email is used only for initial account verification or password recovery when needed.
- Continue implementation only on `flutter/android-migration`; preserve the original `hamsat-official` branch and the existing LiveKit audio path.

## Verification gate
Run Dart format, analyze, widget tests, and Android release build. Then test email magic-link login, account creation, profile, rooms, LiveKit audio on two devices, gifts, wallet, messages, games and permissions with dedicated test accounts. A successful CI build alone does not certify functional acceptance.


## Approved visual requirements update — 2026-12-15
- Show a dedicated animated HAMSAT/همسات brand splash briefly at app launch, then continue automatically. Keep this distinct from the welcome video and sign-in screen.
- Keep the welcome video as its own screen; show it at a natural aspect ratio in a bounded frame (no forced full-screen zoom/crop) and preserve original audio.
- Generate the Android launcher icon from `assets/branding/hamsat_icon.png`; compare the installed result with the exact approved original before acceptance.
- Account/profile icons must be organized and aligned consistently with balanced spacing. **Do not reduce their size**; keep them clearly visible.
- Preserve the dark luxury palette and prevent split white/HAMSAT panes. Device verification remains required.
