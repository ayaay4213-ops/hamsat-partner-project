# HAMSAT Native Flutter Migration — Progress

Last updated: 2026-12-15 (continued web-to-Flutter parity implementation)

## Safety boundaries
- Source branch: `hamsat-official` (read-only).
- Implementation branch: `flutter/android-migration`.
- The production web branch `hamsat-official`, LiveKit project settings, and Vercel remain unchanged. One additive Supabase function migration was applied to production after explicit owner approval; see the production staff-permission rollout section below. No wallet, account, inventory, or transaction data was modified.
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
| Home/profile | Native implementation pass complete for current mapped routes; verification pending | Rooms-first home, filters/presence, full profile route, profile editing/media, public profile, badges/insights, equipped cosmetics/entrance preview, store/inventory, blocked-users list. Validate navigation and approved icon/splash on device |
| Rooms/presence/seats/chat | Broad native pass implemented; acceptance pending | Room ticker/announcements, independent room daily rewards, seat invitations, owner moderation, shared backgrounds, gifts/categories/previews/effects, games, bomb meter and minimized-room bubble are present in source. Verify backend contracts and all actions on two devices; preserve LiveKit path |
| LiveKit native audio | Partially implemented, CI and device verification pending | Calls existing livekit-token function; permission refresh is wired to seat leave/join. Requires microphone permission, reconnect, mute/unmute and two-device network tests |
| Gifts | Implemented, CI verification pending | Catalog and explicit-confirm send via existing send_gift RPC |
| Wallet | Implemented, CI verification pending | Balance, transaction list, daily claim |
| Store/inventory | Implemented, CI verification pending | Catalogue, purchase confirmation, equip |
| People/following | Implemented, CI verification pending | Search by handle or public ID and follow/unfollow |
| Messages | Native pass 3 implemented; verification pending | Realtime inbox, private media, voice recording/playback, attachments, delete/report, privacy controls, block/unblock and blocked-users list. Validate server enforcement and two-account flows |
| Notifications | Native pass 2 implemented; verification pending | Recipient-scoped reads, mark one/all read, realtime subscription and polling fallback |
| Moments | Native pass 3 implemented; verification pending | Trending/latest/following/saved, media upload/playback, likes/comments/bookmarks, privacy, mute/report, owner edit/delete, view tracking and 60-item pagination. Verify pagination, comment reports and media performance |
| Games | Implemented, CI verification pending | Synchronized room quiz sessions through existing RPCs; needs multi-device playtest |
| Agencies | Native role-gated operations implemented; verification pending | Agency/agent balances, member management, recharge packages and history, host stats, commission split display. Web source contains no withdrawal/payout action to port; verify actual commission figures and role RLS |
| Safety/reporting | Implemented, CI verification pending | Member, room reports and user feedback via existing RPCs |
| Super Admin/staff moderation | Native admin and granular staff flows implemented; verification pending | Owner-only admin overview, user/room moderation, reports, moment/comment review, staff roles, and staff room moderation/user bans/moment tools/catalog grants limited by assigned item allowlist. End-to-end staff tests require an active test staff account |
| APK/AAB acceptance | Not started | Requires functional acceptance tests; current workflow builds APK only |

## Findings requiring backend review (read-only production verification completed)

- Live Supabase inspection on 2026-12-15 confirmed that `public.leave_room_seat(uuid)` exists and the `authenticated` role can execute it. No production database changes were made.
- Live Supabase inspection also confirmed that `invite_room_member_to_seat(uuid, uuid)` and `respond_room_seat_invitation(uuid, boolean)` exist, are callable by `authenticated`, and allocate seats with `generate_series(2, v_limit)` using each room's configured `seat_limit`. The current production functions therefore support the configured seat range; the earlier concern about a live 2–10 cap was incorrect.
- Migration-history drift remains: the tracked historical migration `20261122214339_0077_room_seat_invitations.sql` still contains the old `generate_series(2,10)` implementation, while `20261204151000_hamsat_room_seat_invites_15.sql` only updates the seat-number constraint. The later live function definition was not found in the tracked migration sequence reviewed. Reconcile this in a separate reviewed migration before relying on a clean database replay; do not alter production during Flutter UI work.
- The database permits up to 15 seats, while the approved Flutter room UI and owner settings intentionally cap the displayed/configurable layout at 12. Do not silently change the production schema.
- Two-device room invitation, seat allocation, and audio behavior still require functional acceptance testing.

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
- Home navigation now routes the Me destination to the full native ProfileScreen (with profile editing as a separate action). The selected destination resets to Rooms after the pushed page closes; verify the navigation interaction on device.
- Flutter home has All / Most active / Newest and country filters, but the web app has additional SPA routes and profile/inventory entry points that still need mapping.
- Flutter room currently implements room presence, seats, chat, LiveKit join/mute and the bomb meter, plus a basic gift picker. The web room behavior includes more host/moderator controls, invitation flows, richer room actions, effects and minimized audio behavior; these need feature-by-feature porting and backend contract verification.
- Flutter gift catalogue and room gift picker now expose fixed/lucky/custom/luxury categories, confirmation/idempotent server sends, MP4 previews and received-gift celebration overlays. Full catalog/effect playback parity still requires device acceptance; do not alter the existing web catalog or luxury assets.
- Flutter Moments now includes image/video upload/playback, feed interactions, privacy, saved feed, view tracking and pagination; validate on real devices and review any remaining web-only interaction.
- Flutter inbox includes private media and voice notes, privacy controls, block/unblock and message actions; two-account enforcement tests remain pending.
- Flutter admin now includes owner-only reports, user/room moderation, staff-role assignment and moment/comment review. Staff tools include permission-scoped room/user/moment moderation and catalog grants constrained by each staff member's server-side allowlist. Real active-staff testing remains pending.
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


## Native room feature migration — 2026-12-15
- Added the room-seat invitation flow against the existing `invite_room_member_to_seat` and `respond_room_seat_invitation` RPC contracts. Hosts can choose an active room member and send a 30-second invitation; invitees see an in-room accept/decline card, and accepting refreshes seat state and LiveKit publish permissions.
- Added owner-only participant actions from occupied seats and the room member list: remove a member from the microphone seat, mute/unmute through the existing `livekit-moderate` function and `room_participant_mutes` state, and confirm a kick through the existing `livekit-kick` function. The server remains the authority for permission checks.
- Added shared room background selection for free or already-owned catalog items using the existing `save_room_background` RPC; room background changes update in realtime. Paid, unowned backgrounds remain unavailable from this picker rather than bypassing the store purchase flow.
- Added an app-wide floating minimized-room bubble. Minimizing opens the home screen while keeping the existing RoomScreen route, presence heartbeat and LiveKit object alive; tapping the bubble returns to that same room. The bubble is rendered above the app's routes so it remains available while navigating.
- Added room activity-event realtime refresh for the bomb meter, layout-aware seat rows, and visible member list. Existing room join/presence, seat request/leave, gift send, game launch and LiveKit connection code paths were retained.
- Source commits: room invitations/moderation `3b44251548c417b287e53175d164287d2af21bb0`; shared backgrounds `7bbf19f3c85dcd306bef46493e628b43bfd61ec1`; member moderation `c83eb82a558bd801f85d35371addd75293236a67`; seat layout/events `448678192055b2b39329568cd31d6b0185cd256f`; app bubble controller `a9af27fa5b27bdb681831181be3ea767276010d6`; root overlay `db3b2b3deb5e5e9d5541db370bcbcfef5cb3614b`; room bubble integration `b56549da41494c29d968ba2e5d1ad11861262af8`; controller cleanup `9eabc90229b8f05a781c6f9d0a70ca8e4e51ba3d`; controller state cleanup `b915c8ca2e249c3f84dee6047836254f432918ab`.
- No Supabase migration was applied and no production/web branch was changed. The invitation, moderation and background features depend on the corresponding existing backend migrations/functions being present in the connected Supabase project.
- Not yet Dart-formatted, statically analyzed or device-tested. In particular, two-device invitation delivery, actual edge-function authorization, shared-background persistence, and audio continuity while browsing must be verified in the final validation. No APK/AAB build has been run.

