# HAMSAT Flutter migration map

## Guiding approach

This is a controlled native migration, not a blind copy of web files and not a rebuild of the backend. The web branch is the reference implementation. Flutter owns the Android UI as native screens are migrated.

Keep the existing Supabase project, schema, authentication rules, storage and realtime behavior. Keep the existing LiveKit project and validate its current token/room flow before changing any audio integration.

## Planned feature boundaries

| Order | Flutter feature | Scope to compare with the web source |
|---|---|---|
| 0 | Foundation | App theme, navigation, configuration, error handling, logging and test conventions |
| 1 | Auth | Welcome, registration, login, session restore and account state |
| 2 | Home | Main navigation, room discovery, announcements and daily entry points |
| 3 | Rooms | Room view, members, 12 seats, host controls, chat, invitations and permissions |
| 4 | Voice | LiveKit connection, microphone, mute, reconnect, audio lifecycle and minimize behavior |
| 5 | Gifts and games | Gift catalog, sending, effects, lucky/fixed gifts, room games and bomb levels |
| 6 | Messages | Conversations, text, media, voice messages and notifications |
| 7 | Moments | Upload, playback, reactions and comments |
| 8 | Profile | User data, appearance, frames, entrances and profile settings |
| 9 | Wallet and store | Balances, transaction history, recharge, inventory, backgrounds and purchases |
| 10 | Agencies | Agency information, members, commission-related screens and recharge workflows |
| 11 | Admin | Owner-only access, roles, moderation, room tools, catalog tools and reports |

The order may be adjusted only after dependencies in the existing web source are inspected. Do not implement finance rules from assumptions; verify the existing server-side rules first.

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
- Permissions are requested at the point of need and handled consistently.
- Secrets and service-role keys must never be placed in Flutter source code.
- Existing web asset files should be catalogued and reused where suitable; do not redraw or replace approved HAMSAT branding without approval.

## Completion gate for each feature

1. Compare the web behavior and visual states.
2. Implement the Flutter screen and its data/logic boundary.
3. Check loading, empty, error, offline and permission-denied states.
4. Add focused tests for important behavior.
5. Run formatter, analyzer and tests in CI.
6. Only then mark the feature migrated and move to the next one.

## Explicitly not complete yet

The current Flutter entry point is a WebView shell. No feature in the table above should be marked as natively migrated until its Flutter implementation and behavior have been verified.
