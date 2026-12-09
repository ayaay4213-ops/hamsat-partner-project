# Premium Animated Gifts | هدايا فخمة متحركة

This folder is the source-asset collection for premium animated gifts in HAMSAT.

## Folder rules
- Keep each supplied original file unchanged under `originals/`.
- Put optimized playback derivatives under `optimized/`; never overwrite the original.
- Keep a matching preview image under `previews/` when available.
- Add each new gift to `catalog.json` only after its media file is present and playback compatibility is verified.
- Do not publish or change production pricing/economy from this asset folder.

## First item — Royal Princess | الأميرة الملكية
- Type: fixed premium animated gift
- Price: 100,000 Coins
- Original source filename: `hanatanyen_pindown.io_1796830205.mp4`
- Source format: MP4 / H.264 video with AAC audio
- Source dimensions: 720 × 1280
- Frame rate: 30 fps
- Duration: approximately 25.04 seconds
- Source file size: 6,062,009 bytes
- Visual direction: preserve the original fantasy garden, flowers and petals; the scene is part of the artwork, not a removable transparent background.
- Status: metadata prepared; original binary still needs to be committed to `originals/` and playback-tested in HAMSAT before the gift is connected to the live catalog.

## Expected layout
```
premium-animated/
  README.md
  catalog.json
  originals/
  optimized/
  previews/
```
