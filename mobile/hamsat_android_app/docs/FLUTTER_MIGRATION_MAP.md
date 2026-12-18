# HAMSAT Flutter migration map

## Guiding approach

This is a controlled native migration, not a blind copy of web files and not a rebuild of the backend. The web branch is the reference implementation. Work only on `flutter/android-migration`; keep `hamsat-official` untouched.

Keep the existing Supabase project, schema, authentication rules, storage and realtime behavior. Keep the existing LiveKit project and validate its current token/room flow before changing any audio integration. Keep the WebView compatibility shell until each native replacement passes its acceptance checks.

## Current implementation snapshot — 2026-12-18

The Flutter app currently starts through `AuthGate`, which restores the Supabase session and routes signed-in users to the native `HamsatHomeScreen`. The WebView is retained as a compatibility route/fallback; it is not accurate to describe the entire app entry point as a WebView shell.

| Feature | Current Flutter implementation | Still required before calling it migrated |
|---|---|---|
| Auth | Email/password sign-in, registration, password reset and session restore; native bronze/gold login panel now uses the approved HAMSAT logo and the original second welcome video with looping audio | Verify video playback/audio lifecycle plus registration/confirmation/reset and session behavior on a real device |
| Home/navigation | Native rooms list, topic/search filters, create-room flow, four-tab IndexedStack; first visual port adds responsive two-column room cards and the floating bronze/gold four-tab navigation from the web CSS | Continue comparing room metadata/announcements and visual details; test create-room upload/RPC against live account |
| Rooms/voice | Native voice-room screen; seats, presence, chat, invitations, room events, LiveKit join/mute/reconnect paths; visual pass adds centered host seat and responsive 4/5-column bronze/gold seat layout | Two-device tests for microphone, mute, reconnect, seat/invite permissions and minimize/audio lifecycle |
| Gifts/games | Gift sending/effects and room game/background screens exist | Compare fixed/lucky/custom/luxury catalog, ordering, prices and effects against web; verify bomb levels and do not regress luxury gifts |
| Messages | Native inbox and text conversations/realtime | Test two accounts; media/voice messages are not implemented and require approved DB changes |
| Moments | Native feed and image publishing/interactions | Test image upload, feed refresh, reactions and comments on a real account; video is not supported by current live schema |
| Profile | Native profile, edit name/bio/country, avatar and cover upload, level display | Test uploads and updates; frames, entrances, full appearance/settings still outstanding |
| Wallet | Native balance, daily reward RPC and transaction list | Verify balance/ledger/RLS with real account; recharge/purchase integration and all transaction types remain to verify |
| Store | Native catalog, inventory, purchase/equip/unequip RPC calls | Verify server RPC contracts, item types, expiry and purchase/equip behavior with test account |
| Agencies | Native agency members, ledger, commission wallet/stats and recharge actions | Test owner/manager/agent/host permissions; live top-up package table was empty at last check |
| Admin | Native reports, user directory and room moderation via deployed Edge Functions | Verify owner-only access and each moderation action using a real authorized admin account |
| Branding/assets | Shared bronze/gold theme, floating navigation, approved HAMSAT logo and selected welcome video are packaged in Flutter; APK workflow now generates Android launcher icons from the approved logo | Cairo font, entrance videos, gift media, room backgrounds and remaining branded assets still need page-specific integration |

The current live database does not expose message media/audio columns or a moments video URL. Do not claim these features are migrated, and do not apply schema migrations without explicit approval. The top-up package table was empty at the last check; do not invent or create recharge packages.

## Visual migration progress

The native visual pass now follows the original web bronze/gold tokens: warm dark backgrounds, bronze surfaces, gold borders and gradients, outlined fields, and floating four-item navigation. The home screen uses responsive two-column image cards with topic and room-ID labels and the approved brand mark. Auth now includes the approved logo and the original second welcome video with audio. The room seats place the host in a centered first seat followed by a responsive four/five-column seat layout. Profile, moments, inbox, wallet, store, agency, admin, room games and room backgrounds have also been aligned to the shared bronze/gold surfaces. The APK workflow now generates the approved Android launcher icon. These are native Flutter widgets; the web branch remains unchanged.

This remains a page-by-page migration. Moments, inbox, profile, wallet/store, agency and admin still need detailed visual matching. The approved Cairo font has not yet been found in the source tree, so it is not claimed as embedded.

## Required structure for a feature

As a feature becomes substantial, keep its code within its own folder. A typical feature can contain:

- `presentation/`: screens and UI widgets.
- `application/`: controllers, state and use cases.
- `data/`: repositories and remote/local data sources.
- `domain/`: feature models and contracts when they add value.

Do not create empty layers just for ceremony. Start small and split when the feature needs it.

## Integration boundaries

- Shared Supabase setup belongs in `lib/core/`; screens must not create independent clients.
- LiveKit connection and audio lifecycle belong behind a shared voice service/repository, not inside room widgets.
- Request device permissions at the point of need and handle denial consistently.
- Secrets and service-role keys must never be placed in Flutter source code.
- Reuse approved HAMSAT assets; do not redraw or replace branding without approval.

## Completion gate for each feature

1. Compare the web behavior and visual states.
2. Implement the Flutter screen and its data/logic boundary.
3. Check loading, empty, error, offline and permission-denied states.
4. Add focused tests for important behavior.
5. Run formatter, analyzer and tests in CI.
6. Only then mark the feature migrated and move to the next one.

## Latest CI verification

Commit `3b3e6643913adc81720d8945bd22fae21b47e7dd` passed the Flutter formatting/analyzer workflow and the signed release APK workflow on 2026-12-18. This proves the source analyzed and an APK was built/signed; it does not prove real-account, two-device, audio, backend-permission or feature acceptance tests passed.

## Not yet complete

The Flutter feature screens are a partial native migration, not a complete replacement of the original web application. Keep the original web implementation available until each feature above has passed its own acceptance checks.
