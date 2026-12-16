# HAMSAT web to native Flutter feature map

Date: 2026-12-15
Reference: hamsat-official (read-only)
Implementation: flutter/android-migration
Build policy: no Android build or workflow dispatch until the migration and checks are complete.

## Confirmed parity work remaining

| Web capability / reference | Current Flutter implementation | Migration work required |
|---|---|---|
| SPA shell, route handling, persistent tab bar — js/app.js, index.html | app.dart, home_screen.dart | Rebuild one consistent native app shell; fix selected tab state; implement actual profile route instead of opening the edit dialog from the profile tab; preserve tab state and navigation. |
| Home discovery, rooms, countries, activity sorting | home_repository.dart, home_screen.dart | Retain All / Most active / Newest and country filters; port complete room cards, room discovery states, announcements and offers where present in web. |
| Public/private profile, levels, equipped frames, inventory, entrances, badges — js/api.js, assets/me-page/ | Home profile summary only; store inventory is separate | Build full profile and bag routes; map every equipped field and asset; keep public ID under username; keep private wallet/account data private. |
| Room UI and actions — js/voice-room.js, js/livekit-room.js, css/hamsat-room-v3.css | room_screen.dart, hamsat_livekit_audio.dart | Port room header/share/ID, seat presentation and invites, host/moderator actions, mute/kick, emoji, chat/gift/game tabs, backgrounds, room banners and floating/minimized audio. Verify every RPC and permission before wiring. |
| Fixed/lucky/custom/luxury gifts and cinematic previews — js/app.js, css/gift-cinematic.css, assets/gifts/ | Basic active-gift grid and room gift picker | Recreate four catalog categories, media previews/effects, recipient avatar selection, quantity options and send confirmations. Preserve exactly-once wallet deduction and request IDs. Never disturb working luxury web assets. |
| Wallet, recharge/store, purchase and inventory — js/api.js | store_screen.dart | Verify Coin/Bonus Coin/Diamond separation, transactions, purchase/equip/unequip and recharge flows against web RPCs; no schema changes without approval. |
| Moments and social interactions | moments_screen.dart | Port image/video upload and playback, saved moments, comments, likes, privacy and reporting. |
| Direct messages and notifications | inbox_screen.dart, notifications screen | Port realtime conversation updates, attachments, voice notes, unread states and notification routing. |
| Games and agencies | Games and agencies modules | Compare all game types, realtime synchronization, agency roles, agent recharge/commission and withdrawal/reporting flows. |
| Super Admin and delegated moderation — admin.html, js/admin.js | admin_screen.dart | Port owner-only dashboard, user lookup/actions, room controls, staff permissions, allowed catalog gifts, moderation, audit logs and agency tools. Keep admin controls invisible to normal users and rely on server authorization. |

## Known native defects to fix during the shell phase
1. Bottom navigation uses a hard-coded selected index of 0.
2. The خاصتي / profile destination currently calls _editProfile(...) directly rather than opening a full profile page.
3. The current home view is a directory and summary, not yet the complete web home/profile experience.
4. Room screen has basic presence/seats/chat/audio/bomb/gifting, but not the full web room experience.
5. The standalone gift page is a simple database grid, not the full web catalog and cinematic send experience.

## Data and safety invariants
- Use the existing Supabase project and current account IDs; do not migrate or duplicate users.
- Preserve wallets, inventory, gift catalog IDs, transaction history and room ownership.
- Preserve the existing LiveKit token function and project; do not rewrite the audio path while porting UI.
- Never display email addresses as public handles.
- Do not expose balances to other users.
- Admin authorization must be checked server-side.
- Account icons are to be aligned and spaced consistently, not reduced in size.
- Keep hamsat-official read-only; all Flutter implementation belongs on flutter/android-migration.

## Acceptance definition
A feature is not complete because a Dart screen exists or an APK compiles. It is complete only when its web behavior has a native Flutter equivalent, uses the correct existing backend contract, handles loading/empty/error/realtime states, and passes the agreed device test. One consolidated Android build is reserved for the end.