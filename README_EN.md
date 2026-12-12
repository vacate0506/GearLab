# GearLab

[中文](README.md) | **English**

> Frame your photo inside the camera, print EXIF beneath the light, and bind your stories into a gallery.

GearLab is a local-first photography framing and layout studio for **Windows** and **Android**. Every photo read, layout render, and export runs 100% offline on your device — no uploads, no accounts (network access is only used for manual update checks and a throttled 24-hour GitHub Releases version check).

If you enjoy GearLab, consider giving it a ⭐ **Star** on GitHub: https://github.com/vacate0506/GearLab

---

## Three Creation Modes at a Glance

- **Camera Framing (Digital + Film)**: Built-in **119 high-resolution transparent camera body templates** (104 digital rear-view bodies + 15 classic film front-view bodies) with **4 uncropped landscape layout presets** (50:50 Balanced / 38:62 Compact / 1:1 Square / 4:5 Portrait) and automatic side-by-side portrait splits offering **4 uncropped layout presets** (50:50 Balanced / 62:38 Compact / 1:1 Square / 16:9 Widescreen), automatic EXIF shooting-parameter subtitles with independent title & subtitle toggles and font size controls, CW/CCW 90° vertical body rotation & order swap, live photo eyedropper, frosted-glass blur, and custom image backdrops.
- **Photo Watermark (Gallery Frame / Film Edge / Date Back)**: Automatically extracts EXIF metadata with **inline per-photo editing and one-tap restore**, offering **Centered / Split Bar / Film Edge** layouts — Film Edge includes **25 classic slide/negative/B&W film stocks**, 4 formats (135 / Half-frame / XPan / 120) with in-frame crop panning, plus a **Quartz Date Back** (7-segment LCD / LED dot-matrix + independent inter-frame shooting data).
- **Collage & Social Slicing**: Includes **9 multi-photo collage templates** (3×3 Grid, Numbered 9, 2×2 Grid, 2×3 Grid, Triptych, Vertical/Horizontal non-cropping strips, Side-by-side & Top/Bottom Before/After comparisons with customizable labels) plus **3 single-photo social slicing templates** (3×3 Slice, 1×3 Strip, 2×2 Slice exporting seamless individual JPG tiles), with **in-canvas drag-to-pan crop focus adjustment**, smart style retention across template switches with one-tap Reset Defaults, and **native Android Motion Photo (Live Photo) collage & animated social slicing**.

---

## Interface Preview

### Windows Desktop (Three-Pane Studio)

<table>
  <tr>
    <td width="33%" align="center"><img src="docs/examples/ui-windows-camera.jpg" alt="Windows Camera Mode UI" /><br /><sub><b>Camera Mode</b> (Landscape + Nikon Z5II)</sub></td>
    <td width="33%" align="center"><img src="docs/examples/ui-windows-watermark.jpg" alt="Windows Watermark Mode UI" /><br /><sub><b>Watermark Mode</b> (Blur Backdrop + EXIF Ordering)</sub></td>
    <td width="33%" align="center"><img src="docs/examples/ui-windows-collage.jpg" alt="Windows Collage Mode UI" /><br /><sub><b>Collage Mode</b> (3×3 Grid + Drag Reorder)</sub></td>
  </tr>
</table>

### Android Mobile (Full-Bleed Stage + Bottom Sheet)

<table>
  <tr>
    <td width="33%" align="center"><img src="docs/examples/ui-android-camera.jpg" alt="Android Camera Mode UI" /><br /><sub><b>Camera Mode</b> (Landscape + Leica M6 Film)</sub></td>
    <td width="33%" align="center"><img src="docs/examples/ui-android-watermark.jpg" alt="Android Watermark Mode UI" /><br /><sub><b>Watermark Mode</b> (Portrait Blur + Backdrop Sheet)</sub></td>
    <td width="33%" align="center"><img src="docs/examples/ui-android-collage.jpg" alt="Android Collage Mode UI" /><br /><sub><b>Collage Mode</b> (3×3 Grid + Contact Sheet Grid)</sub></td>
  </tr>
</table>

---

## Sample Outputs

### 1. Camera Framing (Digital Rear-View + Portrait Split + Film Front-View)

