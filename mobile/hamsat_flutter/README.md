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

## Current migration milestone

- The native app initializes `supabase_flutter` with the existing HAMSAT project URL and public publishable key.
- `HamsatSupabase` centralizes access to the client, current user/session, and auth-state stream.
- No database schema, RLS policy, Edge Function, wallet, gift, or LiveKit configuration is changed by this milestone.
- Authentication screens and native email-link callback handling are the next implementation step; do not treat SDK initialization alone as a completed login flow.

## Migration sequence

Port authentication and profile first, then discovery and rooms, then LiveKit voice, followed by chat, gifts/economy, wallet, messages, moments, store/inventory, and admin/moderation. Verify each module against the existing web behavior before moving on.
