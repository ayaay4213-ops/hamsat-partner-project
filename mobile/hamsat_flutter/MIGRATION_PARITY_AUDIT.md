# HAMSAT Flutter parity rebuild — no-build work plan

Status: active inventory and parity audit. Do not start Android/Flutter builds until all planned implementation and local/static checks are complete.

## Non-negotiable safeguards
- Work only on `flutter/android-migration`.
- Do not merge into or modify `hamsat-official` as part of this migration.
- Keep the existing Supabase project, schema, user IDs, wallets, inventory, and auth accounts.
- Preserve the current LiveKit integration and audio behavior; do not rewrite the audio service as part of UI work.
- No production database migrations unless a concrete incompatibility is proven and separately approved.
- Do not run GitHub Actions Android build workflows during implementation. One consolidated validation/build only after implementation is complete.
- Account/profile icons: align and organize consistently; DO NOT reduce their size.

## Source of truth
The original HAMSAT web implementation on `hamsat-official` is the behavioral and visual reference. Flutter must be a native Flutter implementation, not a WebView wrapper. Reuse the existing Supabase backend and its established RPCs/storage/realtime contracts.

## Inventory found in Flutter
- App/auth: `lib/src/app.dart`, `features/auth/auth_screen.dart`, `features/auth/welcome_intro_screen.dart`
- Home: `features/home/home_screen.dart`, `home_repository.dart`
- Rooms/audio: `features/rooms/room_screen.dart`, `services/hamsat_livekit_audio.dart`
- Moments, inbox, notifications, people, gifts, wallet/store, agencies, games, safety, admin each have a feature screen.
- Existing assets include branding icon; audit must verify exact approved launcher image, splash and media handling.

## Original web reference files
- App shell/navigation: `index.html`, `app.js`, `css/styles.css`
- Room and audio: `js/voice-room.js`, `js/livekit-room.js`, `css/hamsat-room-v3.css`
- Admin: `admin.html`, `js/admin.js`, `css/admin-dashboard-polish.css`
- User profile assets: `assets/me-page/`
- Welcome video: `assets/خلفية الايميل/bayramovaraya56_pindown.io_1796927930.mp4`
- Entrance and gift media: `assets/entrances/`, `assets/gifts/`, `assets/gifts/luxury/`

## Implementation sequence and acceptance gates
1. **Design system and app shell** — establish consistent colors, spacing, typography, safe areas, responsive layout, persistent bottom navigation, loading/empty/error states. Arabic RTL first, English and additional locale infrastructure. No split white pane.
2. **First launch/auth** — brief animated HAMSAT wordmark splash; then the approved welcome video at natural aspect ratio with sound; then email/password sign-in and registration. Keep splash and welcome video distinct. Returning signed-in users go directly to the app. Password reset and old-account password setup supported.
3. **Home and navigation** — rooms-first layout with All/Most active/Latest and country filters; consistent cards and profile icon alignment without shrinking account icons.
4. **Rooms and audio** — compare every room action with web implementation: room header/ID/share, 12-seat visible design where configured, seat ownership, invitations, host/moderator actions, chat/realtime, mute/kick, background, gifts/games, bomb meter. Preserve LiveKit service; test reconnection and two-device audio.
5. **Profile and inventory** — public/private profile data, public ID, frames, entrances, badges, levels, bag/equip/unequip and profile assets.
6. **Gifts and wallet/store** — fixed/lucky/custom/luxury catalogs, previews/effects, recipient selection, idempotent send and exactly-once deduction, transaction history, coins/bonus/diamonds separation, shop purchase/equip.
7. **Moments, messaging, people, notifications** — media upload/playback, comments/reports, private inbox, attachments/voice messages, friends/follows and realtime notifications.
8. **Games and agencies** — synchronized room games and agency/agent recharge/commission flows.
9. **Private admin console** — admin-only entry and server-side permission checks; dashboard sections for users, rooms, reports, staff permissions, gift/catalog grants, agencies, audit/activity. Ordinary users must never see admin controls.
10. **Localization/accessibility/performance** — Arabic and English fully translated, locale selector and persistence, layout direction, readable tap targets, loading/performance/media size.
11. **Parity and regression audit** — map every original web action to Flutter route/action/backend call; no placeholder buttons; check RLS/RPC names and error paths; preserve existing account/wallet/media data.
12. **Single consolidated validation** — static analysis, unit/widget tests, then one Android CI build producing signed APK and AAB. Do not start earlier. After build, test on two real devices before release.

## Current status — 2026-12-15
Implementation has progressed beyond inventory: Home, profile, Moments, messaging, friends, notifications, agencies and parts of Super Admin have native Flutter implementations connected to the existing Supabase contracts. Rooms remain in final source review and device acceptance. The implementation is still incomplete: see `MIGRATION_PROGRESS.md` for the dated list of completed passes and outstanding parity gaps.

