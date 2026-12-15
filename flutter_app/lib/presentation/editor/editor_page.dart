import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path_util;

import '../../app/app_preferences.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/app_update.dart';
import '../../domain/canvas_utils.dart' show deferDisposeImage;
import '../../domain/catalog.dart';
import '../../domain/collage_renderer.dart';
import '../../domain/exif_metadata.dart';
import '../../domain/film_edge_renderer.dart';
import '../../domain/models.dart';
import '../../domain/poster_renderer.dart';
import '../../domain/watermark_renderer.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../platform/app_platform.dart';
import 'android_gallery_picker.dart';
import 'camera_panel.dart';
import 'collage_sections.dart';
import 'color_picker_dialog.dart';
import 'custom_camera_dialog.dart';
import 'editor_controller.dart';
import 'export_dialog.dart';
import 'font_picker_field.dart';
import 'import_progress_overlay.dart';
import 'preferences_dialog.dart';
import 'release_notes_dialog.dart';
import 'reorderable_field_list.dart';
import 'watermark_sections.dart';

part 'editor_shell_desktop.dart';
part 'editor_mobile_shell.dart';
part 'editor_library_pane.dart';
part 'editor_stage_pane.dart';
part 'editor_inspector_pane.dart';
part 'editor_camera_sections.dart';

class EditorPage extends StatefulWidget {
  const EditorPage({super.key, required this.controller});

  final GearLabController controller;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final TextEditingController _wmCustomController;
  late final TextEditingController _collageHeaderController;
  final FocusNode _wmCustomFocus = FocusNode();
  final FocusNode _collageHeaderFocus = FocusNode();
  int? _mobileSheet;
  int? _sheetBeforeEyedropper;
  ComposeMode _lastMode = ComposeMode.camera;
  String? _fieldPath;
  bool _startupDialogOpen = false;
  ({Object token, VoidCallback undo})? _pendingUndo;

  GearLabController get controller => widget.controller;

  bool get _textInputFocused =>
      _wmCustomFocus.hasFocus || _collageHeaderFocus.hasFocus;

