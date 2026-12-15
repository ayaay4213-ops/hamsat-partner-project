# HAMSAT visual and first-launch requirements

These requirements were explicitly confirmed by the product owner on 2026-12-15. Implement on `flutter/android-migration` only. Do not modify the official web branch.

## First-launch brand sequence
- Show a dedicated full-screen HAMSAT brand screen first.
- Display the HAMSAT / همسات wordmark with subtle, restrained motion.
- Automatically transition from the brand screen to the sign-in / account creation screen.
- Keep this brand intro distinct from the welcome video screen; do not merge or replace one with the other.

## Welcome video
- Keep the approved welcome video and preserve its original audio.
- Render it at a natural, smaller, device-friendly size; avoid oversized zoom, forced crop, or distortion.
- Maintain suitable aspect ratio (prefer contain/fit behavior where appropriate) and ensure the login flow remains usable.

## Android launcher icon
- Integrate the exact original HAMSAT icon approved by the product owner into Android launcher/mipmap assets.
- Verify the installed app icon on a real Android launcher; a placeholder or approximate redraw is not acceptable.

## Account and application iconography
- Refine account/profile icons and general app iconography.
- Use consistent, restrained sizing and alignment; reduce oversized icons and visual weight.
- Keep the dark HAMSAT visual direction, gold/teal accents, and uncluttered phone-first layout.

## Acceptance checks
- Fresh install: animated HAMSAT brand screen appears, then sign-in screen.
- Welcome video appears separately at a natural size and retains audio.
- Installed launcher icon matches the approved original asset.
- Profile/account and navigation icons are consistently sized and visually balanced.
- Do not mark complete until checked in an Android installation.


## Correction — 2026-12-15
- Account/profile icons are to be arranged and aligned consistently, with balanced spacing and visual consistency.
- Do not shrink account icons; retain a clear, appropriately visible size.