<table>
  <tr>
    <td width="25%" align="center"><img src="docs/examples/camera-digital-GRIV.jpg" alt="Ricoh GR IV frosted blur digital camera sample" /><br /><sub><b>RICOH GR IV</b> (Blur + EXIF)</sub></td>
    <td width="25%" align="center"><img src="docs/examples/camera-digital-nikon-z5ii.jpg" alt="Nikon Z5II digital camera sample" /><br /><sub><b>Nikon Z5II</b> (Clean + EXIF)</sub></td>
    <td width="25%" align="center"><img src="docs/examples/camera-digital-portrait.jpg" alt="Lumix GM1 Orange portrait side-by-side split sample" /><br /><sub><b>LUMIX GM1 Orange</b> (Portrait Split)</sub></td>
    <td width="25%" align="center"><img src="docs/examples/camera-film-nikon-fm2.jpg" alt="Nikon FM2 film camera sample" /><br /><sub><b>Nikon FM2</b> (Film + Editorial)</sub></td>
  </tr>
</table>

### 2. Photo Watermark (Frosted Blur / Gallery Frame / Film Edge + Date Back)

<table>
  <tr>
    <td width="28%" align="center"><img src="docs/examples/watermark-landscape-blur.jpg" alt="Landscape frosted blur watermark sample" /><br /><sub><b>Landscape · Frosted Blur + EXIF</b></sub></td>
    <td width="22%" align="center"><img src="docs/examples/watermark-portrait-blur.jpg" alt="Portrait frosted blur watermark sample" /><br /><sub><b>Portrait · Frosted Blur</b></sub></td>
    <td width="22%" align="center"><img src="docs/examples/watermark-portrait-solid.jpg" alt="Portrait solid border watermark sample" /><br /><sub><b>Portrait · Warm Gallery Frame</b></sub></td>
    <td width="28%" align="center"><img src="docs/examples/watermark-film-edge.jpg" alt="CineStill 800T film edge and quartz date back sample" /><br /><sub><b>Film Edge · CineStill 800T + Date Back</b></sub></td>
  </tr>
</table>

### 3. Multi-Photo Collage (Mixed Aspect · Grid / Triptych / Horizontal Strip)

<table>
  <tr>
    <td width="33%" align="center"><img src="docs/examples/collage-grid9.jpg" alt="3x3 grid collage sample" /><br /><sub><b>3×3 Grid (White Default)</b></sub></td>
    <td width="33%" align="center"><img src="docs/examples/collage-grid9-numbered.jpg" alt="Numbered 3x3 grid sample" /><br /><sub><b>Numbered 9 (01–09 + Header)</b></sub></td>
    <td width="33%" align="center"><img src="docs/examples/collage-triptych.jpg" alt="Cinematic triptych sample" /><br /><sub><b>Triptych</b></sub></td>
  </tr>
  <tr>
    <td colspan="3" align="center"><img src="docs/examples/collage-long-horizontal.jpg" alt="Horizontal long strip sample" /><br /><sub><b>Horizontal Strip (Mixed Orientations, Zero Cropping)</b></sub></td>
  </tr>
</table>

### 4. Built-In Camera Lineup

![Built-In Camera Lineup](docs/examples/camera-lineup.jpg)

---

## Download & Install