  @override
  void initState() {
    super.initState();
    _lastMode = controller.currentStyle.mode;
    _wmCustomController = TextEditingController(
      text: controller.currentStyle.watermark.customText,
    );
    _collageHeaderController = TextEditingController(
      text: controller.currentStyle.collage.headerTitle,
    );
    controller.addListener(_onControllerChanged);
    controller.eyedropperActive.addListener(_onEyedropperChanged);
    controller.pendingReleasePrompt.addListener(_onStartupPromptsChanged);
    controller.availableUpdate.addListener(_onStartupPromptsChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onStartupPromptsChanged();
    });
  }

  @override
  void didUpdateWidget(covariant EditorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      oldWidget.controller.eyedropperActive.removeListener(_onEyedropperChanged);
      oldWidget.controller.pendingReleasePrompt
          .removeListener(_onStartupPromptsChanged);
      oldWidget.controller.availableUpdate
          .removeListener(_onStartupPromptsChanged);
      widget.controller.addListener(_onControllerChanged);
      widget.controller.eyedropperActive.addListener(_onEyedropperChanged);
      widget.controller.pendingReleasePrompt
          .addListener(_onStartupPromptsChanged);
      widget.controller.availableUpdate.addListener(_onStartupPromptsChanged);
      _lastMode = widget.controller.currentStyle.mode;
      _fieldPath = null;
      _syncTextFields();
    }
  }

  @override
  void dispose() {
    controller.removeListener(_onControllerChanged);
    controller.eyedropperActive.removeListener(_onEyedropperChanged);
    controller.pendingReleasePrompt.removeListener(_onStartupPromptsChanged);
    controller.availableUpdate.removeListener(_onStartupPromptsChanged);
    _wmCustomController.dispose();
    _collageHeaderController.dispose();
    _wmCustomFocus.dispose();
    _collageHeaderFocus.dispose();
    super.dispose();
  }

  int _maxMobileSheetFor(ComposeMode mode) {
    return switch (mode) {
      ComposeMode.camera => 3,
      ComposeMode.watermark => 2,
      ComposeMode.film => 2,
      ComposeMode.collage => 2,
    };
  }

  void _onEyedropperChanged() {
    if (!mounted) return;
    if (controller.eyedropperActive.value) {
      if (_mobileSheet != null) {
        _sheetBeforeEyedropper = _mobileSheet;
        setState(() => _mobileSheet = null);
      }
    } else if (_sheetBeforeEyedropper != null) {
      final int candidate = _sheetBeforeEyedropper!;
      _sheetBeforeEyedropper = null;
      // Defer one microtask so controller mutations that deactivate eyedropper
      // (mode switch, photo clear/removal, export) finish updating state first.
      unawaited(
        Future<void>.microtask(() {
          if (!mounted ||
              controller.eyedropperActive.value ||
              controller.busy ||
              controller.currentStyle.mode != ComposeMode.camera ||
              controller.currentStyle.cameraOnly ||
              controller.selectedPhoto == null ||
              ModalRoute.of(context)?.isCurrent != true) {
            return;
          }
          if (_mobileSheet == null) {
            final int restored = candidate.clamp(
              -1,
              _maxMobileSheetFor(controller.currentStyle.mode),
            );
            setState(() => _mobileSheet = restored);
          }
        }),
      );
    }
  }

  void _onStartupPromptsChanged() {
    if (!mounted || _startupDialogOpen) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    if (controller.pendingReleasePrompt.value) {
      unawaited(_presentReleaseNotesDialog());
      return;
    }
    final AppUpdateResult? update = controller.availableUpdate.value;
    if (update != null && update.status == AppUpdateStatus.available) {
      unawaited(_presentUpdateAvailableDialog(update));
    }
  }

  Future<void> _presentReleaseNotesDialog() async {
    if (!mounted || _startupDialogOpen) return;
    _startupDialogOpen = true;
    bool clickedStar = false;
    final bool useSheet = context.useTouchSheet;
    try {
      if (useSheet) {
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (BuildContext dialogContext) {
            return ReleaseNotesDialog(
              hasClickedStar: controller.hasClickedGitHubStar,
              isFirstLaunch: controller.isFirstLaunchReleasePrompt,
              asBottomSheet: true,
              onDismiss: () => Navigator.of(dialogContext).pop(),
              onStarGitHub: () {
                clickedStar = true;
                Navigator.of(dialogContext).pop();
                unawaited(controller.openExternalUrl(kGitHubRepoUrl));
              },
            );
          },
        );
      } else {
        await showDialog<void>(
          context: context,
          builder: (BuildContext dialogContext) {
            return ReleaseNotesDialog(
              hasClickedStar: controller.hasClickedGitHubStar,
              isFirstLaunch: controller.isFirstLaunchReleasePrompt,
              onDismiss: () => Navigator.of(dialogContext).pop(),
              onStarGitHub: () {
                clickedStar = true;
                Navigator.of(dialogContext).pop();
                unawaited(controller.openExternalUrl(kGitHubRepoUrl));
              },
            );
          },
        );
      }
    } finally {
      controller.markReleasePromptSeen(clickedStar: clickedStar);
      _startupDialogOpen = false;
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _onStartupPromptsChanged();
        });
      }
    }
  }

  Future<void> _presentUpdateAvailableDialog(AppUpdateResult result) async {
    if (!mounted || _startupDialogOpen) return;
    _startupDialogOpen = true;
    bool ignoreVersion = false;
    final bool useSheet = context.useTouchSheet;
    try {
      if (useSheet) {
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (BuildContext sheetContext) {
            return UpdateAvailableDialog(
              result: result,
              asBottomSheet: true,
              onDownload: () {
                Navigator.of(sheetContext).pop();
                unawaited(controller.openExternalUrl(result.releaseUrl));
              },
              onRemindLater: () => Navigator.of(sheetContext).pop(),
              onIgnoreVersion: () {
                ignoreVersion = true;
                Navigator.of(sheetContext).pop();
              },
            );
          },
        );
      } else {
        await showDialog<void>(
          context: context,
          builder: (BuildContext dialogContext) {
            return UpdateAvailableDialog(
              result: result,
              onDownload: () {
                Navigator.of(dialogContext).pop();
                unawaited(controller.openExternalUrl(result.releaseUrl));
              },
              onRemindLater: () => Navigator.of(dialogContext).pop(),
              onIgnoreVersion: () {
                ignoreVersion = true;
                Navigator.of(dialogContext).pop();
              },
            );
          },
        );
      }
    } finally {
      controller.dismissAvailableUpdate(ignoreVersion: ignoreVersion);
      _startupDialogOpen = false;
    }
  }

  void _onControllerChanged() {
    if (!mounted) return;
    _syncTextFields();
    final ComposeMode mode = controller.currentStyle.mode;
    if (mode != _lastMode) {
      _lastMode = mode;
      if (_mobileSheet != null && _mobileSheet! >= 0) {
        _mobileSheet = 0;
      }
    } else if (_mobileSheet != null && _mobileSheet! > _maxMobileSheetFor(mode)) {
      _mobileSheet = 0;
    }
    setState(() {});
  }

  void _syncField(
    TextEditingController ctrl,
    FocusNode focus,
    String value,
    bool force,
  ) {
    if (force || (!focus.hasFocus && ctrl.text != value)) ctrl.text = value;
  }

  void _syncTextFields() {
    final StyleSettings style = controller.currentStyle;
    final String? path = controller.selectedPhoto?.path;
    final bool selectionChanged = path != _fieldPath;
    _fieldPath = path;
    _syncField(
      _wmCustomController,
      _wmCustomFocus,
      style.watermark.customText,
      selectionChanged,
    );
    _syncField(
      _collageHeaderController,
      _collageHeaderFocus,
      style.collage.headerTitle,
      selectionChanged,
    );
  }

  Future<void> _import() async {
    if (controller.busy || controller.importing) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      int count = 0;
      bool attempted = false;
      if (controller.platform.supportsInAppGallery) {
        final GalleryPickSelection? selection =
            await AndroidGalleryPicker.pickSelection(
              context,
              platform: controller.platform,
            );
        if (!mounted) return;
        if (selection != null) {
          if (!selection.isEmpty) {
            attempted = true;
            count = await controller.importGallerySelection(
              selection.assets,
              previewThumb: selection.previewThumb,
            );
          }
        } else {
          // Permission denied: gracefully fall back to system picker.
          count = await controller.pickImages(dialogTitle: l10n.importPhotos);
        }
      } else {
        count = await controller.pickImages(dialogTitle: l10n.importPhotos);
      }
      if (!mounted) return;
      if (controller.lastImportCancelled) {
        _announce(l10n.importCancelled);
        return;
      }
      if (count <= 0) {
        if (attempted) {
          _announce(l10n.importFailed);
        }
        return;
      }
      _announce(
        count == 1
            ? l10n.importedCountOne
            : l10n.importedCount(count),
      );
    } catch (_) {
      if (!mounted) return;
      _announce(l10n.importFailed);
    }
  }

  Future<void> _openExport(ExportScope? scope) async {
    if (controller.busy || controller.importing) return;
    if (controller.photos.isEmpty) {
      _announce(AppLocalizations.of(context).emptyExport);
      return;
    }
    _sheetBeforeEyedropper = null;
    if (context.useTouchSheet) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        isDismissible: false,
        enableDrag: false,
        backgroundColor: Colors.transparent,
        builder: (BuildContext sheetContext) => ExportDialog(
          controller: controller,
          initialScope: scope,
          executeInline: true,
          asBottomSheet: true,
        ),
      );
    } else {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) => ExportDialog(
          controller: controller,
          initialScope: scope,
          executeInline: true,
        ),
      );
    }
    _onStartupPromptsChanged();
  }

  String _modeDisplayName(AppLocalizations l10n, ComposeMode mode) {
    return switch (mode) {
      ComposeMode.camera => l10n.modeCameraShort,
      ComposeMode.watermark => l10n.modeWatermarkShort,
      ComposeMode.film => l10n.modeFilmShort,
      ComposeMode.collage => l10n.modeCollage,
    };
  }

  Duration _undoSnackDuration(BuildContext context) {
    final bool extended =
        MediaQuery.accessibleNavigationOf(context) ||
        MediaQuery.disableAnimationsOf(context);
    return Duration(milliseconds: extended ? 6000 : 5000);
  }

  void _setPendingUndo(({Object token, VoidCallback undo})? next) {
    if (_pendingUndo == next) return;
    if (mounted) {
      setState(() => _pendingUndo = next);
    } else {
      _pendingUndo = next;
    }
  }

  void _showUndoSnack({
    required Object token,
    required String message,
    required VoidCallback onUndo,
    VoidCallback? onClosed,
  }) {
    if (!mounted) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    _setPendingUndo((token: token, undo: onUndo));
    final ScaffoldFeatureController<SnackBar, SnackBarClosedReason> snack =
        messenger.showSnackBar(
          SnackBar(
            persist: false,
            duration: _undoSnackDuration(context),
            dismissDirection: DismissDirection.horizontal,
            margin: _compactSnackMargin(),
            content: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            action: SnackBarAction(
              label: l10n.undo,
              onPressed: () {
                if (_pendingUndo?.token == token) {
                  _setPendingUndo(null);
                }
                onUndo();
              },
            ),
          ),
        );
    snack.closed.then((SnackBarClosedReason _) {
      if (_pendingUndo?.token == token) {
        _setPendingUndo(null);
      }
      onClosed?.call();
    });
  }

  bool get _canUndo => _pendingUndo != null || controller.canUndoStyle;
  bool get _canRedo => controller.canRedoStyle;

  bool _performUndo({bool fromButton = false}) {
    if (!mounted) return false;
    if (fromButton) {
      FocusManager.instance.primaryFocus?.unfocus();
    } else if (_isEditingText) {
      return false;
    }
    final ({Object token, VoidCallback undo})? pending = _pendingUndo;
    final bool usePending =
        pending != null &&
        (pending.token is RemovedPhotoEntry ||
            controller.isTopStyleUndo(pending.token));
    if (usePending) {
      _setPendingUndo(null);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      pending.undo();
      return true;
    }
    if (controller.undoStyle()) {
      _announce(AppLocalizations.of(context).undoApplied);
      return true;
    }
    return false;
  }

  bool _performRedo({bool fromButton = false}) {
    if (!mounted) return false;
    if (fromButton) {
      FocusManager.instance.primaryFocus?.unfocus();
    } else if (_isEditingText) {
      return false;
    }
    if (controller.redoStyle()) {
      _announce(AppLocalizations.of(context).redoApplied);
      return true;
    }
    return false;
  }

  void _invokeFocusedTextIntent(Intent intent) {
    final BuildContext? focusContext =
        FocusManager.instance.primaryFocus?.context;
    if (focusContext == null) return;
    Actions.maybeInvoke(focusContext, intent);
  }

  void _toggleSyncAll() {
    final bool next = !controller.syncAll;
    final StyleUndoSnapshot? snapshot = controller.setSyncAll(next);
    if (snapshot == null || !mounted) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    _showUndoSnack(
      token: snapshot,
      message: l10n.syncAllApplied(controller.photos.length),
      onUndo: () => controller.restoreStyleSnapshot(snapshot),
    );
  }

  Future<void> _confirmReset() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ComposeMode mode = controller.currentStyle.mode;
    final String modeName = _modeDisplayName(l10n, mode);
    final bool affectsAll =
        mode == ComposeMode.collage ||
        (controller.syncAll && controller.photos.length > 1);
    final String scopeLabel = affectsAll
        ? l10n.resetScopeAll(controller.photos.length)
        : l10n.resetScopeCurrent;
    final bool? yes = await _showConfirmModal(
      title: l10n.resetConfirmTitleMode(modeName),
      message: l10n.resetConfirmBodyScoped(modeName, scopeLabel),
      confirmLabel: l10n.reset,
    );
    if (yes == true && mounted) {
      final StyleUndoSnapshot snapshot = controller.resetStyle();
      _showUndoSnack(
        token: snapshot,
        message: l10n.resetDone(modeName),
        onUndo: () => controller.restoreStyleSnapshot(snapshot),
      );
    }
    _onStartupPromptsChanged();
  }

  Future<void> _confirmClear() async {
    if (controller.photos.isEmpty) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? yes = await _showConfirmModal(
      title: l10n.clearConfirmTitle,
      message: l10n.clearConfirmBody(controller.photos.length),
      confirmLabel: l10n.clearPhotos,
      destructive: true,
    );
    if (yes == true) {
      _setPendingUndo(null);
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
      controller.clearPhotos();
    }
    _onStartupPromptsChanged();
  }

  Future<bool?> _showConfirmModal({
    required String title,
    required String message,
    required String confirmLabel,
    bool destructive = false,
  }) {
    if (context.useTouchSheet) {
      return showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (BuildContext sheetContext) => _ConfirmDialog(
          title: title,
          message: message,
          confirmLabel: confirmLabel,
          destructive: destructive,
          asBottomSheet: true,
        ),
      );
    }
    return showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => _ConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        destructive: destructive,
      ),
    );
  }

  Future<void> _showShortcutsDialog() async {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) =>
          _ShortcutsDialog(isMacOS: controller.platform.isMacOS),
    );
    _onStartupPromptsChanged();
  }

  Future<void> _showPreferences() async {
    if (context.useTouchSheet) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (BuildContext sheetContext) => PreferencesDialog(
          controller: controller,
          asBottomSheet: true,
        ),
      );
    } else {
      await showDialog<void>(
        context: context,
        builder: (BuildContext dialogContext) =>
            PreferencesDialog(controller: controller),
      );
    }
    _onStartupPromptsChanged();
  }

  EdgeInsets? _compactSnackMargin() {
    if (!context.isCompactLayout) return null;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    final bool quickBarVisible =
        _mobileSheet == null &&
        !controller.eyedropperActive.value &&
        controller.photos.isNotEmpty &&
        MediaQuery.sizeOf(context).height >= GlBreakpoint.compactHeight &&
        (_canUndo ||
            _canRedo ||
            (controller.currentStyle.mode != ComposeMode.collage &&
                controller.photos.length > 1));
    final double extraQuickBar = quickBarVisible
        ? context.density.tapTarget + GlSpace.sm
        : 0.0;
    return EdgeInsets.fromLTRB(
      GlSpace.md,
      0,
      GlSpace.md,
      GlSize.dockHeight + GlSpace.sm + extraQuickBar + bottomInset,
    );
  }

  void _announce(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 2200),
          dismissDirection: DismissDirection.horizontal,
          margin: _compactSnackMargin(),
          content: Text(
            message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
  }

  void _selectRelative(int delta) {
    if (controller.photos.isEmpty) return;
    final int total = controller.photos.length;
    final bool collageWindow =
        controller.currentStyle.mode == ComposeMode.collage &&
        controller.hasCollageWindowMode;
    final int base = collageWindow
        ? (controller.collageStartPhotoIndex ??
              (controller.selectedIndex < 0 ? 0 : controller.selectedIndex))
        : (controller.selectedIndex < 0 ? 0 : controller.selectedIndex);
    final int index = (base + delta).clamp(0, total - 1);
    if (collageWindow) {
      controller.setCollageStartIndex(index);
    } else {
      controller.selectPhoto(index);
    }
  }

  void _removePhotoWithUndo(int index) {
    final RemovedPhotoEntry? entry = controller.removePhotoUndoable(index);
    if (entry == null || !mounted) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    _showUndoSnack(
      token: entry,
      message: l10n.photoRemoved(entry.photo.name),
      onUndo: () => controller.restoreRemovedPhoto(entry),
      onClosed: () => controller.finalizeRemovedPhoto(entry),
    );
  }

  void _removeSelected() {
    if (controller.selectedIndex >= 0) {
      _removePhotoWithUndo(controller.selectedIndex);
    }
  }

  bool get _isEditingText {
    if (_textInputFocused) return true;
    final BuildContext? focusCtx = FocusManager.instance.primaryFocus?.context;
    if (focusCtx == null) return false;
    if (focusCtx.widget is EditableText) return true;
    return focusCtx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final LogicalKeyboardKey key = event.logicalKey;
    final HardwareKeyboard hw = HardwareKeyboard.instance;
    final bool primaryModifier = controller.platform.isMacOS
        ? (hw.isMetaPressed && !hw.isControlPressed && !hw.isAltPressed)
        : (hw.isControlPressed && !hw.isMetaPressed && !hw.isAltPressed);

    if (primaryModifier) {
      if (key == LogicalKeyboardKey.keyZ) {
        if (!_isEditingText) {
          final bool didAct = hw.isShiftPressed
              ? _performRedo()
              : _performUndo();
          if (didAct) return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      }
      if (key == LogicalKeyboardKey.keyY && !controller.platform.isMacOS) {
        if (!_isEditingText && _performRedo()) {
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      }
      if (key == LogicalKeyboardKey.comma && controller.platform.isMacOS) {
        _showPreferences();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyO) {
        _import();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyE) {
        _openExport(null);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyS) {
        unawaited(controller.persistNow());
        _announce(AppLocalizations.of(context).workspaceSaved);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (controller.eyedropperActive.value) {
      if (key == LogicalKeyboardKey.escape) {
        controller.setEyedropperActive(false);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowLeft ||
          key == LogicalKeyboardKey.arrowRight ||
          key == LogicalKeyboardKey.delete ||
          key == LogicalKeyboardKey.backspace) {
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    // Never intercept Backspace, Delete, or Arrow keys while any TextField is
    // focused; returning ignored lets EditableText handle them normally.
    if (_isEditingText) return KeyEventResult.ignored;

    if (key == LogicalKeyboardKey.question ||
        (key == LogicalKeyboardKey.slash && hw.isShiftPressed)) {
      unawaited(_showShortcutsDialog());
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowLeft) {
      _selectRelative(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _selectRelative(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.delete ||
        key == LogicalKeyboardKey.backspace) {
      _removeSelected();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final int? activeSheet = _mobileSheet == null
        ? null
        : (_mobileSheet! < 0
              ? -1
              : _mobileSheet!.clamp(
                  0,
                  _maxMobileSheetFor(controller.currentStyle.mode),
                ));
    final Widget root = Focus(
      autofocus: !touch,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: p.canvas,
        body: Stack(
          children: <Widget>[
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double width = constraints.maxWidth;
                final bool compact =
                    width < GlBreakpoint.compact ||
                    constraints.maxHeight < GlBreakpoint.compactHeight;
                final bool medium = width < GlBreakpoint.medium;
                final Widget layoutChild = compact
                    ? _AndroidScheme2Shell(
                        controller: controller,
                        wmCustomController: _wmCustomController,
                        wmCustomFocus: _wmCustomFocus,
                        collageHeaderController: _collageHeaderController,
                        collageHeaderFocus: _collageHeaderFocus,
                        activeSheet: activeSheet,
                        onToggleSheet: (int index) {
                          setState(() {
                            _mobileSheet = _mobileSheet == index ? null : index;
                          });
                        },
                        onCollapseSheet: () =>
                            setState(() => _mobileSheet = null),
                        onImport: _import,
                        onExport: _openExport,
                        onToggleSyncAll: _toggleSyncAll,
                        onReset: _confirmReset,
                        onClear: _confirmClear,
                        onRemovePhoto: _removePhotoWithUndo,
                        onPreferences: _showPreferences,
                        canUndo: _canUndo,
                        canRedo: _canRedo,
                        onUndo: () => _performUndo(fromButton: true),
                        onRedo: () => _performRedo(fromButton: true),
                      )
                    : Column(
                        children: <Widget>[
                          ColoredBox(
                            color: p.surface,
                            child: SafeArea(
                              bottom: false,
                              child: _TopBar(
                                controller: controller,
                                onPreferences: _showPreferences,
                                onShowShortcuts: _showShortcutsDialog,
                                canUndo: _canUndo,
                                canRedo: _canRedo,
                                onUndo: () => _performUndo(fromButton: true),
                                onRedo: () => _performRedo(fromButton: true),
                              ),
                            ),
                          ),
                          Expanded(
                            child: SafeArea(
                              top: false,
                              child: _DesktopLayout(
                                controller: controller,
                                wmCustomController: _wmCustomController,
                                wmCustomFocus: _wmCustomFocus,
                                collageHeaderController:
                                    _collageHeaderController,
                                collageHeaderFocus: _collageHeaderFocus,
                                medium: medium,
                                windowPadding: MediaQuery.paddingOf(context),
                                onImport: _import,
                                onExport: _openExport,
                                onToggleSyncAll: _toggleSyncAll,
                                onReset: _confirmReset,
                                onClear: _confirmClear,
                                onRemovePhoto: _removePhotoWithUndo,
                              ),
                            ),
                          ),
                        ],
                      );
                return ValueListenableBuilder<bool>(
                  valueListenable: controller.eyedropperActive,
                  builder: (BuildContext context, bool picking, Widget? child) {
                    final bool hasOpenCompactSheet =
                        compact && activeSheet != null;
                    return PopScope(
                      canPop:
                          !hasOpenCompactSheet &&
                          !controller.importing &&
                          !picking,
                      onPopInvokedWithResult: (bool didPop, Object? _) {
                        if (!didPop) {
                          if (controller.importing) {
                            controller.cancelImport();
                          } else if (picking) {
                            controller.setEyedropperActive(false);
                          } else if (hasOpenCompactSheet) {
                            setState(() => _mobileSheet = null);
                          }
                        }
                      },
                      child: child!,
                    );
                  },
                  child: layoutChild,
                );
              },
            ),
            Positioned.fill(
              child: ImportProgressOverlay(
                progressListenable: controller.importProgress,
                onCancel: controller.cancelImport,
              ),
            ),
          ],
        ),
      ),
    );
    if (!controller.platform.isMacOS) return root;
    final AppLocalizations l10n = AppLocalizations.of(context);
    bool isTopRoute() => mounted && ModalRoute.of(context)?.isCurrent == true;
    return PlatformMenuBar(
      menus: <PlatformMenuItem>[
        PlatformMenu(
          label: 'GearLab',
          menus: <PlatformMenuItem>[
            if (PlatformProvidedMenuItem.hasMenu(
              PlatformProvidedMenuItemType.about,
            ))
              const PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.about,
              ),
            PlatformMenuItemGroup(
              members: <PlatformMenuItem>[
                PlatformMenuItem(
                  label: l10n.preferences,
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.comma,
                    meta: true,
                  ),
                  onSelected: () {
                    if (isTopRoute()) unawaited(_showPreferences());
                  },
                ),
              ],
            ),
            if (PlatformProvidedMenuItem.hasMenu(
              PlatformProvidedMenuItemType.servicesSubmenu,
            ))
              const PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.servicesSubmenu,
              ),
            PlatformMenuItemGroup(
              members: <PlatformMenuItem>[
                if (PlatformProvidedMenuItem.hasMenu(
                  PlatformProvidedMenuItemType.hide,
                ))
                  const PlatformProvidedMenuItem(
                    type: PlatformProvidedMenuItemType.hide,
                  ),
                if (PlatformProvidedMenuItem.hasMenu(
                  PlatformProvidedMenuItemType.hideOtherApplications,
                ))
                  const PlatformProvidedMenuItem(
                    type: PlatformProvidedMenuItemType.hideOtherApplications,
                  ),
                if (PlatformProvidedMenuItem.hasMenu(
                  PlatformProvidedMenuItemType.showAllApplications,
                ))
                  const PlatformProvidedMenuItem(
                    type: PlatformProvidedMenuItemType.showAllApplications,
                  ),
              ],
            ),
            if (PlatformProvidedMenuItem.hasMenu(
              PlatformProvidedMenuItemType.quit,
            ))
              const PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.quit,
              ),
          ],
        ),
        PlatformMenu(
          label: l10n.menuFile,
          menus: <PlatformMenuItem>[
            PlatformMenuItem(
              label: l10n.importPhotos,
              shortcut: const SingleActivator(
                LogicalKeyboardKey.keyO,
                meta: true,
              ),
              onSelected: () {
                if (isTopRoute()) unawaited(_import());
              },
            ),
            PlatformMenuItem(
              label: l10n.exportWork,
              shortcut: const SingleActivator(
                LogicalKeyboardKey.keyE,
                meta: true,
              ),
              onSelected: controller.photos.isEmpty
                  ? null
                  : () {
                      if (isTopRoute()) unawaited(_openExport(null));
                    },
            ),
            PlatformMenuItem(
              label: l10n.menuSaveWorkspace,
              shortcut: const SingleActivator(
                LogicalKeyboardKey.keyS,
                meta: true,
              ),
              onSelected: () {
                if (!isTopRoute()) return;
                unawaited(controller.persistNow());
                _announce(l10n.workspaceSaved);
              },
            ),
          ],
        ),
        PlatformMenu(
          label: l10n.menuEdit,
          menus: <PlatformMenuItem>[
            // Keep Cmd+Z / Cmd+X/C/V/A unbound on the menu bar so EditableText
            // retains native text shortcuts without double-firing, while
            // clicking Edit menu actions dispatches cleanly to the workspace
            // or focused text field.
            PlatformMenuItemGroup(
              members: <PlatformMenuItem>[
                PlatformMenuItem(
                  label: l10n.undo,
                  onSelected:
                      (_isEditingText ||
                          _pendingUndo != null ||
                          controller.canUndoStyle)
                      ? () {
                          if (_isEditingText) {
                            _invokeFocusedTextIntent(
                              const UndoTextIntent(
                                SelectionChangedCause.keyboard,
                              ),
                            );
                          } else if (isTopRoute()) {
                            _performUndo();
                          }
                        }
                      : null,
                ),
                PlatformMenuItem(
                  label: l10n.redo,
                  onSelected: (_isEditingText || controller.canRedoStyle)
                      ? () {
                          if (_isEditingText) {
                            _invokeFocusedTextIntent(
                              const RedoTextIntent(
                                SelectionChangedCause.keyboard,
                              ),
                            );
                          } else if (isTopRoute()) {
                            _performRedo();
                          }
                        }
                      : null,
                ),
              ],
            ),
            PlatformMenuItemGroup(
              members: <PlatformMenuItem>[
                PlatformMenuItem(
                  label: l10n.menuCut,
                  onSelected: () => _invokeFocusedTextIntent(
                    CopySelectionTextIntent.cut(SelectionChangedCause.keyboard),
                  ),
                ),
                PlatformMenuItem(
                  label: l10n.menuCopy,
                  onSelected: () => _invokeFocusedTextIntent(
                    CopySelectionTextIntent.copy,
                  ),
                ),
                PlatformMenuItem(
                  label: l10n.menuPaste,
                  onSelected: () => _invokeFocusedTextIntent(
                    const PasteTextIntent(SelectionChangedCause.keyboard),
                  ),
                ),
                PlatformMenuItem(
                  label: l10n.menuSelectAll,
                  onSelected: () => _invokeFocusedTextIntent(
                    const SelectAllTextIntent(SelectionChangedCause.keyboard),
                  ),
                ),
              ],
            ),
          ],
        ),
        PlatformMenu(
          label: l10n.menuWindow,
          menus: <PlatformMenuItem>[
            if (PlatformProvidedMenuItem.hasMenu(
              PlatformProvidedMenuItemType.minimizeWindow,
            ))
              const PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.minimizeWindow,
              ),
            if (PlatformProvidedMenuItem.hasMenu(
              PlatformProvidedMenuItemType.zoomWindow,
            ))
              const PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.zoomWindow,
              ),
            if (PlatformProvidedMenuItem.hasMenu(
              PlatformProvidedMenuItemType.toggleFullScreen,
            ))
              const PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.toggleFullScreen,
              ),
            if (PlatformProvidedMenuItem.hasMenu(
              PlatformProvidedMenuItemType.arrangeWindowsInFront,
            ))
              const PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.arrangeWindowsInFront,
              ),
          ],
        ),
      ],
      child: root,
    );
  }
}