- Follow-up polish: consolidated the room AppBar actions into a compact overflow menu so the minimize control does not compete with multiple icons on narrow phones; final menu commits: `d0a5e960fcef0e4d7f6633430d37aea8ad6c0653` and `e31593992c2aabfa7369678303863053d963edda`. Room bubble controller cleanup commits: `9eabc90229b8f05a781c6f9d0a70ca8e4e51ba3d`, `b915c8ca2e249c3f84dee6047836254f432918ab`, `f17319b70882a10e28ca38d8153de78d77e45bd1`.

- Background-picker follow-up: premium backgrounds now use the existing server-side `purchase_shop_item` RPC after an explicit price confirmation, then are applied through `save_room_background`; no client-side wallet arithmetic was introduced. Commit: `693ad789eeb492e6eebc3091cc245544e97e5e3d`. Room AppBar action cases were also made explicit in commit `bca4f16c488c8e6238ee6839fcdec3f114931131`.

- Room-games follow-up: added Realtime subscriptions for room game sessions, players and answers so the host and participants refresh synchronized lobby/question/score state without manual refresh. Source commit: `27f712708804e545ca13cce98b1aafd11d78212b`. This still needs a two-device playtest.


## Room seat layout completion increment — 2026-12-15
- Implemented the previously missing native visual behavior for the configured `one-top` and `two-top` room layouts: the first one or two seats are now presented as centered prominent seats, with remaining seats in a separate horizontally scrollable two-row area.
- Extracted seat rendering into a shared native seat-card builder so seat-taking, owner moderation, occupied-member avatars and labels behave consistently across layouts.
- Existing `row` and `grid` layouts remain on their previous rendering path.
- Source: `lib/src/features/rooms/room_screen.dart`; commit: `bdf93c2b4e4ccd22bc3a86eab67778b2740f3a27`.
- Static analysis and device layout checks remain pending; no APK/AAB build was run.

- Follow-up guard: top-seat count is capped by the configured seat limit, and generated remaining-seat counts are explicitly converted to integers; commit: `71d156169d8af223c9cda060dbec51682fe99c60`.


## Room UI parity increment — 2026-12-15
- Added native room action tabs for All, Chat, Gifts and Games; Gifts opens the existing room-gift flow and Games opens the existing synchronized room-game screen. Returning from those actions restores the All tab.
- Added quick emoji insertion controls to the room composer. These insert ordinary chat text only and do not spend Coins.
- Expanded the room gift picker to use the same existing gift categories as the main catalogue: fixed (`app`), lucky, custom/event and luxury/special. Gift sending still uses the existing server-side `send_room_gift` RPC with explicit confirmation and request ID; no wallet arithmetic was added to the client.
- Improved the Room Bomb display with a five-level LV1–LV5 progression track while retaining the server-provided progress and threshold.
- Source commits: `d4dd546795a4a936b0116a9cee458fa4193aae06`, `d3f3f98a6f3e341838d2d20e0af0492ac690656f`, `03379e6ade7a9b810df8018bf6b66b66e94b2fa1`, `e023d373d804aaf879c4082687787ce0d3567a26`.
- Remaining room work: source-verified moving announcement/offers and room-specific daily rewards; actual gift animation playback/effects; moderator role permissions and safe local mute parity; two-device audio, invitations, moderation and minimized-room tests.
- No LiveKit service changes, no backend/schema changes, no web-branch changes, no Flutter analyze/device test and no APK/AAB build were performed in this increment.


## Room gift animation preview increment — 2026-12-15
- Extended the native in-room gift picker with a live preview for the currently selected gift. It reads the existing `animation_url` and `image_url` values already returned by the gift catalogue query.
- MP4 previews loop silently using the existing `video_player` dependency; image artwork is used when animation is absent or fails. Changing category or selected gift updates the preview through the existing sheet state.
- Sending behavior is unchanged: explicit confirmation and the existing `send_room_gift` server RPC with request UUID remain in place. No wallet arithmetic, schema, catalog rows, assets, LiveKit, or web-branch changes.
- Source: `lib/src/features/rooms/room_screen.dart`; commit: `4f0f285df2ba6c5a3f4d7b3bca214ad7e6da8591`.
- Still pending: in-room received-gift effects/overlay, animation performance and device playback tests. No Dart analysis, device tests, or APK/AAB build was run.


## Native room activity and announcement parity — 2026-12-15
- Wired the existing `room_activity_events` realtime insert stream to native room UI. Gift events now load the existing gift artwork/video and sender/recipient profile data, then display a temporary in-room celebration overlay; lucky-gift multiplier/win metadata and free preview-only gifts are distinguished when present in the event payload.
- Added the owner-only room announcement action using the same verified web contract: insert a `system` event with `{message}` payload into `room_activity_events`. New system/gift/game/bomb/video-entrance events update a visible ticker, now animated horizontally.
- Source changes: `lib/src/features/rooms/room_screen.dart`; commits: `3613f998e3570644a7e105db67632967422e3729`, `904858168cddb54527824167e09ec5fbb03b3a15`, `57ceb22eb56f496c9f97ea0a104644c2479a7439`, `16ca80cc1b5971e549ac8aa955786de266959487`.
- The activity schema and announcement insert contract were inspected in the read-only `hamsat-official` source/migrations; no SQL or production data was changed. No LiveKit changes.
- Remaining room parity: full-screen cinematic gift/effect queue and richer transition effects, bomb completion effects, game event animation, user video entrance playback, daily rewards/offers if room-specific source exists, moderator role permissions, safe local mute, and multi-device acceptance tests.
- No Dart format/analyze, device tests, APK/AAB build, or workflow dispatch was run. Keep the single-build-at-the-end rule.

- Follow-up: the in-room video celebration now exposes an explicit speaker toggle so members can enable/disable the original gift-video audio after it appears; catalogue previews remain muted. Commit: `6508aebd10213204405a1dba68d8f63916c2d11a`.

- Follow-up: on room entry, Flutter now reads the latest permitted room activity event to initialize the ticker immediately, without replaying old gift animations. Commit: `51436f5a51f2f30f06a8acdc582efe9e78fc5ef9`.


