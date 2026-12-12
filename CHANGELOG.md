# Changelog

All notable changes to GearLab are documented in this file.

## [1.1.8] - 2026-12-12

### Added
- **Unified Curated Vintage Fonts & Custom Font Import (Camera / Watermark / Collage)**: Bundled 4 vintage font families (`Courier Prime`, `Playfair Display`, `Caveat`, `Space Mono`) alongside existing sans/serif/mono families, plus local `.ttf` / `.otf` custom font import (with magic-byte validation and orphan cleanup). Desktop uses a zero-scrim anchored live-preview popover; compact & touch devices (including Android tablets `≥720dp`) use a native modal bottom sheet.
- **4 Portrait Camera Layout Presets**: Added `左右对半 (50:50)` (default), `左右紧凑 (62:38)`, `1:1 方图`, and `16:9 宽屏` portrait camera poster splits without photo cropping, with stage footer and inspector parity.
- **Expanded Camera Catalog to 119 Bodies**: Added new transparent camera bodies including `Canon EOS 5D Mark II / III`, `Canon EOS R7`, `Canon EOS R50 V` (black & white), `Fujifilm X-E1`, `Fujifilm X-T4` (black & silver), `Fujifilm X-T6` (black & silver), `Leica CL`, `Leica M (Typ 240)` (silver), `Lumix GM1` (black, silver & orange), `Nikon D610`, `Nikon Z5 / Z50 / Z70`, `Olympus OM-D E-M5 Mark II` (black), `Olympus 35 RC`, `Ricoh GX100`, and `Sony α7 / NEX-7 / ZV-E10 II`, plus refreshed `Nikon D810` / `Fujifilm X-T5` (silver) and screen rect calibrations.
- **Landscape Camera Proportion Presets & Typography Size Controls**: Added 4 uncropped landscape layout presets (`50/50 Split`, `38:62 Compact`, `1:1 Square`, `4:5 Portrait`), defaulted blank camera subtitles to photo EXIF shooting parameters with independent title/subtitle switches and Editorial Balance spacing, enlarged default subtitle legibility, and added independent Title Size (`60%–160%`) and Subtitle Size (`60%–180%`) sliders with live transient preview.
- **Package Size Optimization (~21 MB Saved)**: Standardized camera body WebP assets to `≤960px` long edge and `≤220 KB` with high-quality `WebP q95` + lossless alpha (`29.53 MB` → `11.21 MB`, `-62.0%`, enforced by `catalog_test.dart`) and subsetted all 17 bundled TTF font files (`4.01 MB` → `1.72 MB`, `-57.2%`) while preserving full Latin/Greek/photography glyphs and variable axes.
- **Post-install Release Notes & 24-Hour Update Check**: Added a one-time post-install/upgrade release notes dialog with a GitHub Star link and a throttled 24-hour GitHub Releases update notice (plus manual Check for Updates in Preferences).

### Fixed
- **Windows Native Safety & Crash Hardening**: Moved both `openUrl` and `openFolder` out-of-process via `CreateProcessW` -> `%SystemRoot%\explorer.exe` (eliminating `ShellExecuteW` on Flutter's STA UI thread), moved WIC encode `MethodResult` ownership strictly onto the UI thread, guarded `WM_FONTCHANGE`, replaced the temporary VEH diagnostic hook with a minimal bounds-clamped UEF-only handler, serialized/coalesced `CameraCatalog.loadOne` full-res decodes, and added a double-pop guard in `CameraPanel`.
- **Accessibility, Ripples & Tablet Adaptivity**: Added missing TalkBack `Semantics.onTap` callbacks on `FontPickerField`, unified touch modal sheet routing via `context.useTouchSheet` across Camera / Font / Film pickers, fixed occluded `GlCompactPill` / `_TopBar` / `_PhotoStripHeader` touch ripples, enforced `48×48 dp` minimum touch targets on short pills and collage rows, made `PreferencesDialog` wrap cleanly at `>=1.5×` font scale, and extracted shared `GlSheetHandle` / `GlInlineSwitch` primitives.
- **GPU Texture & Preview Hygiene**: Deferred `ui.Image.dispose()` to post-frame callbacks via shared `deferDisposeImage` across camera bodies, `PhotoItem` stage textures, blur backdrops, and custom background images; isolated desktop font hover & continuous slider previews to `stageRevision`; fixed eyedropper cancellation color restoration and `_pinAndLoadCamera` on `resetStyle()` / `restoreRemovedPhoto()`.
- **Android Release ABI Isolation, Predictive Back & UX Polish**: Added AGP `packaging.jniLibs.excludes` aligned with `-Ptarget-platform` plus a post-build APK ABI integrity gate in `scripts/package.ps1` (eliminating multi-ABI `libdartjni.so` bleed), enabled `PredictiveBackPageTransitionsBuilder` on Android 14+, added light system-bar icon contrast on dark fullscreen gallery preview, removed orphan mobile `GlSection.trailing` rows across Android bottom sheets, fixed foldable hinge coordinate mapping, unified `FilmStockPicker` TalkBack semantics & split-screen height safety, fixed Film Edge export font fallback parity, eliminated `CollageMotionComposer` cancellation race via UI-thread job generations, and hardened `_AndroidTopBar` / Film Edge rows at `≥1.5×` font scale.

### Known Issues / Maintenance Note
- **Windows rapid camera switching (`BEX64 / StackHash_0151`)**: Mitigated in Round 2 via modal double-pop guarding, serialized/coalesced camera WebP decoding, and out-of-process shell launches, after which the crash no longer reproduced locally or on verification. Because the original background-thread native stack trace was never captured (`flutter_windows.dll` overwrote `SetUnhandledExceptionFilter`), this remains tracked as a low-probability Flutter Windows 3.50 / GPU driver maintenance risk.

## [1.1.7] - 2026-12-11

### Added
- **Film Edge (135 / Half-Frame / XPan / 120) & Quartz Date Back**: Added 25 classic film stocks (color negative, slide, B&W, cinema) with realistic edge markings, in-frame crop panning, and an independent LCD / LED dot-matrix Date Back + inter-frame shooting data imprint.
- **Camera Mode Backdrops & Portrait Controls**: Added live photo eyedropper color sampling, adjustable frosted-glass photo blur backdrop, custom image backdrop, CW/CCW 90° vertical camera rotation, and photo/camera left-right order swap.
- **Camera Catalog Refresh & Calibrations**: Added `Nikon D7200`, renamed `Lumix S5II` -> `S5M2`, and calibrated LCD screen rects across Nikon, Sony, Canon, Lumix, Leica, Ricoh, and OM System bodies.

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
