# HAMSAT Android (Flutter)

## Current state

This folder is the Android/Flutter work area. The current app is a Flutter shell that opens the existing HAMSAT web experience in an embedded WebView. It is **not yet a full native Flutter port**.

The original web app remains the source of truth for existing behavior, visual identity, assets, Supabase data, and LiveKit room behavior.

## Safety rules

- Work only on the `flutter/android-migration` branch.
- Never edit or replace `hamsat-official` as part of Flutter work.
- Do not create a second Supabase project or migrate the existing database.
- Preserve the existing LiveKit project and room behavior.
- Do not remove the current WebView shell until the equivalent native feature has been implemented and tested.
- Do not start an APK build just to check unfinished code. First run static analysis and focused tests in CI.

## Project organization

- `lib/app`: app startup, root widget, navigation.
- `lib/core`: shared configuration, theme, errors, networking and reusable infrastructure.
- `lib/features`: one isolated module per HAMSAT feature.
- `assets`: approved HAMSAT images, icons, animations, audio and other local resources.
- `test`: unit and widget tests.
- `docs`: migration decisions, feature map and verification notes.

Feature modules must not become one large screen or one large Dart file. Keep UI, application logic and data access separated within each feature as it grows.

## Migration rule

Migrate one vertical slice at a time: screen + state/logic + data integration + permissions + tests. Keep the web implementation available as a reference until the Flutter version passes the same behavior checks.

See [the migration map](docs/FLUTTER_MIGRATION_MAP.md) before adding a feature.
