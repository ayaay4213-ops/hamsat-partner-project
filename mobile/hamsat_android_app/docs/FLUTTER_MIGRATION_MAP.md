# HAMSAT Flutter migration map

## Guiding approach

This is a native Flutter migration, not a WebView wrapper and not a backend rebuild. The `hamsat-official` branch is the source reference for original behavior and visuals. Work only on `flutter/rebuild-clean`; keep the `hamsat-official` source branch untouched.

The WebView compatibility screen and dependency have been removed. Unknown routes must show a clear native unsupported-state message rather than silently opening the website.

Keep the existing Supabase project, schema, authentication, storage, RLS and realtime behavior. Keep the existing LiveKit project and validate room/audio behavior before changing server contracts.

## Current implementation snapshot — 2026-12-26

| Feature | Native Flutter implementation now present | Still required before acceptance |
|---|---|---|
| App shell | Native Flutter startup, auth gate, root navigation and four RTL tabs. No WebView package, screen or fallback remains. | Verify fresh install, login/session restore, app resume and logout on Android 15. |
| Auth | Native email/password login, registration, password reset and approved HAMSAT welcome media. | Real-account verification, password reset and welcome video/audio lifecycle on device. |
| Home/rooms list | Native rooms feed, search/filter, room cards, room creation and four-tab navigation. | Compare all card states, sorting and create-room flow against the original. |
| Voice rooms | Native LiveKit room, seat reservation/leave, host/member seats, room presence, invitations, chat, room events, gifts, games, backgrounds, bomb progress, minimize and an eight-control audio/tool dock. | Two-device/two-account tests for join/leave, mic permission, mute, remote audio mute, speaker routing, reconnect, invitations, gifts, bomb, and minimize while audio continues. |
| Room visuals | Circular avatar seats, seat numbers, host profile fallback, compact connection status, bronze/gold surfaces and room controls. | Pixel-level comparison on multiple Android screen sizes with the original room screenshots. |
| Gifts | Native catalog and room gifting flows with fixed/lucky/custom/premium categories, quantities, RPC sending and gift effects. | Validate each catalog category, price, effect, duplicate protection and recipient balance with test accounts. |
| Messages | Native inbox and direct conversation screen with realtime text, image and voice-message paths. | Two-account tests for conversation creation, delivery, read state, media privacy, recording/playback and block behavior. |
| Moments | Native feed, profile moments, media display, likes, comments, bookmarks and report actions. | Test publishing/upload, feed refresh, video/image playback, privacy and moderation on a real account. |
| Own profile / Me | Native profile editing, avatar/cover upload, daily reward, level and membership panels, social counters, currency cards, eight quick services, saved moments and additional service directory. | Compare exact spacing/icons/assets to the original; test profile uploads, daily claim and all service routes. |
| Public profiles | Native public member page from search, friends and room seats; follow, friend request, DM, gift, CP invite, moments, report and block/unblock. | Verify each action against backend RLS and two accounts; compare profile frames and public/private field visibility. |
| Wallet/withdrawals | Native wallet, transaction history and host withdrawal UI. | Test ledger/RPC and withdrawal permissions with test accounts; do not use real money. |
| Store/inventory | Native catalog, item details, purchase/equip/unequip and inventory flows. | Validate all item types, expiry, ownership and server-side purchase checks. |
| Friends/search/notifications/family/CP | Native pages and data flows; search/friends open the native public profile. | Two-account acceptance tests for follow, friend request, family code join, CP invite/accept, notifications and realtime refresh. |
| Agencies | Native agency membership, recharge/commission and host-stat views. | Live agency/package data and role-permission tests are still required. Do not seed fictional agencies. |
| Admin | Native grouped HAMSAT control center for catalog/gifts, rooms/games/bomb, moderation/reports, agencies/staff permissions, finance and audit/feedback. | Test with the authorized manager account. Recharge packages, agencies, staff roles and exchange-rate tables were empty at the last database review; no fake rows or prices are to be created. |
| Branding/assets | Warm dark brown/black, bronze and gold, approved launcher icon, RTL layout and HAMSAT icon sprite. | Final page-by-page comparison of original art, entrance/gift media, room backgrounds and icon sizing. |