## Independent room daily reward — 2026-12-15
- Added a dedicated room daily-reward ledger keyed by (room_id, user_id, UTC claim date). Each member can claim once per day in each room; claims in one room do not block claims in another room.
- Added a configurable global room reward setting, defaulting to 10 Coins, with an admin-only management policy. The default is conservative and can be adjusted later without changing account daily rewards.
- Added server-side status and claim RPCs. Claiming requires authenticated current room membership, uses a database uniqueness constraint to prevent concurrent duplicate claims, credits the wallet atomically, and writes a distinct `room_daily_reward` wallet transaction. The existing account-level `daily_claimed_at` and `claim_daily_reward()` flow is not modified.
- Added a compact in-room reward card showing availability and the independent room reward amount. The room remains usable if the optional reward RPC is unavailable.
- Source changes: `mobile/hamsat_flutter/lib/src/features/rooms/room_screen.dart` and `supabase/migrations/20261215120000_hamsat_room_daily_rewards.sql`. This migration is committed to the Flutter branch only; it has **not** been applied to the connected Supabase project.
- UTC calendar-day reset is used consistently by the server. Default reward: 10 Coins per member, per room, per UTC day.
- No LiveKit, web branch, account daily reward, existing balances, or gift send logic was changed. No Flutter analysis/device test or APK/AAB build was run.


## Room event effects and staff moderation parity — 2026-12-15
- Replaced the single transient gift banner with a sequential queue. Each received gift is shown as a centered cinematic overlay with the existing MP4/image artwork, sender/recipient/quantity, lucky-win metadata, and the explicit video-audio toggle. New gift events wait in order instead of cancelling the previous effect.
- Added native room event celebrations for validated `user_video_entrance` payloads (video_url, entrance_name, user_name, user_avatar) and bomb completion payloads (level_completed). These use the existing room_activity_events contract; no client-generated or guessed event payload is inserted.
- Added permission-aware moderator UI lookup via the existing `has_staff_permission('room_moderation')` RPC. Room mute/kick Edge Functions now accept either the room owner or a caller with that explicit staff permission. Seat removal, room settings, invitations, backgrounds and announcements remain owner-only; this avoids granting moderators actions not backed by the current server contract.
- Backend Edge Function changes require deployment, and staff permissions require the existing staff_roles migration/function to be applied in Supabase. If the RPC is unavailable, the Flutter UI fails closed for non-owners; owner moderation continues.
- Source commits: room effects `ba005c2a50a6a1eccfd9f7309112aac59d34911c`; Flutter staff permission gate `6a7ee4115e10383edce2923b350c2e7ad5101252`; LiveKit mute authorization `fdd1ba71617394d7bc9ee381e023108122c4bcfc`; LiveKit kick authorization `f06f5e811cff108a6d7f3cb1233847f5f10cfc0a`.
- No LiveKit connection/token/service implementation was changed. No production Supabase migration was applied, no Edge Function was deployed, no web branch was modified, and no build/test/analyze was run.


## Final room-effect parity increment — 2026-12-15
- Added the native HAMSAT gift cannon as a temporary sender-side overlay immediately after a successful room-gift RPC. It uses a custom-drawn gold/teal cannon, a looping recoil/rotation animation, and an automatic 2.7-second cleanup; failed sends do not display the cannon. The cannon is not shown permanently.
- Added a compact in-room game activity celebration using the event's supplied message, with a short timer and no changes to synchronized game-session state.
- Source commit: `417d6448dbc9e5c68a0b0282a7076fcce54a811a` (gift cannon); `35e9304de4e3a578b0f1194243b99f7771434c3d` (game activity overlay).
- Original web behavior was inspected: it starts the sender cannon only after successful room gift send, queues premium-video gifts and user entrances together, and animates bomb completion from the validated `level_completed` event. Flutter now has sequential received-gift playback and entrance/bomb/game feedback, but the sender-side projectile trajectory/impact and a shared queue between entrance videos and received-gift videos are still less complete than web.
- Room-specific reward SQL was reviewed against the existing wallet transaction constraint from migration 0046; the added `room_daily_reward` value extends the existing known types without changing other ledger types. The migration remains source-only and must be applied separately before live use.
- Outstanding blockers before room acceptance: local speaker mute parity for remote LiveKit tracks is not yet implemented; staff moderation changes require deployment of the two updated Edge Functions and the existing staff-role migration/function; no database migration or function deployment has been performed; test all realtime effects, gift exactly-once accounting, invitations, moderation and minimized audio on two physical devices.
- No Flutter/Dart formatter, analyzer, widget tests, device tests, Android build, workflow dispatch, Supabase production migration, Edge Function deployment, LiveKit project setting change, or web-branch write was performed.


## Local room speaker mute parity — 2026-12-15
- Added a separate local-only room speaker mute control beside the microphone control. It toggles current remote audio track subscriptions for this device only, without muting other users or changing microphone publishing.
- Uses the LiveKit Flutter SDK's documented `RemoteTrackPublication.disable()/enable()` subscriber controls; the setting is retained and reapplied when the audio connection is refreshed. It does not alter LiveKit project settings or server moderation state.
- Source commits: `630851761df38e9b4b1fe1f1a0554deb6f9c9ac8` (audio service); `08464ded61368612749e2638226f724b7e32a21e` (room UI); `54fe5e7b7bb7b82825df14e7a7bcf17c3d2ac88e` (preserve local setting on reconnect).
- Limitation to verify: publications already present at the time of toggle are handled; newly arriving remote audio tracks while local mute remains enabled still need a realtime track-subscription listener and device verification.
- No Dart analysis, build, two-device test, or LiveKit server/configuration change was performed.

- Cannon follow-up: replaced the one-shot tilt with a continuously oscillating custom-drawn cannon animation while the temporary sender overlay is visible; it still auto-hides after 2.7 seconds. Commit: `b913a0e9fe1f6c782b5962f0462d02df2efda8f5`.

- Entrance publishing follow-up: on Flutter room entry, call the existing server-validated `publish_user_video_entrance(p_room_id)` RPC. Other members receive the inserted `user_video_entrance` event; the joining device uses the RPC's returned validated payload to display its own entrance even if its Realtime subscription finishes late. Missing RPC support is treated as optional and does not block room entry. Commit: `14d43919115ef35046c3328da67f2a2a31d08f22`.

- Timing correction: the cannon now starts only after the server confirms a successful gift send, matching the original web flow. Commit: `230bc3c1e73aeafc1aa3bfe0c7510dfa3cc58dec`.


