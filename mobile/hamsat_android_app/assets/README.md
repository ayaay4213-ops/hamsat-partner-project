# HAMSAT native Flutter assets

The canonical runtime asset collection for the Android app is maintained under this directory.

## Current folders

- `auth/`: approved app logo and welcome video.
- `icons/`: shared HAMSAT SVG icon sheet.
- `hamsat_catalog/emojis/`: supplied emoji artwork.
- `hamsat_catalog/gifts/fixed/`: fixed gift artwork.
- `hamsat_catalog/gifts/lucky/`: lucky gift artwork.
- `hamsat_catalog/gifts/luxury/`: luxury gift videos.
- `hamsat_catalog/entrances/`: entrance videos.
- `hamsat_catalog/icons/app/`: bottom navigation artwork.
- `hamsat_catalog/icons/profile/`: pending reference artwork; it is not currently listed in `pubspec.yaml`, and the inspected profile screen uses the shared SVG icon sheet instead of loading these PNG files.

## Asset handling rules

1. Keep the original files and filenames until all Dart references and playback paths have been checked.
2. Register every runtime folder in `pubspec.yaml`; a file being present in Git does not automatically make it a Flutter asset.
3. Keep one canonical copy in the app asset tree after code references are migrated and verified.
4. Root-level `/assets` is currently a legacy/reference collection. Do not copy it wholesale into the app at build time as a substitute for a verified asset manifest.
5. Do not delete duplicates until their blob hashes and all code references have been checked.
6. Keep MP4 files as MP4 where the animation/audio is needed; do not replace them with still previews.
7. Record any intentionally unused or pending asset in the asset inventory.

The app is native Flutter. There is no WebView asset runtime.
