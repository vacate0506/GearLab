# GearLab — AI Agent Governance

This repository is governed using the `ai-long-run-project` workflow. Keep changes lean, token-driven, and strictly verified.

## 1. Working Rules (Six Invariants)

1. **Search before write.** Grep `flutter_app/lib/design/` and `flutter_app/lib/domain/` before creating any widget, color helper, or renderer utility. Do not re-implement existing primitives.
2. **No magic numbers.** Colors, typography, spacing, radii, durations, and responsive breakpoints belong in `flutter_app/lib/design/tokens.dart` (`GlPalette`, `GlType`, `GlSpace`, `GlRadius`, `GlDuration`, `GlSize`, `GlBreakpoint`).
3. **One shape per control.** Keep controls visually and behaviorally consistent across modes (`camera`, `watermark`, `collage`) and platforms (Windows pointer-first, Android touch-first via `GlDensity`).
4. **No speculative fallback.** Never leave unused compatibility branches or feature flags for unreleased features. (Released-state migrations such as `grid9Dark -> grid9` are allowed only when covered by a unit test.)
5. **Proportional testing.** Run targeted tests (`flutter test test/<module>_test.dart`) during local edits; run full `flutter analyze --no-pub` + `flutter test` once at feature close. Never add tautological tests or weaken assertions to force a pass.
6. **Prune every iteration.** End each feature by deleting dead code, obsolete tests, and stale docs. When docs and code disagree, fix the docs in the same change.

### Bug Stop-Loss & Review Roles
- **Two-round cap:** Require a written hypothesis before each fix. If the same bug fails two fix attempts, stop looping and report symptoms, ruled-out hypotheses, and confidence.
- **No same-turn self-approval:** Separate planning, implementation, and review passes (or delegate implementation/review to subagents with concise diffs and clear done-criteria). Use `review.md` before closing any feature.

---

## 2. Reusable Component & Module Index

Check these before adding new code under `flutter_app/lib/`:

- **Design Tokens & Theme (`lib/design/`):**
  - `tokens.dart`: `GlPalette` (light/dark AA-verified), `GlType`, `GlSpace`, `GlRadius`, `GlDuration`, `GlCurve`, `GlSize`, `GlBreakpoint`, `GlBackdrops`.
  - `theme.dart`: `GlDensity` (pointer vs touch sizing), `GlThemeContext` (`context.gl`, `context.density`, `context.glDuration(...)`, `context.isCompactLayout`, `context.isTouchPlatform`).
  - `components.dart`: `GlButton`, `GlIconButton`, `GlPane`, `GlPaneHeader`, `GlSection`, `GlField`, `GlTextField`, `GlSegmentedOption`, `GlSegmentedControl`, `GlSwitchRow`, `GlSliderRow`, `GlColorSwatches`, `GlChoicePill`, `GlCompactPill`, `GlColorHexBadge`, `GlColorFormat`, `GlChoiceTile`, `GlInfoRow`, `GlCameraCard`, `GlCameraFinishBadge`, `GlPhotoRow`, `GlPhotoStripCard`, `GlMotionBadge`, `GlEmptyState`, `GlActionBar`, `GlDialogFrame`, `GlCropMarks`.
- **No private re-implementations:** Extend shared primitives (`GlChoicePill`, `GlColorSwatches`, `GlColorHexBadge`, `GlSwitchRow`, `GlIconButton`) instead of authoring one-off private pills, color dots, or switches.
- **Zero-caller pruning at close:** Before closing any feature, confirm newly refactored helpers, tokens, ARB keys, and test doubles have zero dead leftovers.
- **Domain Renderers (`lib/domain/`):**
  - `canvas_utils.dart`: shared `recordCanvasImage`, `imageToBytes`, `recordCanvasPng`, `layoutSingleLine`.
- **Platform Boundary (`lib/platform/`):**
  - `AppPlatform` base class (`app_platform.dart`, `windows_app_platform.dart`, `android_app_platform.dart`; test double lives in `test/support/fake_app_platform.dart`). Presentation and domain layers must never call `file_picker`, `gal`, `share_plus`, or native channels directly.
- **State & Persistence (`lib/presentation/editor/`):**
  - `GearLabController` (`editor_controller.dart`): workspace state, bounded stage-image LRU cache, undoable photo removal (`removePhotoUndoable` / `restoreRemovedPhoto` / `finalizeRemovedPhoto`), `exportProgress`, `stageRevision`, `_notifyTransient()` (no disk write).
  - `WorkspaceStore` (`workspace_store.dart`): atomic `state.json` persistence and managed `photos/` cleanup.
  - `ExportService` (`export_service.dart`): serial export pipeline, native WIC / libjpeg-turbo encoding, cooperative cancel.
  - `AndroidGalleryPicker` (`android_gallery_picker.dart`) + `AndroidGalleryStore.kt`: direct MediaStore gallery picker (preserves full EXIF, two-mode Browse/Select, drag-select, fullscreen Live preview, Android 14+ limited-access banner).