## Room acceptance follow-up — 2026-12-15
- Completed the LiveKit local-speaker mute listener: the audio service now attaches a typed `TrackSubscribedEvent` listener to each connected Room and immediately disables newly subscribed remote audio publications while local mute is active. The listener is disposed on disconnect/reconnect, and the saved local mute preference is reapplied to currently published remote audio tracks after connect. This uses the LiveKit Flutter SDK's EventsListener/TrackSubscribedEvent/RemoteTrackPublication controls (SDK dependency is `livekit_client ^2.15.0`).
- Replaced separate gift and video-entrance presentation paths with one sequential room-effect queue. Premium gift videos and user entrance videos now wait for one another instead of covering/interleaving each other. The source web flow uses a shared premium video queue for these same two effect types.
- Important source correction: a repository-wide source check found no `publish_user_video_entrance(p_room_id)` RPC in the official web branch or its migrations. The speculative optional RPC call was removed from Flutter. Flutter only plays a video entrance when a real `user_video_entrance` room activity event arrives; the event publisher/trigger still needs to be identified or implemented from the actual entrance-equip/join contract before claiming full parity.
- Independent room daily reward is already wired in Flutter (separate per-room/per-user/UTC-day claim, default 10 Coins, atomic wallet credit and distinct ledger entry) and its card is placed in the room UI. It remains inactive until migration `20261215120000_hamsat_room_daily_rewards.sql` is applied to Supabase.
- Commits: LiveKit new-track local mute `60d6d0aa01040dc1b2bbc2ae6998e354fede9e87`; shared effect queue `78a9f01b6c579a480d5ce351bba5a6683879cbc5`; removal of unverified entrance RPC `654d17a0546a074dce32c476517a72d12ebce312`.
- Still pending for room acceptance: identify and connect the real equipped-entrance event publisher; implement the web's full cinematic particle/impact treatment for gifts and bomb; deploy the two updated moderation Edge Functions and apply the staff-role/reward migrations; validate local mute for newly arriving speakers and all effects on two physical devices; verify gift debit-once and reward ledger balances. No migrations/functions were deployed and no build/test/analyze was run.


## Verified entrance RPC correction — 2026-12-15
- Follow-up source-tree inspection found the exact official migration `20261210210000_hamsat_royal_video_entrances.sql` and its return-payload update `20261210223000_hamsat_return_video_entrance_payload.sql`. These define `public.publish_user_video_entrance(p_room_id uuid)`, validate active owned inventory and room membership, insert the `user_video_entrance` event, and return its payload. The earlier note that the RPC was absent was incorrect; the Flutter call has been restored against this verified contract.
- The RPC is called only after room presence and Realtime subscription are established. It returns `published:false` when the member has no active equipped video entrance; the room remains usable if the migration is not deployed.
- Commit restoring the verified RPC call: `59b97d836a4089e2801d794899865e57f8e1f2c3`.


## Supabase room integration applied — 2026-12-15
- Applied migration `hamsat_room_daily_rewards` to the connected Hamsat Supabase project (`httanutoeoowexejhiqc`). Verified both RPCs exist, the settings row is active with default 10 Coins, and both new tables exist. The wallet transaction check was explicitly preserved for every existing type, including the live database's `lucky_gift_reward`, plus `room_daily_reward`. Existing account daily rewards were not changed.
- Deployed `livekit-moderate` version 2 and `livekit-kick` version 2 with owner-or-authorized-staff checks. Both retain JWT verification; staff permissions are checked using the already-applied `has_staff_permission('room_moderation')` function. Existing banned-account checks, member validation, service-role cleanup, and LiveKit token/service configuration were preserved from the Flutter branch sources.
- Verified the live database migration list now includes `hamsat_room_daily_rewards`, reward tables exist, and both reward RPCs are registered. Verified Edge Functions are ACTIVE at version 2.
- Important migration safety fix: live database schema also had `lucky_gift_reward` in its wallet transaction check. Added it to the new reward migration before applying, so the new constraint preserves the existing lucky gift ledger type.
- Commits: migration preservation `cf81026a28b2c050dbb6bd8799ee511c9ca603c8`; moderation publishable-key fallback `62c3b289fa76234203f7a9437ad90e6798ac0b8e`; room integration progress note follows.
- No wallet balances or transaction rows were edited by the migration itself; the new reward only credits Coins when a signed-in room member explicitly claims through the new atomic RPC. No LiveKit connection/token settings changed. No Flutter build or device test was run.

- Room bomb visual follow-up: added an animated radial burst with sparks and an expanding halo behind the explosion icon, while preserving the existing level-specific message and five-second event lifetime. Commit: `161780dd0219fcc12e4d513eeb0486ffa652967d`.
- Live moderation deployments confirmed: `livekit-moderate` v2 and `livekit-kick` v2 are ACTIVE with JWT verification enabled. The room daily reward migration is recorded in Supabase as `20261215122300 / hamsat_room_daily_rewards`; read-only SQL confirmed both RPCs exist, the default amount is 10, the reward is active, and the wallet transaction constraint includes all previous types plus `room_daily_reward`.

- Shared effect queue reference cleanup: corrected the gift-event enqueue path to use the unified gift/entrance queue (not the removed gift-only queue). Verified no stale references remain to the old queue or entrance timer. Commit: `9526a90ac029e951de301056a81b47eeb4dc6042`.

- Gift visual follow-up: added an animated gold/teal radial sparkle and expanding halo around the gift artwork as it enters the shared effect stage. Existing video/audio toggle, sender/recipient text, lucky win data and sequential playback remain intact. Commit: `79068e6403ff92d1f9b544e808a90c08180cbb7f`.


## Native page migration — home, profile and Moments — 2026-12-15
- Home page: default room sort now matches the web's popular default; room cards use a two-column visual grid with room cover, room type, owner avatar/name, public room ID, live member count and top-three rank markers. Removed the extra discover feature block from the home page, retaining the requested primary room filters (الكل / الأكثر نشاطاً / الأحدث) and country filters. Room presence counts refresh every 15 seconds through the existing get_public_room_presence RPC without reloading profile/wallet data.
- Profile / خاصتي: added direct HAMSAT ID copy, explicit level cards for charisma/wealth/VIP, expanded service shortcuts (agency, invite/search members, shop, bag, gifts, moments, messages, notifications, safety), and sign-out. Store now accepts an initial tab so shop opens its catalogue and bag opens owned inventory directly. No account IDs, balances, or inventory rows were changed.
- Moments: replaced the text-only feed with the native web-parity structure: trending/latest/following tabs, all nine official categories, image/video picking and preview name, file size/type validation, upload to the existing hamsat-media storage bucket, and post creation with location, visibility, comment-policy and category fields. Feed loads author profiles, likes, comments, bookmarks, applies mute-author filtering, uses the server's hamsat_can_comment_on_moment permission RPC, and supports like/unlike, comment, bookmark/unbookmark, owner edit/delete, non-owner mute/report, image rendering and manual video playback. Added image_picker ^1.2.3 (Dart 3.10 compatible) while reusing the existing video_player.
- Source contracts reviewed on read-only hamsat-official: moments, moment_likes, moment_comments, moment_bookmarks, moment_mutes, moment_reports, hamsat_can_comment_on_moment, hamsat-media bucket upload path and the advanced Moments migration. No web branch changes and no database migrations were applied.
- Commits: home cards and sort 65b49a6d2a76aa779267ecd3f6d0f912ddf79526; presence refresh b8c68563af1cddf5e7007a2d88cf73c96473a1d8; profile services 3669c7883f5e26824e99c6b505fc8e5744133123; store tab routing 5749b8adf3ec44ecb4e2fb122ff2bf80e6055612; profile sign-out cde35c509f4ebf7d438bc210037b8feb2a987445; Moments media dependency d5a066293ae4fba518f8dda005ee0eab1743d6f3; Moments implementation accefe09416d6bc59c928f7337b8db1d96efefd4; home cleanup 80511e729ccb6b027f61630ff972ead3a6d7df0d.
- Not yet verified: package resolution, Dart format/analyze, image/video storage policy on device, media upload, playback, visibility RLS and real two-account Moments flows. No build or tests run.


