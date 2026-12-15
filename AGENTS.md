# GearLab — AI Agent Governance

This repository is governed using the `ai-long-run-project` workflow. Keep changes lean, token-driven, and strictly verified.

## 1. Working Rules (Six Invariants)

1. **Search before write.** Grep `flutter_app/lib/design/` and `flutter_app/lib/domain/` before creating any widget, color helper, or renderer utility. Do not re-implement existing primitives.
2. **No magic numbers.** Colors, typography, spacing, radii, durations, and responsive breakpoints belong in `flutter_app/lib/design/tokens.dart` (`GlPalette`, `GlType`, `GlSpace`, `GlRadius`, `GlDuration`, `GlSize`, `GlIconSize`, `GlBreakpoint`).
3. **One shape per control.** Keep controls visually and behaviorally consistent across modes (`camera`, `watermark`, `film`, `collage`) and platforms (Windows/macOS pointer-first, Android touch-first via `GlDensity`).
4. **No speculative fallback.** Never leave unused compatibility branches or feature flags for unreleased features. (Released-state migrations such as `grid9Dark -> grid9` or `watermark.layout == 'film' -> ComposeMode.film` are allowed only when covered by a unit test. *Explicit user-approved exemption:* `CameraCategory.drone` / `CameraCatalog.hasDrones` is intentionally pre-wired and auto-hidden until upcoming built-in drone templates land.)
5. **Proportional testing.** Run targeted tests (`flutter test test/<module>_test.dart`) during local edits; run full `flutter analyze --no-pub` + `flutter test` once at feature close. Never add tautological tests or weaken assertions to force a pass.
6. **Prune every iteration.** End each feature by deleting dead code, obsolete tests, and stale docs. When docs and code disagree, fix the docs in the same change.

### Bug Stop-Loss & Review Roles
- **Two-round cap:** Require a written hypothesis before each fix. If the same bug fails two fix attempts, stop looping and report symptoms, ruled-out hypotheses, and confidence.
- **No same-turn self-approval:** Separate planning, implementation, and review passes (or delegate implementation/review to subagents with concise diffs and clear done-criteria). Use `review.md` before closing any feature.

---

## 2. Reusable Component & Module Index

Check these before adding new code under `flutter_app/lib/`:

- **Design Tokens & Theme (`lib/design/`):**
  - `tokens.dart`: `GlPalette` (light/dark AA-verified, including `cameraStage` plinth), `GlType` (including shared desktop CJK `platformFontFamily` / `platformFontFallback`), `GlSpace`, `GlRadius`, `GlDuration`, `GlCurve`, `GlSize`, `GlIconSize`, `GlBreakpoint`, `GlBackdrops`.
  - `theme.dart`: `GlDensity` (pointer vs touch sizing), `GlThemeContext` (`context.gl`, `context.density`, `context.glDuration(...)`, `context.isCompactLayout`, `context.useTouchSheet`, `context.isLargeTextScale`).
  - `components.dart`: `GlButton`, `GlIconButton`, `GlPane`, `GlPaneHeader`, `GlSection`, `GlField`, `GlTextField` (supports `clearable`), `GlSegmentedOption`, `GlSegmentedControl`, `GlSwitchRow`, `GlInlineSwitch`, `GlSliderRow`, `GlColorSwatches`, `GlChoicePill`, `GlChoicePillStrip`, `GlCompactPill` (supports `tooltip`), `GlColorHexBadge`, `GlColorFormat`, `GlChoiceTile`, `GlCameraCard` (pure `ui.Image?` renderer — never decode assets directly inside it), `GlCameraFinishBadge`, `GlCardOverlayButton`, `GlPhotoRow`, `GlPhotoStripCard`, `GlMotionBadge`, `GlEmptyState`, `GlActionBar`, `GlDialogFrame`, `GlSheetHandle`, `GlSheetHeader`, `GlCropMarks`, `GlGroupedCard`, `GlIconToggle`, `GlQuickEditRow`.
