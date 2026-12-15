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
| Email + password sign-in | Implemented in current Flutter code, CI/device verification pending | signInWithPassword is the normal flow; reset uses hamsat://auth-callback/ |
| Email + password account creation | Implemented in current Flutter code, CI verification pending | Uses Supabase signUp with password; verify first-time confirmation policy and session behavior |
| Password reset | Implemented, CI/device verification pending | Sends reset link through the app callback and exposes password recovery screen |
| Auth session gate | Implemented, CI verification pending | Routes authenticated sessions |
| Home/profile | In progress | Added a dedicated native profile page and routed the خاصتي tab to it; public ID, bio, country, levels, wallet shortcut and account-service shortcuts are shown. Full profile customization, bag/equipment parity and persistent app-wide navigation remain pending |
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
- User has approved email + password as the normal sign-in method. The current Flutter AuthRepository uses signInWithPassword and password-based signUp; reset is available for existing passwordless accounts. Verify actual recovery callback and existing-account migration on device. Normal sign-in must stay inside the installed app.
- Continue implementation only on `flutter/android-migration`; preserve the original `hamsat-official` branch and the existing LiveKit audio path.

## Verification gate
Run Dart format, analyze, widget tests, and Android release build. Then test email magic-link login, account creation, profile, rooms, LiveKit audio on two devices, gifts, wallet, messages, games and permissions with dedicated test accounts. A successful CI build alone does not certify functional acceptance.


## Approved visual requirements update — 2026-12-15
- Show a dedicated animated HAMSAT/همسات brand splash briefly at app launch, then continue automatically. Keep this distinct from the welcome video and sign-in screen.
- Keep the welcome video as its own screen; show it at a natural aspect ratio in a bounded frame (no forced full-screen zoom/crop) and preserve original audio.
- Generate the Android launcher icon from `assets/branding/hamsat_icon.png`; compare the installed result with the exact approved original before acceptance.
- Account/profile icons must be organized and aligned consistently with balanced spacing. **Do not reduce their size**; keep them clearly visible.
- Preserve the dark luxury palette and prevent split white/HAMSAT panes. Device verification remains required.


## Web-to-Flutter parity findings — verified 2026-12-15
- The Android workflow is currently manual-only (workflow_dispatch); implementation commits on this branch will not automatically launch an Android build. Do not dispatch it during migration.
- Flutter already contains feature modules for home, rooms, gifts, wallet/store, people, messages, moments, notifications, games, agencies, safety and admin. Their presence is not full parity.
- Home navigation currently has four destinations, but the profile destination opens the edit-profile dialog rather than a full profile/bag page; the navigation bar also always reports selected index 0. This is a confirmed shell/navigation defect.
- Flutter home has All / Most active / Newest and country filters, but the web app has additional SPA routes and profile/inventory entry points that still need mapping.
- Flutter room currently implements room presence, seats, chat, LiveKit join/mute and the bomb meter, plus a basic gift picker. The web room behavior includes more host/moderator controls, invitation flows, richer room actions, effects and minimized audio behavior; these need feature-by-feature porting and backend contract verification.
- Flutter gifts screen currently reads the active gifts table and calls send_gift; it does not yet reproduce the web room's fixed/lucky/custom/luxury visual catalogue and cinematic effects. Do not alter the existing web catalog or luxury assets.
- Flutter moments currently has a text-oriented feed/create/comment path; web media upload/playback and related interactions still need parity review.
- Flutter inbox currently exposes conversations and direct-chat entry; private media and voice-note parity remains unverified/pending.
- Flutter admin currently provides an is_admin-guarded overview, open reports and shop-item grant. The web admin contains broader user/room/staff/catalog/report and room-design tools; these are not yet migrated.
- Keep the approved icon, splash and welcome-video sequence intact while rebuilding the shell. Account icon size must remain clear and unchanged; only alignment and spacing may be refined.


## Additional migration work — 2026-12-15
- Added a native room-header action to copy the canonical public room code (ROOM-000000) to the clipboard, with an in-app confirmation. This fills a small but user-facing web-to-Flutter parity gap without changing room membership, wallet, database schema, or LiveKit behavior.
- Source change: lib/src/features/rooms/room_screen.dart; commit: 315ab2b3a6db1e4e91bb0321641f2c7072bd7391.
- Not yet device-tested or analyzed. This is an implementation increment, not acceptance.
- Room parity remains incomplete: native room minimization/audio bubble, host and moderator controls, invitations, seat layout/visuals, participant audio controls, richer gift categories/effects, and full web room event handling remain open.
- Keep the no-build rule. Continue static source review and implementation before the single consolidated validation.


## Gift catalog migration increment — 2026-12-15
- Added native category filters to the Flutter gift catalogue in the approved order: fixed (app), lucky, custom/event, luxury/special. The category mapping follows the existing web/Supabase gift-category constraint; no catalogue rows, prices, images, or wallet data were changed.
- Preserved the existing send_gift RPC, recipient lookup by public HAMSAT ID or handle, confirmation step, and per-request UUID idempotency.
- Source change: lib/src/features/gifts/gifts_screen.dart; commit: 5c6bf9c138fae6076e066a087a4ed283ef757c17.
- Source inspection confirms all four category labels and the existing send RPC/request ID remain present. Full Flutter analysis and device verification are deferred to the single final validation; no build has been run.


## Animated gift preview migration increment — 2026-12-15
- The native gift catalogue now reads the existing `animation_url` field for a gift and renders network MP4 previews with the already-declared `video_player` dependency. Previews loop silently in their cards; the existing image artwork remains the fallback when a video is absent or cannot initialize.
- This is presentation-only: gift rows, activation state, prices, send_gift RPC, confirmation and idempotency are unchanged. No Supabase changes were made.
- Source change: `lib/src/features/gifts/gifts_screen.dart`; implementation commit: 72d9be2e09d480f1bb8e112c6f21cc8210789646.
- Video playback on physical Android devices and catalog performance still require final testing. No build or analysis was run.
