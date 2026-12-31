# HAMSAT Android — Native Flutter

## Current state

The Android app is a native Flutter application. The former embedded WebView screen, its source file, the `flutter_inappwebview` dependency and the WebView-specific Gradle patch have been removed. Do not reintroduce a WebView fallback for unfinished routes.

The original `hamsat-official` web branch remains the visual and behavioral reference. It is not modified by Android migration work.

The native app currently contains dedicated Flutter screens for authentication, home/rooms, voice rooms, moments, inbox and conversations, own/public profiles, friends, search, notifications, family, CP, wallet, store/inventory, tasks/levels, agencies, room backgrounds/games and the admin console.

This is not yet a declaration of full feature parity. A successful analyzer run or APK build proves that source analysis/build steps passed; it does not prove all backend actions, room audio, permissions or visuals have passed on real devices.

## Safety rules

- Work only on `flutter/rebuild-clean` for current Flutter development.
- Never edit or replace `hamsat-official` as part of Flutter work.
- Preserve the existing Supabase project, schema, auth rules, storage, RLS and realtime contracts unless a specific approved migration is required.
- Preserve the existing LiveKit project and room/token flow.
- Do not invent balances, prices, exchange rates, recharge packages, agency commissions or financial rows.
- Do not expose email addresses, phone numbers, secrets or private wallet details on public profiles.
- Do not mark a feature complete until its native UI, data actions, loading/error/empty states and acceptance checks have been reviewed.
- Keep the HAMSAT visual direction: RTL, dark warm brown/black, bronze and gold; no purple.

## Project organization

- `lib/app`: app startup and root navigation.
- `lib/core`: shared configuration, theme, networking and reusable widgets.
- `lib/features`: native Flutter feature modules.
- `assets`: approved local brand assets.
- `test`: focused unit/widget tests as they are added.
- `docs`: migration decisions, feature map and verification notes.

## Migration rule

Migrate and verify one vertical slice at a time: screen, state/logic, data integration, permissions, empty/error/loading states and tests. The web branch is a reference only; the Android app must remain native Flutter.

See [the migration map](docs/FLUTTER_MIGRATION_MAP.md) for the current feature-by-feature status.