## Native private messaging follow-up — 2026-12-15
- Inbox now subscribes to realtime message/conversation changes and polls as a mobile-network fallback every 15 seconds. It computes unread incoming message counts per conversation and displays unread badges. Preview text distinguishes image and voice messages.
- Direct chat now uploads image attachments to the existing private storage bucket hamsat-private-dm, stores only the private media path/type/size on the message row, and creates time-limited signed URLs for authorized conversation participants. Image messages render inline; image uploads are limited to JPG/PNG/WEBP and 5 MB.
- Text messages continue using the existing dm_conversations/dm_messages schema, and conversation creation still uses get_or_create_conversation. Existing account privacy and read receipt updates are retained.
- Source contract reviewed from hamsat-official: private DM upload validates conversation membership, uses hamsat-private-dm, and the web supports image and voice message metadata. Flutter voice-note recording/attachment, playback, privacy, and delete/report controls have since been added; device validation and DM block-list integration remain.
- Commits: realtime/unread inbox f4aaf690eead809a0a05cf6b81e9d9c58850d36e; private image upload a4c1ff37e07b6c8e833dcc64ad4f4d9a7acd3077; signed URL return correction 503d69576cf6bd5f3a3d09afb16037df759ba87e.
- No database changes, no LiveKit changes, no build or tests run.

- Notifications follow-up: Flutter now subscribes to the signed-in user's notifications via Realtime and polls as a fallback. Fetch, mark-one-read and mark-all-read operations are explicitly scoped by recipient_id to the current account rather than relying on row-level policies alone. Commit: 710c2bd3cf85e8f4e1c25290b0f542552aabbf82.

## Native agency center — 2026-12-15
- Expanded the Flutter agency center to match the web role gates: owner/manager see agency balance and member management; owner/manager/agent in recharge-capable agencies see active top-up packages, recharge form and recent recharge history; host/both agencies see host session/gift statistics. Data queries for member lists and recharge records are now conditional on the current role and agency type.
- Added the existing server RPC flows `agent_recharge_user`, `agency_add_member`, and `agency_remove_member` with public-ID validation, receipt reference requirement, payment confirmation warning, role selection, owner protection and refresh after action. No wallet values are edited directly from the client.
- Source contracts checked against `hamsat-official` `agencyScreen` and `js/api.js` RPC argument names and data tables. No database changes or web-branch edits.
- Commit: 5212c2c58f2f33ce7e4e219b7fc5cdc5b24461d1. Not yet compiled or device-tested; no build run.

## Native Super Admin member directory — 2026-12-15
- Added a searchable member directory to the Flutter Super Admin screen using the existing `admin-user-directory` Edge Function, with name/HAMSAT ID search and bounded first-page results.
- Added ban/unban actions through the existing `admin-user-moderate` Edge Function, requiring an explicit confirmation and reason. The UI shows admin accounts as protected; the server remains authoritative for owner/admin protection, session revocation, profile state, audit logging and LiveKit cleanup.
- Verified the connected Hamsat Supabase project reports `admin-user-directory` ACTIVE v2 and `admin-user-moderate` ACTIVE v4, both with JWT verification enabled. No function deployment or database change was made in this step.
- Commit: 30516ae8ea7b43ef730cb1cc5b476aceb8bfc823. Flutter compile and actual admin-action testing remain pending; no build run.