- **No private re-implementations:** Extend shared primitives (`GlChoicePill`, `GlColorSwatches`, `GlColorHexBadge`, `GlSwitchRow`, `GlIconButton`, `GlSheetHeader`) instead of authoring one-off private pills, color dots, switches, or sheet headers.
- **Zero-caller pruning at close:** Before closing any feature, confirm newly refactored helpers, tokens, ARB keys, and test doubles have zero dead leftovers.
- **Domain Renderers (`lib/domain/`):**
  - `catalog.dart`: built-in & custom camera registry, EXIF auto-match, pinned full-res LRU (`CameraCatalog.loadOne`), and single-channel ref-counted serialized thumbnail cache (`CameraCatalog.loadThumb` / `retainThumb` / `releaseThumb` / `thumbs`).
  - `canvas_utils.dart`: shared `deferDisposeImage` (always post-frame when a `SchedulerBinding` is active), `recordCanvasImage`, `imageToBytes`, `recordCanvasPng`, `layoutSingleLine`.
  - `app_update.dart`: `kAppVersion`, `sanitizeExternalHttpUrl`, `compareAppVersions`, once-per-calendar-day first-open GitHub Releases check, and post-install/upgrade prompt rules.
- **Platform Boundary (`lib/platform/`):**
  - `AppPlatform` base class (`app_platform.dart`, `windows_app_platform.dart`, `android_app_platform.dart`, `macos_app_platform.dart`; test double lives in `test/support/fake_app_platform.dart`). Presentation and domain layers must never call `file_picker`, `gal`, `share_plus`, or native channels directly.
- **State & Persistence (`lib/presentation/editor/`):**
  - `GearLabController` (`editor_controller.dart`): workspace state, bounded stage-image LRU cache, undoable photo removal (`removePhotoUndoable` / `restoreRemovedPhoto` / `finalizeRemovedPhoto`), scoped mode reset & reversible Sync All (`StyleUndoSnapshot` / `restoreStyleSnapshot`), `exportProgress`, `stageRevision`, `_notifyTransient()` (no disk write).
  - `WorkspaceStore` (`workspace_store.dart`): atomic `state.json` persistence, TTF/OTF magic-byte validated custom font import, custom camera template import/white-bg cutout (`custom_cameras/`), and managed `photos/` / `motion/` / `fonts/` / `backgrounds/` / `custom_cameras/` orphan cleanup.
  - `SerializedCameraCard` & `showCameraPanel` (`camera_panel.dart`): single-channel serialized 180px thumbnail camera card (`ui.Image.clone()` + `deferDisposeImage`, loading plinth + fade-in) and re-entrancy-guarded (`_cameraPanelOpenByNav`) two-column camera catalog picker (desktop dialog + mobile/tablet touch sheet).
  - `showCustomCameraDialog` (`custom_camera_dialog.dart`): custom camera/drone template creator & editor (spec hints, optional white-bg cutout, interactive drag-to-frame LCD preview, desktop dialog + touch bottom sheet).
  - `ExportService` (`export_service.dart`): serial export pipeline, native WIC / ImageIO / libjpeg-turbo encoding, cooperative cancel.
  - `FontPickerField` (`font_picker_field.dart`): shared curated + custom font picker across Camera / Watermark / Collage (desktop anchored zero-scrim live-preview popover; compact/touch native modal bottom sheet).
  - `ReorderableFieldList` / `ReorderableFieldRow` / `FieldMiniIconButton` / `FieldQuickEditSheet` (`reorderable_field_list.dart`) & `showGlQuickTextEditSheet` (`quick_text_edit_sheet.dart`): shared zero-conflict drag-reorder + inline/sheet field editor cards across Camera (`标题/拍摄参数/镜头/拍摄时间/地点`), Watermark (`机型/拍摄参数/镜头/拍摄时间/自定义文字`), Film, and Collage on Windows, macOS, and Android.
  - `ReleaseNotesDialog` & `UpdateAvailableDialog` (`release_notes_dialog.dart`): serialized post-upgrade notes (suppressed on fresh installs so users see the darkroom craft first; post-export Star invite lives in `ExportResultDialog`) and daily first-open update notice.
  - `AndroidGalleryPicker` (`android_gallery_picker.dart`) + `AndroidGalleryStore.kt`: direct MediaStore gallery picker (preserves full EXIF, two-mode Browse/Select, drag-select, fullscreen Live preview, retryable load error state, Android 14+ limited-access banner).

