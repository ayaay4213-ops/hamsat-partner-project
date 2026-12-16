# HAMSAT Active Design Work

This is the persistent working pointer for HAMSAT ongoing development.

- Repository: https://github.com/ayaay4213-ops/hamsat-partner-project
- Permanent active development branch: `hamsat-official` (owner-confirmed; use this branch only).
- Branch URL: https://github.com/ayaay4213-ops/hamsat-partner-project/tree/hamsat-official
- Production branch: `main` — do not modify or merge into it without the owner's explicit approval.
- Deployment target: Vercel Preview only until the owner explicitly approves a Production release.
- Rule: all future HAMSAT code/design edits continue on `hamsat-official` only. Fetch the latest branch head and current file SHA before every edit; never overwrite newer work.
- Do not create additional development branches unless the owner explicitly requests them.
- Current latest room changes: room title and seat count now come from room data; a new visual-refresh stylesheet compacts the room header, applies a 3-column mobile / 5-column wider seat grid, tightens the chat/listener sections, and restyles the gift/emoji trays without replacing existing action IDs or changing LiveKit.
- Latest code commit: `51b8f5cc7abd82ad4d21e74c42523b467daa37c7` — Apply HAMSAT room visual refresh and asset-aware styling.
- Latest preview deployment: https://hamsat-preview-ps8dntg67-hamsat.vercel.app (READY; preview only; not yet visually verified on a real Android device).
- PWA foundation exists: manifest, service worker, app icons, and Android install prompt are present. Actual installation and offline behavior still require testing on a real Android phone.
- Existing uploaded media found in Supabase Storage bucket `hamsat-media`: profile-frame artwork and room-background artwork are present and referenced by catalog rows. The current `public.gifts` rows still have null `image_url` and `animation_url`; the current emoji picker still renders Unicode glyphs rather than the 25 approved animated orange-face assets. The owner says the gift and emoji artwork has already been designed/prepared; do not redesign it. Locate the original uploaded assets and connect their existing URLs/manifest before claiming the art is live.
- Do not change economy, prices, commissions, withdrawals, wallet policy, or perform real-money operations without the owner's explicit approval.
- Do not apply Supabase migrations or change database records without the owner's explicit approval.
- Do not change LiveKit/audio configuration; the owner has confirmed the current audio is good.
- Do not expose user email addresses or phone numbers in public UI.
- Do not delete existing features or rebuild the app. Verify preview build and actual UI before claiming completion.
- Treat code presence, static validation, successful deployment, visual browser inspection, and real-device acceptance as separate evidence levels.