- DM follow-up: added per-account message privacy settings (`everyone/friends/nobody`, online visibility, read receipts), obeyed the read-receipts preference before marking incoming messages read, added per-message delete-for-me/delete-for-both (server's five-minute author window) and message reporting, and added private signed-URL voice-message playback through the existing video player. Voice recording/file attachment is still pending. Commit: 9db47528f10eeb18a667a27d6e0e8e5974ddfa6d.

- Super Admin moderation follow-up: added the member directory with secure Edge Function ban/unban actions (directory v2 and moderation v4 confirmed ACTIVE on the connected Supabase project), plus moment and moment-comment report queues. Moment reports can be moved through review/resolved/dismissed and posts hidden/restored using the existing staff RPCs; comment reports can be status-updated and reported comments removed using the existing staff RPCs. No DB changes or function deployments. Commit: c5be7768f6be0bd2c9c0bb0fa99c995ba8722197.

## Native profile media and inventory follow-up — 2026-12-15
- Profile editor now supports selecting and uploading avatar and cover images to the existing private-user-path `hamsat-media` storage convention, validates JPG/PNG/WEBP and a 5 MB limit, and persists URLs through the existing profile row. Existing avatar/cover URLs remain when the user does not select replacements. Commits: home editor `621a34d79800d22ba5bbcf1d794f4121e7b6e58f`; repository upload/save `24c2b3d7b513902f9e0f13999a7f8d1cb3a23d3f`.
- Store and inventory now display catalog artwork and expose the existing `unequip_shop_item` RPC alongside equip. Commit: `5b04af2c2373a8f5d61172b8cfcdc485d596c82e`.
- These paths are not yet compiled or device-tested. No build run.

- Profile and people follow-up: profile now loads the existing `get_profile_stats` RPC plus XP/level, earned badge catalog entries and the latest owned inventory items. People search now supports friend-request state, avoids duplicate pending/accepted requests, displays incoming/outgoing requests and friends, and can accept/reject incoming requests. Commits: profile insights `7b53cc4da0c6fb1b753edaaf708a1f686e9fb01f`; people requests/friends `b3243c82c0d71601fbb9be5714dc6a9a284c0756`; duplicate-request state `f435fbd1b6f043f0489b0a1f4fca849c1ae8e912`.


## Current implementation snapshot — 2026-12-15 (no-build)
- Implemented on `flutter/android-migration`: room pass; Home room discovery; profile editor with avatar/cover uploads; profile stats/XP/badges/inventory highlights; shop purchase/equip/unequip; Moments media and social actions; inbox text/image, voice playback, privacy, delete/report; friends and requests; recipient-scoped realtime notifications; agency recharge/member/host statistics; Super Admin member directory/ban controls and Moments moderation queues.
- Still incomplete or awaiting implementation: full frame/entrance equipment UI; complete DM block-list and privacy-driven presence; public profile visual/equipment parity beyond the implemented public profile view; Moment view tracking, pagination, comment reporting from member feed and saved-moments screen; complete gift catalog parity/effects in non-room gifting; agency payout/withdrawal/commission details; full admin rooms/staff/agency/catalog/report/audit sections; onboarding/auth edge cases and full English localization.
- All new Flutter work remains uncompiled and untested on devices. No APK/AAB build or CI workflow has been triggered. Keep the single consolidated build deferred until implementation and static review are finished.

- Moments follow-up: added a saved-moments feed tab backed by `moment_bookmarks`, idempotent daily view tracking through `record_moment_views` (50-item batch cap), and member-side reporting for individual comments using the existing `moment_comment_reports` table. Commit: `751cd9467a83b5cf4b13acac3e87e900fbdaed03`.

- Notifications navigation follow-up: tapping a notification now marks it read and routes supported targets to native Moments, inbox, people/friends, store/wallet or room screens; room targets resolve by public room ID or UUID. Unknown targets remain safely read without opening external URLs. Commit: `bc83029a0d7e02aabb7086273294cf2a053523f3`.

- DM voice attachment follow-up: added native audio-file selection for M4A/AAC/OGG/WEBM/MP3/WAV, enforces the existing private bucket's 25 MB limit and MIME allow-list, uploads to `hamsat-private-dm`, and inserts `message_type=voice` rows that use the signed-URL playback widget. Image and audio attachment selections are mutually exclusive. Recording directly from the microphone is intentionally still pending so it can be integrated without interfering with an active LiveKit room microphone. Added `file_picker ^10.3.10`. Commits: dependency `c0384976b3ccfe77a791676cb46de758e7ea5c70`; voice upload/playback `adf1c6437e24fd31e3457d767c5eee003543ee94`; attachment state `14869d263ef4cf1e398db51d3a461e08fe0ee5a3`.

## Native public profile — 2026-12-15
- Added a native public member profile reachable from the People directory. It loads public profile fields, cover/avatar, HAMSAT ID, social statistics, VIP/wealth/charisma levels, XP, badges and owned-item highlights. Actions include follow/unfollow, friend request/accept, private message, block/unblock and user reporting through existing server RPCs. Public email fields are never requested or displayed.
- Commits: public profile page `b51ea58e024e95f99f415a037b8f694d4cc5eff2`; report RPC wiring `05650ee3d679a8a9bb0f71b46a3e66d05867ba40`; People directory route `e0b07cef72a54cca4b38b99d5950a9df863d6cf5`.
- Not yet compiled or tested with two real accounts; no build run.

## Native Super Admin room moderation — 2026-12-15
- Added room directory (latest 100), live presence counts, expandable live roster, seat number/mute state, and moderator actions to mute, unmute and kick a participant. All actions call the existing `admin-room-moderation` Edge Function; no direct client edits to LiveKit, room seats or room membership. Room owner is protected in the UI and again by the server.
- Confirmed `admin-room-moderation` is ACTIVE v1 with JWT verification enabled on the connected Hamsat Supabase project. Commit: `7e4bb3bbda8f4889d405d4dcf371406d09aedf92`.
- Not yet compiled or tested with a real moderator/admin and two room participants; no build run.

## Native Super Admin staff permission manager — 2026-12-15
- Added staff-role listing and edit/add flows using the existing `assign_staff_permissions_v2` RPC. Super Admin can assign or revoke granular permissions for room moderation, report review, limited catalog grants, user bans and Moments moderation; catalog grants are restricted to the exact approved frames/entrances allow-list. Includes active/inactive toggle, public-ID lookup, and protection against assigning staff permissions to the Super Admin account.
- Commit: `cb216ac24ec7ad627837877e065f980b5c030d90`. Needs actual admin account validation and staff test accounts; no build or database change.

- Admin catalog follow-up: the Super Admin gift-grant selector now includes animated entrance items that are intentionally giftable even when their shop `active` flag is false, matching the server-side `admin_grant_shop_item` allow rule. Commit: `b3b282bf6c559a22f10e3dfb0465d7b4c29f7901`.

## Native voice-note recording — 2026-12-15
- Added direct microphone recording in private chats using the existing DM media schema: AAC-LC/M4A, mono 24 kHz, noise suppression/echo cancellation, 0.5–180 second duration cap, and 25 MB maximum. Recording uploads only to the private `hamsat-private-dm` bucket and inserts a `voice` message with duration/type/size metadata. The existing signed-URL voice player handles playback.
- Safety with LiveKit: added a read-only static active-room tracker to `HamsatLiveKitAudio`; voice-note recording is blocked while any LiveKit room remains connected (including a minimized room). This does not change connection, microphone mute, or room audio behavior. The Android workflow already inserts `RECORD_AUDIO` permission and the recorder requests runtime permission.
- Added `record ^6.2.1`. Commits: dependency `655676ff670767a13d9f96aff282534fdebba8b8`; LiveKit active-room tracker `8534549d1bd62c471fbb2d52214439c6606077b4`; recorder integration `b265056dcf0778ad1a4541ee86a7205d5102b773`.
- Still requires Flutter package resolution, compile/analyze and real device testing; no build run.

- Public profile visual follow-up: the native public profile now also fetches and overlays the equipped profile-frame artwork when it is available; a missing/inaccessible frame image does not prevent the profile from opening. Commits: `d97abb4e0b41ec11c30d15af8be90f697a9a1a51`; safe optional lookup `31e3c1faceea4f28d75933928878fb87b02aaf9c`.

## Backend permission audit — action required before moderator rollout — 2026-12-15
- Read-only inspection of the connected production database showed `public.has_staff_permission(text)` currently returns only `public.is_admin()` and does not inspect `staff_roles.permissions`. This means the newly assigned staff permissions are not yet honored by RPCs that rely on this helper (notably report/Moments/catalog-grant entry points), even though the room moderation Edge Function performs its own role check.
- Prepared additive source migration `supabase/migrations/20261215133000_hamsat_enforce_granular_staff_permissions.sql` to make the helper check active staff rows and the requested permission. Commit: `4a24b2120fd9306bb89f215f82334b53340aecd1`.
- IMPORTANT: this migration has NOT been applied to production. It requires separate owner approval after reviewing the permission model. No production schema or data was changed during this audit.

## Native moderator console — 2026-12-15
- Added a separate `StaffToolsScreen`, surfaced only when the signed-in account has an active `staff_roles` row. It respects the assigned permission list and provides room roster/mute/unmute/kick via `admin-room-moderation`, plus member search and ban/unban via the existing user-directory/moderation Edge Functions. Super Admin tools remain separate and ordinary users do not see this entry.
- Report/Moments/catalog-grant staff controls are intentionally not exposed yet: production `has_staff_permission(text)` was verified to return only `is_admin()`. The corrective migration is prepared in source but not applied pending separate owner approval. Commit: staff console `f769d68c8087208dda75ed64f6b9966b9c2885a1`; profile visibility `7de9d6c44baa3cfab2d0279d93c3d1cd2c34c443`.
- Not yet tested with a real staff account. No production DB changes or build.

- Staff console follow-up: fixed the ban/unban list refresh so the updated state appears immediately after a successful moderation action without triggering a nested request while the screen is busy. Commit: `506b5250861c5b2f6c4f22dc98555b7d19b65c96`.


## Production staff-permission migration applied — 2026-12-15
- Owner explicitly approved applying `20261215133000_hamsat_enforce_granular_staff_permissions` to the connected Hamsat Supabase production project.
- `public.has_staff_permission(text)` now returns true for Super Admin or for an authenticated user with an active `staff_roles` row containing the requested permission in `permissions`.
- Verified the live function definition and grants after application: `authenticated` can execute; `anon` cannot. The `staff_roles.permissions` column is `text[]`, matching the migration contract.
- No wallet, Coins, inventory, user/account, LiveKit or web-branch data/settings were changed. No Android/Flutter build was run.
- Current production inspection found zero active `staff_roles` rows, so staff-only permission behavior still requires assigning a test moderator and validating each permission end-to-end. Security advisor results also show pre-existing warnings on other SECURITY DEFINER functions; this migration did not alter them.


## Profile equipment and entrance preview — 2026-12-15
- Extended the native signed-in profile query to include the web client's equipped cosmetic slots: profile frame, frame, entrance, emoji pack, bubble, special item, sound frame and voice wave.
- Added an equipped-items section to the native profile. It resolves only the current user's equipped item IDs against `shop_items`, displays their artwork and labels, and previews equipped entrance MP4 artwork in a muted looping thumbnail when available. Missing animation media falls back safely to a neutral preview tile.
- This is a read-only presentation increment: no equip RPC, inventory, wallet, purchase, LiveKit or production data changes. Existing store equip/unequip actions remain the authority.
- Source commits are recorded in the GitHub history for `flutter/android-migration`; Dart formatting/analyze and device verification remain pending. No APK/AAB build was run.


## Blocked-users management — 2026-12-15
- Added a native blocked-users screen linked from the user's profile services. It loads only the signed-in user's `user_blocks` rows, resolves the blocked members' public profile details, and offers a confirmation-protected unblock action through the existing `unblock_user` RPC using the target public ID.
- The screen is scoped to the authenticated user's own block list and displays public profile fields only; it does not request email or phone data.
- Pending Flutter analysis and two-account/RLS verification. No build was run.


## Direct-message block controls — 2026-12-15
- Direct chats now receive the other participant's user ID from inbox and public-profile entry points. The chat menu exposes block/unblock using the existing `block_user` and `unblock_user` RPCs and confirms the action.
- The chat checks the current user's `user_blocks` relation on open, displays the blocked state, and disables message composition, attachments and voice recording while the user has blocked that participant. No direct table writes are used for blocking.
- Requires two-account testing of block/unblock, server enforcement, and realtime inbox refresh. No build was run.


## Moments pagination and visibility contract fix — 2026-12-15
- Added 60-item range pagination with a native Load More control, append-only loading state and end-of-feed handling; the existing first-page refresh and feed filters remain intact.
- Corrected the new-moment visibility default and Everyone option from `public` to the database's accepted `everyone` value, matching the existing migration constraint. Other values remain `followers`, `friends`, and `private`.
- The existing `record_moment_views` call remains batched to at most 50 IDs per page. Pending compile and live-feed tests; no build was run.

- Follow-up: exposed the already-implemented saved-moments query as a visible `المحفوظة` feed tab; previously the loader supported `saved` but the tab selector did not expose it.


## Latest continuation — 2026-12-15
- Staff tools now load and action moment reports/comment reports through existing `staff_update_moment_report`, `staff_set_moment_visibility`, `staff_update_moment_comment_report`, and `staff_delete_moment_comment` RPCs. Each RPC enforces `moment_moderation` server-side.
- Staff catalog grants now show only the exact `allowed_catalog_items` assigned by Super Admin and call existing `admin_grant_shop_item` with a request UUID; the backend independently validates the allowlist and item types. No new database schema or wallet logic was added.
- Agency recharge history now displays the authoritative `total_commission_dzd`, `agent_commission_dzd`, and `agency_commission_dzd` fields from the web API contract. The current web source has no withdrawal/payout action, so no speculative withdrawal feature was invented.
- Pending before build: Dart format/analyze/tests, compile validation, complete route/backend parity pass, fix/verify the reported split white pane, and two-device tests for LiveKit/audio, gifts, room effects, messaging, staff permissions and agency commissions. No APK/AAB build has been run.

- Build workflow preparation: kept `workflow_dispatch` manual-only, corrected the Kotlin Gradle release-signing injection to place `signingConfigs` inside the generated `android {}` DSL block, and added APK + AAB outputs for both signed release and unsigned debug fallback. This workflow was edited but NOT dispatched; no build has run.


## Validation gate preparation — 2026-12-15
- Added `.github/workflows/flutter-validate.yml`, a validation-only workflow that runs on Flutter-branch source changes or manual dispatch. It resolves packages, checks Dart formatting, runs `flutter analyze`, and executes widget/unit tests. It does not create APK/AAB artifacts and does not invoke Android build commands.
- The separate Android build workflow remains manual-only and was not dispatched. Validation workflow has been committed but has not yet been run; formatting/analyzer/test status therefore remains unknown until CI executes.


## Native authentication localization pass — 2026-12-15
- Localized the native sign-in/sign-up and password-recovery labels, validation text, common Supabase auth errors, reset-link feedback and success states in Arabic and English ARB resources. The public email remains a private sign-in identifier and is not exposed as the profile display name.
- Updated the sign-in widget test to assert the Arabic email label and removed a duplicate assertion. Generated localization accessors are produced by Flutter's gen-l10n during package resolution/build.
- This is a focused auth localization increment, not a claim that the whole app is fully translated. Other feature screens still require a full Arabic/English string audit. No Android build was run.


## First CI validation findings and remediation — 2026-12-15
- The first validation-only CI run resolved Flutter dependencies successfully, then failed at Dart formatting before analyzer/tests. It identified a Dart parser error in the two profile-image upload ternaries in `home_screen.dart`; both were rewritten as explicit nullable initializations and guarded async uploads.
- Updated the validation workflow to run `dart format` across `lib` and `test`, verify the result, then run `flutter analyze` and `flutter test`. If all checks pass, it commits only the formatter changes to the Flutter branch. This workflow still does not build APK/AAB.
- The initial failure has not yet been followed by a confirmed successful validation run. No analyzer/test pass is claimed; the next CI result remains a release gate.


## Validation follow-up — 2026-12-15
- Corrected the nullable voice-recording start timestamp in `inbox_screen.dart` by capturing the nullable field in a local value before calculating elapsed time. This resolves the analyzer's `DateTime?` argument mismatch without changing recording format, upload behavior, or LiveKit integration.
- The prior validation run had formatting success but failed analysis on this type error; widget/unit tests were skipped. A fresh validation run is required for the new commit. No APK/AAB build was run.


## Home and navigation review — 2026-12-15
- Reviewed the native app shell and HomeScreen navigation on `flutter/android-migration`. The bottom navigation order is Rooms, Moments, Messages, My Profile; profile remains last, and Super Admin entry is gated by the server `is_admin` result. Staff tools remain separately role-gated from the profile screen.
- Fixed a defensive rendering edge case: empty/whitespace-only display names and room-owner names now fall back to `عضو` before reading the first character, preventing an empty-string `characters.first` failure on home/profile cards.
- Source commit: `5b1fc3a8965c0d97bc169aa4590ad19666b77bef`.
- Validation-only CI was triggered by the source change and is currently running. No Android build was run. Remaining home acceptance includes real-device layout review, locale completeness, room discovery ordering/filter parity and live data/RLS verification.

- Follow-up profile fix: when editing the profile from the My Profile route, a successful save now refreshes home data, closes the stale profile route, and reopens it with fresh profile/balance data. Cancelled edits leave the profile route open. Commit `79cd8636371c49bb78e196b96c629173f801d18d`. Validation is queued; no Android build.

- My Profile follow-up: successful edits from the profile route now refresh repository data and reopen the route with fresh values; cancelled edits stay on the page. Staff shortcut now requires both `active = true` and a non-empty `permissions` list, so active-but-unprivileged rows do not display the staff entry. Commits: `79cd8636371c49bb78e196b96c629173f801d18d`, `9b94f1ea19c08df840452d842abd7625e7ef821c`. Latest CI for the permissions change is pending. No Android build.

- People/social navigation: accepted friends in the friends sheet now open their native public profile when tapped. Commit `9a87275f703e91655e4e5bdfbc779365137a15d7`. Latest validation is pending; no Android build.


## Social and messaging continuation — 2026-12-15
- Hardened People search by querying handle and display name separately rather than interpolating a user term into a combined PostgREST OR expression; results remain deduplicated and exclude email-shaped handles. Commit `e0a2ef056ababa68f166acbf30a54bffdc84b743`.
- Friend-state lookups now ignore historical rejected requests so an old rejection does not block a new request or mislabel the public profile. Commit `6445119d44d2c70d40240ee89508e610fa35cd3f`.
- Reviewed the public-profile follow/friend/message/block/report flows, blocked-users management, incoming/outgoing/accepted friend lists, inbox realtime refresh and DM block state. The friends list opens public profiles. No changes were made to LiveKit connection, mute, token or room audio behavior.
- Reviewed DM text/image/voice sending, private media signed URLs, read-receipt handling, report/delete actions, and the guard that prevents voice recording while a LiveKit room (including a minimized room) remains active. These paths still require real two-account/device testing.
- Reviewed room entry/exit cleanup, LiveKit connect/mute/permission refresh, seat invitations, realtime room activity, gift/entrance effect queue and cleanup. Source inspection does not prove device audio or effect playback.
- Reviewed Moments range pagination, saved/following/trending filters, mute filtering and batched view recording; reviewed notification realtime/poll refresh and navigation; reviewed welcome intro video sizing/audio and the app shell background/directionality.
- Validation-only workflow run `49585162094` on `flutter/android-migration` completed successfully: dependency resolution, Dart formatting verification, `flutter analyze`, and widget/unit tests all passed. This is source/CI validation only, not Android device acceptance.
- Still release-blocking: reproduce and fix the previously reported split white/HAMSAT screen on a real Android device; verify launcher icon and welcome video on-device; run two-device tests for LiveKit/audio, seats/moderation, gifts/effects, messaging/blocking, Moments privacy and notifications; verify live Supabase RLS and agency/admin role flows. No APK/AAB build was run.


## Native launch surface safeguard — 2026-12-15
- The Android platform directory is generated by the manual Android workflow (`flutter create --platforms=android`) rather than committed in this migration workspace. The reported split white/HAMSAT screen therefore cannot be reproduced from a checked-in Android project or visually confirmed in this environment.
- Updated the manual Android workflow to replace Flutter's default white native launch drawable and generated LaunchTheme/NormalTheme window backgrounds with HAMSAT dark `#120E0A`, while retaining the existing app theme and Flutter UI.
- This is a targeted prevention of a white native launch flash, not proof that the previously reported split-screen runtime issue is fully fixed. The change has not been exercised in an Android build or on a device. Keep the release gate open until installation and first-launch inspection.
- No Android workflow was dispatched, no APK/AAB was built, and no LiveKit, Supabase, wallet, account or production catalog behavior was changed.


## Launch resilience and localization audit — 2026-12-15
- Added a 15-second timeout to welcome-video initialization so a slow/unreachable media host transitions to the existing fallback state instead of leaving the loading indicator active indefinitely. The welcome video still plays with its original audio when initialization succeeds.
- Changed the first-run preference read failure behavior to show the welcome intro rather than silently skipping it when local preferences cannot be read.
- A source scan across 15 native feature screens found extensive hard-coded Arabic UI strings (including rooms, gifts, admin/staff, agencies, messages, people, profile, wallet and safety). Authentication has generated Arabic/English localization, but the rest of the app is not yet fully localized. This remains a release task; do not describe full Arabic/English parity as complete.
- These source changes require fresh Flutter formatting, analysis and widget/unit test validation. Android build and real-device verification remain intentionally pending.


## Notifications Arabic/English localization — 2026-12-15
- Added paired Arabic and English localization resources for the native notifications screen, including its title, mark-all action, empty state, retry action, room-not-found/fallback messages, and sign-in guard.
- Kept notification titles and bodies supplied by the backend untouched because they are content records, not static interface labels. Backend exception details remain visible for diagnosis.
- This is the first post-audit localization increment beyond authentication; remaining feature screens still need the same review. Fresh validation is required after this change. No Android build was run.


## Home and profile editor localization — 2026-12-15
- Added paired Arabic/English resources and replaced the main Home screen and profile-edit form's static interface labels, validation prompts, room creation labels, empty/error states, profile balance label and room fallback labels.
- Localized generic member/room fallback labels without changing stored profile values, room titles/topics, room creation RPC payloads, IDs, or navigation behavior.
- The localization source and ARB resources are updated on the Flutter migration branch only. Fresh CI generation/format/analyze/tests are required; additional feature screens and real-device acceptance remain outstanding. No APK/AAB build was run.


## Android launch-surface hardening — 2026-12-15
- Expanded the Android build preparation step to patch every generated `drawable*/launch_background.xml` and `values*/styles.xml` variant, including Android 12+ `values-v31` resources.
- The generated LaunchTheme and NormalTheme now receive the HAMSAT dark window/splash/status/navigation surfaces, and light system-bar icon modes are disabled.
- This closes the known coverage gap in the previous script, which only patched the base and night styles. It is not yet proof that the user's reported split white/HAMSAT screen is resolved; the generated APK must be visually checked on the affected Android device before release acceptance.


## Wallet and profile visual parity increment — 2026-12-16
- Profile currency cards now use the original HAMSAT coin and diamond artwork. Coins opens the wallet; Diamonds is explicitly shown as not activated, matching the current web UI without inventing a balance or enabling an unsupported feature.
- Wallet now loads the ledger `transaction_type`, distinguishes credits from gift sends and displays the absolute amount with an explicit direction. The wallet hero uses the original HAMSAT coin artwork and includes the web's virtual-currency disclaimer.
- No wallet balance, transaction, account, inventory, RPC, or production database data was changed. Daily reward and transaction mutations remain server-side.
- Source commits: `5dd5b71b0df787b004a128efe4bcf453db541b05`, `5ff05ca09c3dd5390e3178a0e9a1673d2c5370eb`, `325210aafc11ea2046503d6dee0636b81c6e6188`.
- Flutter validation for the profile update passed on commit `5dd5b71`. Wallet validation is pending for the latest commit. No APK build or device acceptance has been performed.