---

## 3. Project Pitfalls (Do Not Re-Break)

- **L10n parity & zero hardcoded CJK (`test/l10n_test.dart`):** Never write CJK characters in non-comment Dart lines under `lib/`. Keep `lib/l10n/app_zh.arb` and `lib/l10n/app_en.arb` key-identical and run `flutter gen-l10n` after editing ARB files.
- **Locked UX invariants:**
  - Default first-run locale is `'zh'` (`test/preferences_test.dart`).
  - Desktop `GlTextField` at 1.0× text scale stays exactly `32 px` tall with `0 px` vertical jitter (`test/layout_regression_test.dart`).
- **`material_ui` `IconButtonTheme` constraint trap:** Never set `maximumSize: null` when `minimumSize` exceeds `iconSize`; `_IconButtonM3` falls back to `iconSize` and throws non-normalized `BoxConstraints`. Always set `maximumSize: Size(density.tapTarget, density.tapTarget)`.
- **Windows Flutter 3.50 `AccessibilityBridge` crash:** `ExcludeSemantics(excluding: isWindows)` in `gearlab_app.dart` and single-route `ExportDialog(executeInline: true)` prevent a null-parent crash in `flutter_windows.dll`. Do not remove until verified fixed in a newer Flutter engine.
- **Responsive layout & Android platform rules:**
  - Drive structure from `LayoutBuilder` + `GlBreakpoint` (`420` / `520` / `680` / `720` / `960` / `1100` / `1440`), never `isTouchPlatform` (tablets/foldables must unlock wide layouts and support `DisplayFeature` hinges).
  - Wrap inline mobile sheets with `PopScope` so Android Back collapses the sheet before exiting, account for `MediaQuery.viewInsetsOf(context).bottom` when sizing sheets, protect both compact & wide views with horizontal + vertical `SafeArea` insets, keep bottom dock ≤5 items, paint `InkWell` ripples on a `Material` surface (never occluded by opaque child `AnimatedContainer`), enforce `48×48 dp` touch targets on touch density, and honor `context.glDuration(...)` for Reduce Motion.
  - Use Material icons on Android (`Icons.share_outlined`, `Icons.more_vert`, never `Icons.ios_share` or `Icons.more_horiz`).
  - Use `p.onInverseAccent` for action text on inverted `p.ink` surfaces (`SnackBarThemeData`) so light/dark contrast stays ≥4.5:1; never use `p.ink` for shadows or barriers (use `p.shadow` / `p.scrim` so dark mode does not invert into a white halo).
- **Android MediaStore sorting trap:** On Android 11+, `QUERY_ARG_SORT_COLUMNS` only appends `DESC` to the last column; always use `QUERY_ARG_SQL_SORT_ORDER` with explicit `DESC` on every column.
- **Graphics & test traps:**
  - `HSVColor.hue` is in degrees `0..360` (not `0..1`).
  - `CustomPainter.shouldRepaint` must compare every painted property (including `border`).
  - Wrap real disk/image decode calls (`controller.initialize()`, `addPaths()`) in `tester.runAsync(...)` inside `testWidgets`.
- **Camera template assets:** Source strictly from official brand sites first, falling back to `pxlmag.com` (never AI placeholders). Encode as 100% lossless transparent WebP (`-lossless 1`) and verify dark/light backgrounds + `catalog_test.dart` + `camera_search_test.dart`.
- **Android Motion Photo / Media3 `1.5.1` traps:**
  - `DefaultVideoCompositor` draws input sequences in reverse order (`size - 1` down to `0`), so live video cells must precede the static/previous-pass background sequence (last index).
  - `Transformer.cancel()` does not invoke `Listener.onCompleted`/`onError`; release any waiting `CountDownLatch` explicitly in `cancelActive()` and isolate Media3 exports on a dedicated executor (`motionExecutor`).
  - Release Flutter Android `SurfaceTextureEntry` strictly on the main thread, and prime the first video frame (`MEDIA_INFO_VIDEO_RENDERING_START`) before exposing preview textures to avoid black flashes.
  - Keep `flutter_app/android/.kotlin/` ignored in `flutter_app/android/.gitignore` and never commit Gradle/Kotlin compiler session files.

---

## 4. Verification & Release Commands

Run from `flutter_app/`:

```powershell
flutter gen-l10n                                   # after editing lib/l10n/*.arb
flutter test test/<module>_test.dart               # fast targeted check during edits
flutter analyze --no-pub                           # strict-casts / strict-inference / strict-raw-types
flutter test                                       # full regression once at feature close
```

Release packaging from repo root:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\package.ps1 -CheckOnly
powershell -ExecutionPolicy Bypass -File scripts\package.ps1 -RequireReleaseSigning -RequireCleanGit
```