Grab the latest release from [GitHub Releases](https://github.com/vacate0506/GearLab/releases), or check directly inside the app via **Preferences → Check updates**:

- **Windows**: `GearLab-Windows-<version>.zip` — Portable build; extract and run `gearlab.exe` (no installer required).
- **Android**: `GearLab-Android-<version>.apk` — Requires Android 7.0 (API 24)+ (64-bit `arm64-v8a` default build).

---

## Feature Details

### Camera Framing Mode (119 Templates)
- **104 Digital Rear-View Bodies**: Ricoh (GR IV / GR IIIx / GX100), Fujifilm (X100VI / X-M5 / X-T4 Black/Silver / X-T5 Black/Silver / X-T6 Black/Silver / X-T50 / X-E1 / X-E5 / X-H2 / X-H2S / X-S10 / X-S20 / X-T30 III / GFX100 II / GFX100RF), Nikon (Z5 / Z5II / Z5IIC / Z6II / Z6III / Z7II / Z8 / Z9 / ZR / Z30 / Z50 / Z50II / Z70 / Zf / Zfc / D610 / D7000 / D7200 / D750 / D810), Sony (α7 / α7C / α7C II Black/Silver / ZV-E10 / ZV-E10 II / α7 IV / α7 V / α7R / α7R II / α7R V / α6700 / NEX-7 / FX30 / DSC-RX100M7), Lumix (S9 Black/Silver/Green / S5 / S5M2 / S5M2X / S1RM2 / S1M2 / S1H / GM1 Black/Silver/Orange), Canon (EOS-1D X Mark III / 5D Mark II / 5D Mark III / 5D Mark IV / 6D / 7D / 60D / R5 / R5 Mark II / R5 C / R6 / R6 Mark II / R6 Mark III / R6 V / R7 / R8 / R8 Mark II / R10 / R50 V Black/White / R100 / PowerShot V1 / PowerShot SX220 HS), Leica (CL / M Typ 240 Black/Silver / M11 / Q3), Hasselblad (907X / X1D II 50C / X2D 100C / X2D II 100C), Olympus (OM-D E-M5 Mark II Silver/Black), and OM System (OM-3 / OM-5).
- **15 Classic Film Front-View Bodies**: Canon AE-1, Contax G1, Contax T2, Nikon F3 HP, Leica M6, Nikon FM2, Olympus OM-1, Olympus 35 RC, Olympus μ[mju:]-II, Nikon FE, Nikon F80, Pentax 17, Rollei 35AF, Hasselblad 500C/M, and Minolta X-700.
- **Landscape & Portrait Layout Presets + Versatile Backdrops**: Landscape photos offer 4 uncropped top/bottom presets — **50/50 Split (default), Compact Split (38:62), 1:1 Square, and 4:5 Portrait**; portrait photos offer 4 uncropped side-by-side presets — **50/50 Split (default), Compact Split (62:38), 1:1 Square, and 16:9 Wide** — with swappable left/right order, CW 90° / CCW 90° / flat body rotation, and upright LCD rendering; blank subtitles automatically display photo EXIF shooting parameters with independent title/subtitle toggles and size sliders; backdrops support solid colors with a **live stage photo eyedropper**, adjustable **frosted-glass blur**, and **custom background images**.
- **Fast Camera Discovery**: Digital / Film category tabs, brand grouping, bilingual & alias-aware fuzzy search (e.g. `a6700` / `s5ii` / `rx100vii`), multi-finish badges (Black/Silver/White/Green/Orange), favorites, and recently exported bodies.

### Photo Watermark Mode (Gallery Frame / Film Edge / Date Back)
- **Auto EXIF Extraction & Inline Editing**: Automatically parses camera model, exposure parameters, lens, and shooting date from JPG / TIFF files; supports per-photo inline editing, one-click restore, field toggles & reordering, and custom signature text.
- **Centered / Split Bar / Film Edge Layouts & Curated Fonts**: Ships with 8 built-in fonts (System, Montserrat, Lora, JetBrains Mono, plus 4 vintage faces: Courier Prime, Playfair Display, Caveat, and Space Mono) and **local TTF/OTF custom font import** shared across Camera, Watermark, and Collage modes (desktop anchored hover/keyboard live-preview popover; mobile native bottom sheet); **Film Edge** models ISO 1007/732 film rebates and dual-track DX barcodes across **25 classic slide/negative/B&W film stocks**, 4 formats (135 / Half-frame / XPan / 120), light/dark sprocket backdrops, in-frame drag-to-pan cropping, and darkroom edge fog & light leak.
- **Quartz Date Back**: Supports 7-segment LCD and LED dot-matrix typography, in-frame corner or inter-frame placement, plus an independent inter-frame EXIF shooting-data imprint toggle.

### Collage & Social Slicing Mode
- **9 Multi-Photo Collage Templates**: 3×3 Grid (default white 1:1 with compact `1%` padding / `0.5%` gap), Numbered 9 (01–09), 2×2 Grid, 2×3 Grid, Triptych, Vertical Strip, Horizontal Strip, Side-by-Side, and Top/Bottom comparison (with toggleable and customizable Before / After badges); switching templates preserves customized backdrop, corner radius, and spacing, with a one-tap **Reset Defaults** action.
- **3 Single-Photo Social Slicing Templates**: 3×3 Slice (9 tiles), 1×3 Strip (3 tiles), and 2×2 Slice (4 tiles) with high-contrast optical guide lines & `01–09` tile badges on preview, exporting seamless individual JPG files in one click.
- **Android Motion Photo (Live Photo) Collage & Animated Slicing**: Import Android Motion Photos for mixed live/static multi-photo collages and animated 3×3 / 1×3 / 2×2 social slices; preview synchronized play-once motion right on the stage (with first-frame readiness barrier), export muted by default or optionally keep the first live photo's audio, powered by AndroidX Media3 hardware GPU mini-batch compositing and Google Motion Photo 1.0 (`MVIMG_*.jpg`) muxing.
- **In-Canvas Crop Focus Panning & Reordering**: Drag directly inside any grid cell or slice preview to fine-tune framing, double-tap to reset a cell, or reset all with one click; when the photo library exceeds a template's slots, clicking any photo starts the collage forward from that photo; long-strip templates support pinch/wheel zoom & pan; both Windows and Android support drag-and-drop photo reordering.
- **Keyboard Shortcuts**: `Ctrl+O` import photos, `Ctrl+E` export, `Ctrl+S` save workspace, `←` / `→` navigate photos or shift collage start, `Delete` / `Backspace` remove selected photo (with Undo).

### Fast Native Export & Low-Memory Stability
- **Streaming Native JPG Encoding**: Supports `1440` (2K), `2160` (HD, default), and `4096` (4K) output widths with configurable JPG quality (default 90) and remembered export preferences.
  - Windows uses native WIC 64-row streaming encoding; Android loads raw RGBA in 64-row strips and encodes natively via `Bitmap.compress` (libjpeg-turbo) for fast local output.
- **On-Demand Decoding & Bounded LRU Texture Cache**: Both camera templates and high-res stage photos use lightweight thumbnails + bounded LRU full-resolution GPU decoding for instant cold start and low memory footprint; all 119 camera assets are packaged as high-quality transparent WebP (`q95` with lossless alpha, `≤960px`) alongside subsetted built-in fonts for crisp rendering and compact downloads.
- **Serial Queue + Cooperative Cancel**: Batch exports and multi-tile slices process strictly one file at a time with immediate GPU texture disposal, and can be cancelled cleanly mid-run while keeping completed outputs.
- **In-App Update Check**: Preferences displays the running version, links directly to GitHub, and checks for new releases on demand.

---

## Building from Source & Packaging

The Flutter project lives in [`flutter_app/`](flutter_app/).

Prerequisites:

- Flutter 3.50+ / Dart 3.14+
- Windows: Visual Studio 2022 (Desktop development with C++)
- Android: Android SDK 36, JDK 17+

### One-Command Packaging (Recommended)

Run [`scripts/package.ps1`](scripts/package.ps1) from the repository root to execute `flutter pub get`, `flutter analyze`, `flutter test`, Windows + Android Release builds, stage clean packages in `dist/`, and generate `SHA256SUMS.txt`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\package.ps1
```

Common options:

- `-Only windows` / `-Only android`: Build a single target platform while keeping the other platform's artifact and refreshing `SHA256SUMS.txt`
- `-AndroidAbi arm64|universal|split`: Android ABI packaging mode (defaults to compact `arm64`; optionally `universal` or per-ABI `split`)
- `-NoAnalyze` / `-NoTest`: Skip static analysis or unit tests
- `-Clean`: Run `flutter clean` before building
- `-RequireReleaseSigning`: Enforce Android release keystore signing (blocks debug signing fallback)
- `-RequireCleanGit`: Require a clean Git working tree before packaging
- `-CheckOnly`: Run pre-flight environment, version, and signing checks without building
- `-Out <dir>`: Custom output directory (defaults to `<repo>/dist`)

### Manual Build

```powershell
cd flutter_app
flutter pub get
flutter build windows --release
flutter build apk --release
```

## Project Structure

```text
GearLab/
  flutter_app/          Flutter source, 119 transparent WebP camera templates (104 digital + 15 film), watermark/film/collage & tests
  scripts/              Release packaging script (package.ps1)
  docs/examples/        Desktop & Android UI screenshots, sample outputs, and camera lineup preview
  dist/                 Packaged artifacts (Windows ZIP, Android APK, SHA256SUMS.txt)
  README.md             Chinese documentation
  README_EN.md          English documentation
  LICENSES.md
```

## Open Source & Licenses

- Repository: https://github.com/vacate0506/GearLab
- If GearLab helps your photography workflow, feel free to ⭐ **Star** the repo or open an Issue / PR!
- Camera silhouettes are sourced from public/user-contributed imagery; all camera brand trademarks belong to their respective owners. See [`LICENSES.md`](LICENSES.md) for code, font, and icon license details.
