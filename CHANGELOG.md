# Changelog

All notable changes to GearLab are documented in this file.

## [1.1.6] - 2026-12-07

### Added
- **Android Collage Motion Photo (Live Photo) support**: Added native Android Motion Photo parsing, GPU mini-batch compositing via AndroidX Media3 1.5.1, and Google Motion Photo 1.0 (`MVIMG_*.jpg`) muxing for both multi-photo mixed live/static collages and single-photo 3×3 / 1×3 / 2×2 animated social slicing, with synchronized play-once stage preview (first-frame barrier), lazy video extraction on mode switch, and optional first-live-photo audio retention (muted by default).
- **Panasonic Lumix S1H camera template**: Expanded the built-in lossless camera catalog to **66 bodies** (52 digital rear-view + 14 classic film front-view).
- **Redesigned Viewfinder-G app logo**: Unified brand mark across Windows (`app_icon.ico`), Flutter assets (`app_icon.png`), and Android Adaptive Icon (`mipmap-anydpi-v26/ic_launcher.xml` with foreground, background, and Material You monochrome layers).
- **Compact collage defaults & style retention**: Tightened collage defaults (`1%` padding / `0.5%` gap), preserved user-tuned style properties when switching templates, and added a one-tap **Reset Defaults** control.
- **Collage start-from-clicked-photo (Scheme A)**: When the photo library exceeds a fixed-slot collage template's capacity, clicking a library photo starts the collage forward from that photo without wrapping or left-shifting; shows active slot badges, a Start badge, and `used/max` counter on Windows and Android.
- **Safe Mode crash boundary**: Installed global `FlutterError.onError`, `PlatformDispatcher.instance.onError`, and `ErrorWidget.builder` fallback UI in `bootstrap.dart`.
- **CI & release preflight gates**: Added `.github/workflows/ci.yml` and strict `Runner.rc` / `app_update.dart` version alignment enforcement in `scripts/package.ps1`.

### Fixed
- **Windows mouse cursors**: Applied `SystemMouseCursors.click` to buttons/switches/menus/pills, `grab`/`grabbing` to drag handles, and `precise` to the 2D color picker canvas.
- **Accessibility & contrast**: Added `GlPalette.onInverseAccent` so SnackBar Undo actions pass WCAG AA in light & dark themes; raised Android touch targets to 48 dp; localized Color Picker sliders with keyboard & semantics support; fixed TalkBack double announcements.
- **Android conformance & adaptivity**: Fixed occluded Material ripples across shared controls, added horizontal SafeArea cutout insets, kept compact Camera bottom dock within Material 3's 5-item cap, switched overflow glyph to `Icons.more_vert`, hardened compact landscape + IME sheets, re-enabled hardware keyboard shortcuts on Android, and added foldable hinge awareness.
- **Performance & code hygiene**: Removed redundant root rebuilds during batch export progress, made managed-file cleanup and export filename resolution async, coalesced overlapping watermark blur renders, indexed `CameraCatalog.find` to O(1), consolidated duplicated export/color-badge/swatch/pill code, pruned dead code, and reconciled `LICENSES.md` / `AGENTS.md` / `README`.

## [1.1.5] - 2026-12-05

- Expanded camera catalog to 65 bodies (51 digital + 14 film) across 14 brands, added social slicing templates, watermark split-bar & EXIF editing, and full UI audit fixes.