Important: source edits and commits are not equivalent to a successful Flutter compile or feature acceptance. Flutter/Dart SDK tools are not available in the current workspace, so these new edits have not been formatted, analyzed, or run on devices. Do not trigger Android/Flutter builds until all implementation and static review are complete. Keep the one consolidated validation/build for the end.


## Additional native implementation updates — 2026-12-15
- Added public member profile pages, follow/friend/message/block/report actions, profile frame artwork, social statistics and profile rewards.
- Added private voice-note file attachment and microphone recording with a LiveKit-active-room guard; room audio behavior itself is unchanged.
- Added separate active-staff tools for room moderation and user bans; Super Admin has member directory, user moderation, room roster, granular staff assignment, moment/comment reports and catalog grants.
- Historical note: the production permission helper correction was applied and verified on 2026-12-15 after explicit owner approval. It checks Super Admin OR an active staff role with the requested permission. There are currently zero active staff-role rows, so actual staff end-to-end tests still require an approved test account.
- No Flutter/Dart SDK is available in the current execution workspace. Delimiter-level source checks passed for the changed Dart files, but this is not a substitute for `flutter analyze`, tests or a device build. Do not build yet.


## Production staff-permission migration applied — 2026-12-15
- The owner approved and the migration `20261215133000_hamsat_enforce_granular_staff_permissions` was applied to the connected Hamsat production project.
- Verified `has_staff_permission(text)` now checks `is_admin()` OR an active `staff_roles` row whose `permissions` array contains the requested permission.
- Verified execution grants: authenticated = true; anon = false. `staff_roles.permissions` is `text[]` as expected.
- This resolves the helper mismatch in the database, but actual report/Moments/catalog-grant flows still need end-to-end testing with a real active staff account. Production currently has zero active staff-role rows.
- No Flutter build was run; all no-build and branch safeguards remain in force. No wallet, inventory, account or LiveKit data/settings were changed.


## Profile equipped-cosmetics parity increment — 2026-12-15
- Native profile data now requests the equipped cosmetic IDs present in the web profile contract and displays the user's equipped items, including entrance animation previews where an `animation_url` is available.
- The display is read-only and uses the existing `shop_items` rows; purchase/equip/unequip remains on existing server RPCs. No wallet or inventory mutation was introduced.
- Pending validation: ensure the current production schema exposes all selected profile columns, compile the `video_player` integration, and verify animation playback/performance on Android. No build was run.


## Blocked-users parity increment — 2026-12-15
- Added a native blocked-members list and unblock flow backed by the existing `user_blocks` relation and `unblock_user` RPC. It is scoped to the authenticated user's own block list and displays public profile fields only.
- Compile, RLS and two-account tests remain pending. No APK/AAB build was run.


## Direct-chat block/unblock parity increment — 2026-12-15
- Added block/unblock controls in the direct-chat header using existing server RPCs, a current-user block-state check, and a clear blocked-state banner that disables sending/attachments/recording.
- Wired the other participant ID through inbox and public-profile navigation. Compile and two-account enforcement tests remain pending; no build was run.


## Moments feed paging and visibility contract — 2026-12-15
- Added native offset/range pagination in 60-row pages with a Load More control and independent loading state.
- Aligned the visibility option with the production constraint: `everyone` rather than unsupported `public`; retained followers/friends/private values.
- Existing view tracking stays capped at 50 IDs per batch. Analyze and device testing remain pending; no build was run.

- Follow-up: added the saved moments feed to the visible tab selector so users can actually reach their bookmarked moments.


## Latest parity increments — 2026-12-15
- Staff moment and comment moderation now exposes review status, hide/restore, and comment removal through the existing RPCs, all guarded by the server's `moment_moderation` permission.
- Staff catalog grants now load only the staff role's `allowed_catalog_items` and call `admin_grant_shop_item`; the production function enforces the allowlist and restricts non-admin staff to supported cosmetic item types.
- Agency recharge history now shows the web contract's total, agent and agency commission amounts. No withdrawal flow was found in the web source, so none was fabricated.
- Profile equipment previews, blocked-user management, direct-chat block controls, Moments saved tab/pagination and visibility contract corrections are recorded in the progress log.
- Still release-blocking: Flutter SDK analysis/format/tests and build, the user's previously reported split white/HAMSAT screen (must be visually reproduced and fixed), and real two-device acceptance for audio, gifts/effects, rooms, messages and staff permissions. No build has been run.


## Validation-only CI gate — 2026-12-15
- Added a separate Flutter validation workflow for `flutter/android-migration` that runs package resolution, Dart formatting check, `flutter analyze`, and `flutter test` only. It contains no APK/AAB build steps.
- This separates source validation from the final Android build and preserves the one-build-at-the-end rule. The workflow has not yet been dispatched or observed running; no compile/test pass is claimed.


