# HAMSAT Asset & Interactive Gifts Specification

Status: approved design input; implementation must remain gated from financial activation.
Target branch: `hamsat-official`.

## Visual reference
- User-supplied profile / Me screen reference: dark chocolate-black panels, warm bronze/gold borders, glossy 3D gold icons, ruby red and emerald VIP panels.
- Use the supplied image as a visual reference, not as a sprite sheet. Individual icon files are still required for production use.
- Keep the existing HAMSAT brand. Do not introduce purple into the new primary UI direction.
- Preserve LiveKit/audio behavior.

## 1. Animated room emojis
Format: SVGA 2.0 or Lottie JSON; static preview WebP 128x128.
Display: centered above the correct microphone/user avatar, 85–95 dp (about 110–120% of mic diameter).
Playback: 1.8–2.5 seconds, one play only, then auto-hide.
Style: round glossy 3D orange/gold characters.
All are free and must not debit Coins.

| emoji_id | Arabic name | Animation |
|---|---|---|
| emoji_01_laugh | ضحك هستيري | Shake; joy tears fly sideways |
| emoji_02_love | عيون قلوب | Red hearts pulse; small hearts float upward |
| emoji_03_kiss | قبلة طائرة | Large pink heart grows toward screen |
| emoji_04_cry | بكاء شديد | Blue tears stream; face trembles |
| emoji_05_angry | غضب شديد | Face reddens; white smoke from ears |
| emoji_06_cool | نظارة شمسية | Glossy black sunglasses descend with white glint |
| emoji_07_clap | تصفيق حار | Hands clap quickly with golden sparks |
| emoji_08_shock | صدمة | Eyes and mouth widen; face recoils slightly |
| emoji_09_sleep | نعاس ونوم | Eyes close; sleep bubble and Zzz appear |
| emoji_10_wink | غمزة | One eye winks; golden star appears |
| emoji_11_party | احتفال | Party hat appears; colorful confetti bursts |
| emoji_12_devil | شيطان لطيف | Small purple horns appear; mischievous smile |
| emoji_13_angel | ملاك | Golden halo and small flapping wings |
| emoji_14_sick | مريض | Slight green tint; thermometer and cold compress |
| emoji_15_money | ثراء | Eyes become dollar signs; gold coins fall |
| emoji_16_think | تفكير | Hand to chin; question marks circle head |
| emoji_17_shhh | صمت | Finger to lips with soft glint |
| emoji_18_pray | شكر ورجاء | Hands clasp; warm light radiates |
| emoji_19_fire | حماس واشتعال | Gold/orange flames surround emoji |
| emoji_20_heart_break | قلب مكسور | Red heart splits; halves fall |
| emoji_21_music | طرب وموسيقى | Headphones appear; character sways with notes |
| emoji_22_sweat | توتر وإحراج | Large sweat drop; nervous smile |
| emoji_23_crown | ملك الغرفة | Jeweled gold crown descends and settles; glint |
| emoji_24_rose | وردة | Red rose appears in mouth; petals drift |
| emoji_25_bye | وداع | Hand waves left/right with gentle smile |

## 2. Core 3D UI icon set
Format: SVG or PNG 3x, target 144x144 px per icon, transparent background preferred.
Style: glossy 3D gold/amber with warm highlights; no random system emoji.

### Bottom navigation
- home: golden amber house, rounded edges, warm inner glow
- rooms: golden microphone with surrounding sound-wave ring
- games: golden/orange game controller and glowing buttons
- messages: golden chat bubble with three glowing white dots
- me: golden user bust with subtle VIP crown accent

### Me / store / wallet
- store: golden shopping bag with diamond emblem
- wallet: leather-and-gold wallet with glowing gold coins
- vip_badges: royal golden shield with ruby and V
- bag: golden backpack with glowing zipper

## 3. Gift catalog proposal
Prices are supplied by the user and are catalog design inputs only. Do not enable real balance changes, cash conversion, host share, or payout rules from this document.

| Gift | Price (Coins) | Display | Animation |
|---|---:|---|---|
| إعجاب (Like) | 1,000 | 1:1 | Pulse/scale; small gold stars over recipient |
| مرحبا (Welcome) | 1,500 | 1:1 | Character waves; warm gold halo |
| ليلة سعيدة | 5,000 | 1:1 | Crescent sways; stars twinkle |
| بحبك (Love You) | 10,000 | Medium 1:1 | Red hearts launch from bouquet toward recipient |
| ورد (Roses) | 20,000 | Medium 1:1 | Red/pink petals spread across half screen |
| حجاب ملكي | 45,000 | Medium 1:1 | Gold threads and pearls shimmer; luxury pink flash |
| تمر ناضج | 100,000 | Mega 9:16 | Palm shakes; golden dates fall; full-screen light |
| درع HAMSAT | 250,000 | Mega 9:16 | Gold shield descends full-screen; wings open; fireworks |
| قصر HAMSAT | 500,000 | Mega 9:16 | Golden palace appears among clouds with celebratory music |

## 4. Full-screen mega gifts
Additional proposed assets:
- Luxury Yacht: white/gold superyacht on sparkling gold waves, glowing deck, stars/fireworks.
- Golden Palace: majestic Arabian golden palace, domes, glowing windows, clouds and sparkles.
- VIP Private Jet: white/gold private jet rising through a trail of golden stars.
- Golden Dragon: majestic golden dragon, glowing eyes, swirling golden fire.
- VIP Shield: royal gold shield with ruby gems, side wings and embossed HAMSAT lettering.
- Champion Trophy: diamond-studded gold trophy with HAMSAT plaque and confetti.

Mega gifts must play through a FIFO presentation queue. Keep microphone and chat controls interactive while the overlay is visible. Audio should not be interrupted.

## 5. Gift bottom sheet layout
1. Recipient strip: dark translucent #1E1E24; gold active All control #F5B82E; small seated-user avatars with mic numbers; gold ring for selected recipient.
2. Categories: رائج، الحظ، خاص، ثنائي، المميزة، الأعلام، حقيبتي. Active label white with gold underline.
3. Gift grid: four columns; two rows visible initially. Selected tile uses 1.5px #F5B82E border and subtle translucent gold background. Inventory quantity badge in upper-left.
4. Footer: current balance and quick recharge affordance on right; quantity selector options 1, 10, 66, 99, 520, 1314 and adjacent gold-gradient Send button on left.
5. Show inventory quantities only when verified from the user's actual inventory.

## 6. Security and implementation boundaries
- Never trust a client-supplied sender UUID or client-calculated price/balance.
- Server-side transaction must authenticate sender, validate active gift and recipient/room membership, lock balance rows, prevent negative balances, and use an idempotency key.
- Validate bulk-recipient sends and calculate the total on the server.
- Do not assume 1 Coin becomes 1 Diamond. Conversion and recipient earnings remain pending financial approval.
- Existing HAMSAT gift catalog and schema must be inspected before any migration; do not create duplicate tables.
- No Supabase schema/data changes or wallet changes without explicit user approval.
- No changes to LiveKit/audio.
- Verify two-account realtime animation, correct seat targeting, FIFO mega gift playback, and no blocking of chat/mic interactions before calling the feature complete.
