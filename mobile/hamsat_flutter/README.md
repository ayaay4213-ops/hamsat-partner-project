# HAMSAT Flutter

This is the native Android/Flutter migration workspace for HAMSAT.

## Source of truth

The web application remains in the repository root and the `hamsat-official` branch remains the canonical web source. Flutter work is isolated on `flutter/android-migration`.

## Migration rules

- Preserve the existing Supabase project, schema, policies, and Edge Functions.
- Preserve the existing LiveKit token flow and voice-room permissions. Do not replace or modify production audio behavior during the initial UI migration.
- Never expose Supabase service-role credentials or LiveKit secrets in the mobile app.
- Keep the Arabic RTL experience and HAMSAT's dark, gold, and teal visual direction.
- Port features incrementally and test each feature with separate accounts/devices.
- Do not merge to `hamsat-official`, change Vercel production, or apply production database migrations without explicit approval.

## First migration milestone

Create a Flutter shell, then port authentication, profile, discovery, rooms, and voice in reviewed stages. The current scaffold is not yet a feature-complete app.