## Authentication localization follow-up — 2026-12-15
- Added Arabic/English localization keys for native sign-in, sign-up, password reset/recovery, validation and common authentication feedback. Updated the auth screen to use generated localization accessors and aligned the widget test with the Arabic default locale.
- Remaining localization scope: audit all feature screens for hard-coded strings, verify generated localization, run format/analyze/tests in the validation-only workflow, and inspect the UI on an Android device. No Android build was run.


## CI remediation status — 2026-12-15
- First validation run completed dependency resolution but failed during formatting. The log exposed a parser error in the home profile image upload conditional expressions; the source was rewritten using explicit null initialization and guarded awaits.
- Validation workflow now formats Dart sources, verifies formatting, analyzes and tests, and only then commits formatting changes. It remains validation-only, with no Android build commands.
- Awaiting a successful post-fix validation run. The original split-screen issue and real-device/two-account tests remain open; do not build until all release gates pass.


## Home/navigation audit follow-up — 2026-12-15
- Confirmed the current Flutter shell uses a four-destination bottom navigation with Rooms first and My Profile last. Moments and Messages open their native feature routes; the profile route loads the current account data and exposes profile editing/sign-out. Super Admin entry is only rendered when the `is_admin` RPC returns true; staff tools are separately gated.
- Corrected empty display-name/room-owner-name handling in HomeScreen to avoid indexing the first character of an empty string. Commit `5b1fc3a8965c0d97bc169aa4590ad19666b77bef`.
- CI validation for this commit is pending. The earlier validation run passed, but this latest change is not yet validated. Do not build Android yet.

- Found and fixed stale profile data after edits from the My Profile route: successful save refreshes the home repository, then reopens the profile route using newly loaded data; cancel leaves the route unchanged. Commit `79cd8636371c49bb78e196b96c629173f801d18d`. CI validation pending.

- Profile review found stale profile data after edit and a staff shortcut shown for active rows even if no permissions were assigned. Fixed successful edit refresh/reopen and require active staff with non-empty permissions before showing the shortcut. Commits `79cd8636371c49bb78e196b96c629173f801d18d`, `9b94f1ea19c08df840452d842abd7625e7ef821c`. Validation pending.

- Added navigation from the accepted-friends list to each friend's native public profile. Commit `9a87275f703e91655e4e5bdfbc779365137a15d7`. CI validation pending.


## Social, messaging and cross-feature source audit — 2026-12-15
- People search now queries handle and display name separately and deduplicates by profile ID. Historical rejected friend requests are excluded from active friend-state detection. Changes: `e0a2ef056ababa68f166acbf30a54bffdc84b743`, `6445119d44d2c70d40240ee89508e610fa35cd3f`.
- Reviewed public-profile actions (follow, friend request/accept, DM, block/unblock, report), accepted-friends navigation, blocked-user list, inbox polling/realtime and direct-chat block controls.
- Reviewed direct-message text/image/voice paths, private storage signed URLs, read receipts, report/delete actions and the no-recording-while-LiveKit-room-active guard. No LiveKit audio code was changed.
- Reviewed room presence enter/leave cleanup, LiveKit connection and permission refresh calls, invitations, realtime event handling and queued gift/entrance overlays; device-level sound/effect playback remains unverified.
- Reviewed Moments 60-row pagination, saved/following/trending paths, mute filtering and view RPC batching; notification polling/realtime and route handling; app shell layout/background and welcome-video natural aspect-ratio/audio configuration.
- Validation-only run `49585162094` passed package resolution, Dart formatting, `flutter analyze`, and widget/unit tests on the latest code. This does not verify Android rendering, audio routing, media codecs, Supabase RLS with multiple accounts or production permissions.
- Release remains blocked by the user's previously reported split white/HAMSAT screen pending device reproduction, launcher icon/welcome video visual check, two-device end-to-end acceptance for rooms/audio/gifts/DM/social flows, and live RLS/agency/staff permission verification. No Android build was dispatched.


## Native launch surface safeguard — 2026-12-15
- The Android platform directory is generated by the manual Android workflow (`flutter create --platforms=android`) rather than committed in this migration workspace. The reported split white/HAMSAT screen therefore cannot be reproduced from a checked-in Android project or visually confirmed in this environment.
- Updated the manual Android workflow to replace Flutter's default white native launch drawable and generated LaunchTheme/NormalTheme window backgrounds with HAMSAT dark `#120E0A`, while retaining the existing app theme and Flutter UI.
- This is a targeted prevention of a white native launch flash, not proof that the previously reported split-screen runtime issue is fully fixed. The change has not been exercised in an Android build or on a device. Keep the release gate open until installation and first-launch inspection.
- No Android workflow was dispatched, no APK/AAB was built, and no LiveKit, Supabase, wallet, account or production catalog behavior was changed.


## Native splash regression follow-up — 2026-12-15
- Build workflow now patches generated Android resource variants, including Android 12+ styles, rather than only the two legacy theme files.
- A real-device screenshot/launch verification remains mandatory for the reported split white/HAMSAT display. Do not mark this issue closed from source inspection alone.