---

## 3. Project Pitfalls (Do Not Re-Break)

- **L10n parity & zero hardcoded CJK (`test/l10n_test.dart`):** Never write CJK characters in non-comment Dart lines under `lib/`. Keep `lib/l10n/app_zh.arb` and `lib/l10n/app_en.arb` key-identical and run `flutter gen-l10n` after editing ARB files.
- **Locked UX invariants:**
  - Default first-run locale is `'zh'` (`test/preferences_test.dart`).
  - Desktop `GlTextField` at 1.0× text scale stays exactly `32 px` tall with `0 px` vertical jitter (`test/layout_regression_test.dart`).
- **`material_ui` `IconButtonTheme` constraint trap:** Never set `maximumSize: null` when `minimumSize` exceeds `iconSize`; `_IconButtonM3` falls back to `iconSize` and throws non-normalized `BoxConstraints`. Always set `maximumSize: Size(density.tapTarget, density.tapTarget)`.
- **Windows Flutter 3.50 `AccessibilityBridge`, `ShellExecuteW`, & WIC Threading traps:**
  - `ExcludeSemantics(excluding: isWindows)` in `gearlab_app.dart` and single-route `ExportDialog(executeInline: true)` prevent a null-parent crash in `flutter_windows.dll`. Do not remove until verified fixed in a newer Flutter engine.
  - Always launch external URLs (`LaunchUrlOutOfProcess`) and local folders (`OpenFolderOutOfProcess`) out-of-process via `CreateProcessW` -> `%SystemRoot%\explorer.exe` with `dwCreationFlags = 0` and strict input validation; never call `ShellExecuteW` on Flutter's STA UI thread, which crashes `BEX64 / 0xc0000005` during dialog teardown.
  - Keep `flutter::MethodResult` ownership strictly on the Win32 UI thread (`pending_encodes_` map cleared in `OnDestroy()` before destroying `flutter_controller_`), never destroy `MethodResult` on detached background WIC threads, and guard `WM_FONTCHANGE` against null `flutter_controller_`.
  - Keep `main.cpp` crash logging UEF-only, static-buffer bounds-clamped, with zero dynamic DLL loads or automatic `.dmp` writes in release; `flutter_windows.dll` overwrites early `SetUnhandledExceptionFilter` calls, so re-assert after `window.Create(...)`.
  - **Known unlocalized triage note (v1.1.8–v1.1.9)**: Windows rapid camera switching & large catalog modal opening (`BEX64 / StackHash_0151 / Data=8`) stopped reproducing after mitigations (`CameraPanel` `_dismissed` double-pop guard + `_cameraPanelOpenByNav` re-entrancy guard + single-channel serialized `CameraCatalog.loadOne(..., onlyIfPinned: true)` + ref-counted `CameraCatalog.loadThumb` via `SerializedCameraCard` + out-of-process shell launches), without capturing a native stack trace; never restore direct `Image.asset`/`Image.file` concurrent decoding in `GlCameraCard` grids/strips or double-pop modals.