// ---------------------------------------------------------------------------
// Dialogs shared by the editor
// ---------------------------------------------------------------------------

class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.destructive = false,
    this.asBottomSheet = false,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final bool destructive;
  final bool asBottomSheet;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return GlDialogFrame(
      title: title,
      description: message,
      maxWidth: GlBreakpoint.narrowModal,
      asBottomSheet: asBottomSheet,
      onClose: () => Navigator.pop(context, false),
      actions: <Widget>[
        GlButton(
          label: l10n.cancel,
          onPressed: () => Navigator.pop(context, false),
        ),
        GlButton(
          label: confirmLabel,
          variant: destructive ? GlButtonVariant.danger : GlButtonVariant.primary,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
  }
}

class _ShortcutsDialog extends StatelessWidget {
  const _ShortcutsDialog({required this.isMacOS});

  final bool isMacOS;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final String mod = isMacOS ? '⌘' : 'Ctrl+';
    final List<(String, String)> items = <(String, String)>[
      (l10n.importPhotos, '${mod}O'),
      (l10n.exportWork, '${mod}E'),
      (l10n.menuSaveWorkspace, '${mod}S'),
      (l10n.undo, '${mod}Z'),
      (l10n.redo, isMacOS ? '⇧⌘Z' : 'Ctrl+Y'),
      (l10n.shortcutsPrevNext, '← / →'),
      (l10n.shortcutsRemoveSelected, isMacOS ? '⌫' : 'Del'),
      (l10n.shortcutsExitTool, 'Esc'),
    ];
    return GlDialogFrame(
      title: l10n.shortcutsTitle,
      maxWidth: GlBreakpoint.narrowModal,
      onClose: () => Navigator.pop(context),
      actions: <Widget>[
        GlButton(
          label: l10n.done,
          variant: GlButtonVariant.primary,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int i = 0; i < items.length; i++) ...<Widget>[
            if (i > 0) Divider(height: GlSpace.md, color: p.lineSoft),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    items[i].$1,
                    style: GlType.body.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(width: GlSpace.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: GlSpace.sm,
                    vertical: GlSpace.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: p.sunken,
                    borderRadius: BorderRadius.circular(GlRadius.sm),
                    border: Border.all(color: p.line),
                  ),
                  child: Text(
                    items[i].$2,
                    style: GlType.numeric.copyWith(
                      color: p.ink2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