## Native-only verification

The Android source tree has no `web_shell` directory or WebView screen. `pubspec.yaml` no longer includes `flutter_inappwebview`, and the APK workflow no longer patches a WebView plugin.

The native route map covers the app's known service destinations. Unknown routes display a native message and are not redirected to the web app.

## Data and safety constraints

- Do not create fake wallet balances, recharge packages, agencies, staff roles, exchange rates or commission records.
- Do not change Supabase schema, RLS, auth, storage or pricing to make a UI appear complete without explicit approval.
- Do not claim video/audio, gift or moderation actions passed based only on code presence.
- Keep public profile fields private; do not display email, phone or wallet balance.
- Use test accounts and test balances for wallet, gifting and withdrawal checks.

## Completion gate

1. Compare each native page with the original HAMSAT reference, including empty, loading and error states.
2. Verify each backend action and permission boundary.
3. Run Dart formatting, Flutter analyzer and focused tests in CI.
4. Build a signed release APK and verify package ID, Android SDK compatibility and signature.
5. Test on real Android devices, especially two-account LiveKit rooms, messages, gifts, moderation and app resume.
6. Only mark the feature accepted after the above evidence exists.

A successful CI analyzer run or signed APK build does not substitute for real-device acceptance. The two-device voice-room test and manager-account admin tests remain external acceptance checks.


## Phase 3 progress update — 2026-12-31

The following implementation and automated checks are now present on `flutter/rebuild-clean`:

| Area | Verified in source / backend history | Remaining acceptance evidence |
|---|---|---|
| Room capacity | Standard capacity is 20 seats for new rooms; the five existing rooms were migrated to 20. The seat RPC and invitation range support the configured capacity, and the UI renders the configured count up to 30. | Open old and new rooms on Android and confirm all 20 seats are visible, correctly ordered and usable. |
| Room startup | Room entry is no longer held behind optional startup requests. After presence succeeds, the screen leaves its joining state and optional room data loads independently with bounded timeouts. | Confirm on a real device that rooms open reliably on slow/interrupted networks and that LiveKit audio joins independently. |
| Room events | The room-events action opens the event history; games remain a separate action. | Verify both controls from an active room. |
| Room emoji | Listener emoji can fall back to a room-message event when the mic-seat RPC rejects a listener, preserving free emoji behavior. | Verify synchronization and rate/permission behavior with a seated speaker and a listener on separate accounts. |
| Room moderation | The edge function validates participant IDs only for participant-targeted actions; room-level state/lock/list operations no longer require a participant ID. The deployed function also reads the room owner and lock state. | Exercise lock/unlock, seat lock, mute, kick, ban and moderator assignment with an authorized manager account. |
| My / Admin visual palette | Hard-coded blue panels and gift-cannon accents were aligned to the warm brown/bronze/gold palette with restrained teal accents. | Compare screenshots on the target phone against the approved original HAMSAT screens. |
| Automated quality | Flutter format, analyzer and automated tests passed in HAMSAT Flutter Quality Checks run #568 for commit `e279aa9af4591fded37ad4fee5427dc2eeb0e8f1`. | Keep device acceptance separate from CI; CI does not verify audio, backend permissions or visual parity. |

### Phase 3 exit gate — still open

- [ ] Verify home and room cards against the original reference at phone widths.
- [ ] Enter both an existing room and a newly created room; verify all 20 seats and seat invitations.
- [ ] Test room audio, mute, reconnect and minimize/resume with two accounts on two devices.
- [ ] Verify gifts, free emoji, events and games with test accounts; confirm no duplicate charge.
- [ ] Test My page profile editing, wallet display, levels, badges and every service shortcut.
- [ ] Test the admin console with the authorized manager account, including role boundaries and room moderation.
- [ ] Build one APK after the code review is complete, then record the real-device results before closing Phase 3.

Do not mark Phase 3 accepted or begin Phase 4 until the exit gate has evidence. Do not add sample financial, agency, package or staff data to make empty admin sections look populated.