- **Transient preview, GPU disposal & TalkBack lifecycle traps:**
  - Never call `notifyListeners()` synchronously from widget `dispose()` (pass `notify: false` to `clearTransientFontPreview`), always call `entry.dispose()` after `OverlayEntry.remove()`, keep transient font origin owned by `GearLabController` (bumping only `stageRevision` during hover so the full editor tree doesn't rebuild), route modal pickers (cameras, fonts, film stocks) via `context.useTouchSheet` (`isCompactLayout || density.touch`) so Android tablets (`≥720dp`) keep System Back and `48dp` targets, and always pass `onTap:` on any interactive `Semantics(excludeSemantics: true)` so Android TalkBack double-tap activation works.
  - Use shared `deferDisposeImage(...)` (`canvas_utils.dart`) instead of synchronous `ui.Image.dispose()` inside `build()` or before `setState()` commits the replacement frame.
- **Responsive layout & Android / macOS platform rules:**
  - Drive structure from `LayoutBuilder` + `GlBreakpoint` (`380` / `420` / `460` / `520` / `680` / `720` / `480` height / `820` / `1100` / `1440`) rather than platform checks (tablets/foldables must unlock wide layouts and support vertical & tabletop `DisplayFeature` hinges; landscape phones `<480dp` tall stay in compact layout).
  - Keep root `AnnotatedRegion<SystemUiOverlayStyle>` synced to resolved brightness in `gearlab_app.dart` (with `systemStatusBarContrastEnforced: false` & `systemNavigationBarContrastEnforced: false`) so returning from dark full-bleed overlays (`_GalleryFullscreenPreview`) restores dark status bar icons in Light Mode.
  - Keep `TargetPlatform.android` on `PredictiveBackPageTransitionsBuilder()`, wrap dark full-bleed overlays (e.g. `_GalleryFullscreenPreview`) in `AnnotatedRegion<SystemUiOverlayStyle>` with light icons, and keep `android/app/build.gradle.kts` `packaging.jniLibs.excludes` synced to `-Ptarget-platform` (`FlutterPlugin.configureAbiWithoutSplits()` clears `ndk.abiFilters` in `afterEvaluate`, so packaging excludes are required to stop third-party `libdartjni.so` from leaking incomplete ABIs into release APKs).
  - On macOS, keep `MainMenu.xib` free of `APP_NAME` placeholders and `Cmd+E` collisions, mount `PlatformMenuBar` in `editor_page.dart`, and preserve `MainFlutterWindow.swift`'s `gearlab/drag_drop` channel (appearance sync, ImageIO JPG encoding, Finder drops).
  - Wrap inline mobile sheets with `PopScope` so Android Back collapses the sheet before exiting, account for `MediaQuery.viewInsetsOf(context).bottom` when sizing sheets, protect both compact & wide views with horizontal + vertical `SafeArea` insets, keep bottom dock ≤5 items, paint `InkWell` ripples on a `Material` surface (never occluded by opaque child `AnimatedContainer`), enforce `48×48 dp` touch targets on touch density, and honor `context.glDuration(...)` for Reduce Motion.
  - Use Material icons on Android (`Icons.share_outlined`, `Icons.more_vert`, never `Icons.ios_share` or `Icons.more_horiz`).
  - Use `p.onInverseAccent` for action text on inverted `p.ink` surfaces (`SnackBarThemeData`) so light/dark contrast stays ≥4.5:1; never use `p.ink` for shadows or barriers (use `p.shadow` / `p.scrim` so dark mode does not invert into a white halo).
- **Android MediaStore sorting trap:** On Android 11+, `QUERY_ARG_SORT_COLUMNS` only appends `DESC` to the last column; always use `QUERY_ARG_SQL_SORT_ORDER` with explicit `DESC` on every column.
- **Graphics & test traps:**
  - `HSVColor.hue` is in degrees `0..360` (not `0..1`).
  - `CustomPainter.shouldRepaint` must compare every painted property (including `border`).
  - Wrap real disk/image decode calls (`controller.initialize()`, `addPaths()`) in `tester.runAsync(...)` inside `testWidgets`.
- **Camera template assets:** Source strictly from official brand sites first, falling back to `pxlmag.com` (never AI placeholders; suggest `≥760px` wide source, minimum `≥480px`). Cap the **long edge at `≤960px`** (`scale` via Lanczos, never upscale) and encode as transparent WebP (`-lossless 0 -quality 95 -compression_level 6`, preserving lossless alpha; keep `ricoh-gr4.webp` present for `workspace_store_test.dart` and `catalog_test.dart`, and keep `poster_regression_test.dart` pixel-identical). **Compression threshold (`220 KB`):** if a `q95` WebP exceeds `220 KB`, step down quality (`q92 → q88 → q85`, or `880px @ q90` if still over) until **`≤220 KB`**. Enforced automatically in `test/catalog_test.dart`; always verify dark/light backgrounds + `catalog_test.dart` + `camera_search_test.dart`.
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
