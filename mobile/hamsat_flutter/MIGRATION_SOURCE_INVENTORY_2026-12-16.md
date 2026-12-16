# HAMSAT source-to-Flutter inventory — 2026-12-16

## Scope and safety
- Canonical source: `hamsat-official` at `756e618299795c46fb815ffe40c7d27e0d9ae9ee`.
- Native migration target: `flutter/android-migration` at `fb990052ee6e65661d84bbbd1cba4ac4b5776a35`.
- `hamsat-official` was read only. No branch refs were moved and no source files were changed.
- Supabase accounts, balances, wallet history, inventory and LiveKit production settings were not modified during this audit.

## Repository comparison
- Recursive Git trees: source branch 379 entries; Flutter branch 451 entries; neither tree was truncated.
- Every one of the 379 source-tree paths exists in the Flutter branch.
- GitHub compare reports Flutter branch is 469 commits ahead and 0 behind the source base.
- The compare contains 49 changed paths: 47 added and 2 modified.
- The 47 additions include the native Flutter project, migration documents and Flutter workflows.
- The two modified paths outside the Flutter project are:
  - `supabase/functions/livekit-kick/index.ts`
  - `supabase/functions/livekit-moderate/index.ts`
- Two additional SQL migration files are present on the Flutter branch. They are not part of the web-to-Flutter UI port and must be reviewed separately before any database rollout.
- The original web files and assets remain in the Flutter branch unchanged. This is expected as source/reference retention; their presence does not mean their screens have been ported to native Flutter.

## Native Flutter coverage found
Native Dart files exist for:
- app shell and auth/welcome
- home/discovery
- rooms and LiveKit audio service
- profile/public profile/people
- gifts and wallet/store
- moments
- inbox/messages
- notifications
- games
- agencies
- admin and staff tools
- safety/reporting

## Confirmed gaps / acceptance risks
- `MIGRATION_PROGRESS.md` itself marks many feature areas as implemented but device/backend acceptance pending.
- LiveKit is explicitly partial and requires real microphone, reconnect, mute/unmute and two-device network testing.
- Messaging has native implementation, but two-account privacy/RLS and attachment/voice flows still require device validation.
- Room gift overlay/effects, cinematic impact/particle treatment, equipped entrance event integration and other room acceptance items are still listed as pending in the progress record.
- Admin/staff flows require a real active staff test account and server-side permission verification.
- Arabic localization and UI parity require further review.
- The current inbox and home Flutter screens use standard Flutter `Scaffold` / `AppBar` structures; code presence alone does not establish visual parity with the custom web shell.
- No physical-device visual or functional parity is established by this inventory.

## Validation status at audit time
- The latest successful Flutter validation run visible in Actions was run 49641296815 against older commit `d56458a16236370ef891cebc98b75b405bfce46c`.
- The current branch head `fb990052ee6e65661d84bbbd1cba4ac4b5776a35` is newer than that successful run. It must receive its own validation.
- No APK/AAB was built as part of this audit.
- Do not call the migration complete or release-ready until current-head CI, route/backend parity review and two-device/device acceptance gates pass.

## Next implementation order
1. Rebuild the app shell, navigation, home and inbox to match the canonical web experience in native Flutter.
2. Continue room/profile/gifts/moments/store/admin parity without changing LiveKit behavior or financial data paths.
3. Verify assets (launcher icon, welcome video, entrances, gift media) are actually wired to native screens.
4. Run current-head format/analyze/tests, then device acceptance.
5. Produce one consolidated APK only after the above gates pass.
