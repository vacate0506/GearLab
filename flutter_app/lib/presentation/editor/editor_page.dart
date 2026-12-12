import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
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
import 'editor_controller.dart';
import 'export_dialog.dart';
import 'font_picker_field.dart';
import 'import_progress_overlay.dart';
import 'preferences_dialog.dart';
import 'release_notes_dialog.dart';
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
  late final TextEditingController _titleController;
  late final TextEditingController _subtitleController;
  late final TextEditingController _wmCustomController;
  late final TextEditingController _collageHeaderController;
  final FocusNode _titleFocus = FocusNode();
  final FocusNode _subtitleFocus = FocusNode();
  final FocusNode _wmCustomFocus = FocusNode();
  final FocusNode _collageHeaderFocus = FocusNode();
  int? _mobileSheet;
  ComposeMode _lastMode = ComposeMode.camera;
  String? _fieldPath;
  bool _startupDialogOpen = false;

  GearLabController get controller => widget.controller;

  bool get _textInputFocused =>
      _titleFocus.hasFocus ||
      _subtitleFocus.hasFocus ||
      _wmCustomFocus.hasFocus ||
      _collageHeaderFocus.hasFocus;

  @override
  void initState() {
    super.initState();
    _lastMode = controller.currentStyle.mode;
    _titleController = TextEditingController(text: controller.currentStyle.title);
    _subtitleController = TextEditingController(
      text: controller.currentStyle.subtitle,
    );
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
  void dispose() {
    controller.removeListener(_onControllerChanged);
    controller.eyedropperActive.removeListener(_onEyedropperChanged);
    controller.pendingReleasePrompt.removeListener(_onStartupPromptsChanged);
    controller.availableUpdate.removeListener(_onStartupPromptsChanged);
    _titleController.dispose();
    _subtitleController.dispose();
    _wmCustomController.dispose();
    _collageHeaderController.dispose();
    _titleFocus.dispose();
    _subtitleFocus.dispose();
    _wmCustomFocus.dispose();
    _collageHeaderFocus.dispose();
    super.dispose();
  }

  int _maxMobileSheetFor(ComposeMode mode) {
    return switch (mode) {
      ComposeMode.camera => 3,
      ComposeMode.watermark => 2,
      ComposeMode.collage => 2,
    };
  }

  void _onEyedropperChanged() {
    if (!mounted) return;
    if (controller.eyedropperActive.value && _mobileSheet != null) {
      setState(() => _mobileSheet = null);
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
    try {
      await showDialog<void>(
        context: context,
        builder: (BuildContext dialogContext) {
          return ReleaseNotesDialog(
            hasClickedStar: controller.hasClickedGitHubStar,
            onDismiss: () => Navigator.of(dialogContext).pop(),
            onStarGitHub: () {
              clickedStar = true;
              Navigator.of(dialogContext).pop();
              unawaited(controller.openExternalUrl(kGitHubRepoUrl));
            },
          );
        },
      );
    } finally {
      _startupDialogOpen = false;
      controller.markReleasePromptSeen(clickedStar: clickedStar);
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
    try {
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
    } finally {
      _startupDialogOpen = false;
      controller.dismissAvailableUpdate(ignoreVersion: ignoreVersion);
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
    _syncField(_titleController, _titleFocus, style.title, selectionChanged);
    _syncField(_subtitleController, _subtitleFocus, style.subtitle, selectionChanged);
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
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => ExportDialog(
        controller: controller,
        initialScope: scope,
        executeInline: true,
      ),
    );
    _onStartupPromptsChanged();
  }

  Future<void> _confirmReset() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => _ConfirmDialog(
        title: l10n.resetConfirmTitle,
        message: l10n.resetConfirmBody,
        confirmLabel: l10n.reset,
      ),
    );
    if (yes == true) controller.resetStyle();
    _onStartupPromptsChanged();
  }

  Future<void> _confirmClear() async {
    if (controller.photos.isEmpty) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => _ConfirmDialog(
        title: l10n.clearConfirmTitle,
        message: l10n.clearConfirmBody,
        confirmLabel: l10n.clearPhotos,
        destructive: true,
      ),
    );
    if (yes == true) controller.clearPhotos();
    _onStartupPromptsChanged();
  }

  Future<void> _showPreferences() async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) =>
          PreferencesDialog(controller: controller),
    );
    _onStartupPromptsChanged();
  }

  EdgeInsets? _compactSnackMargin() {
    if (!context.isCompactLayout) return null;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    return EdgeInsets.fromLTRB(
      GlSpace.md,
      0,
      GlSpace.md,
      64 + bottomInset,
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
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final ScaffoldFeatureController<SnackBar, SnackBarClosedReason> snack =
        messenger.showSnackBar(
          SnackBar(
            persist: false,
            duration: const Duration(milliseconds: 2200),
            dismissDirection: DismissDirection.horizontal,
            margin: _compactSnackMargin(),
            content: Text(
              l10n.photoRemoved(entry.photo.name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            action: SnackBarAction(
              label: l10n.undo,
              onPressed: () => controller.restoreRemovedPhoto(entry),
            ),
          ),
        );
    snack.closed.then((SnackBarClosedReason _) {
      controller.finalizeRemovedPhoto(entry);
    });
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
    final bool ctrl = hw.isControlPressed && !hw.isAltPressed && !hw.isMetaPressed;

    if (ctrl) {
      if (key == LogicalKeyboardKey.keyO) {
        _import();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyE) {
        _openExport(null);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyS) {
        controller.persistNow();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.escape &&
        controller.eyedropperActive.value) {
      controller.setEyedropperActive(false);
      return KeyEventResult.handled;
    }

    // Never intercept Backspace, Delete, or Arrow keys while any TextField is
    // focused; returning ignored lets EditableText handle them normally.
    if (_isEditingText) return KeyEventResult.ignored;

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
    return Focus(
      autofocus: !touch,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: p.canvas,
        body: Stack(
          children: <Widget>[
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double width = constraints.maxWidth;
                final bool compact = width < GlBreakpoint.compact;
                final bool medium = width < GlBreakpoint.medium;
                final Widget layoutChild = compact
                    ? _AndroidScheme2Shell(
                        controller: controller,
                        titleController: _titleController,
                        subtitleController: _subtitleController,
                        titleFocus: _titleFocus,
                        subtitleFocus: _subtitleFocus,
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
                        onReset: _confirmReset,
                        onClear: _confirmClear,
                        onRemovePhoto: _removePhotoWithUndo,
                        onPreferences: _showPreferences,
                      )
                    : Column(
                        children: <Widget>[
                          ColoredBox(
                            color: p.surface,
                            child: SafeArea(
                              bottom: false,
                              child: _TopBar(
                                controller: controller,
                                onImport: _import,
                                onExport: _openExport,
                                onPreferences: _showPreferences,
                              ),
                            ),
                          ),
                          Expanded(
                            child: SafeArea(
                              top: false,
                              child: _DesktopLayout(
                                controller: controller,
                                titleController: _titleController,
                                subtitleController: _subtitleController,
                                titleFocus: _titleFocus,
                                subtitleFocus: _subtitleFocus,
                                wmCustomController: _wmCustomController,
                                wmCustomFocus: _wmCustomFocus,
                                collageHeaderController:
                                    _collageHeaderController,
                                collageHeaderFocus: _collageHeaderFocus,
                                medium: medium,
                                windowPadding: MediaQuery.paddingOf(context),
                                onImport: _import,
                                onExport: _openExport,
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
  });

  final String title;
  final String message;
  final String confirmLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return GlDialogFrame(
      title: title,
      description: message,
      maxWidth: 420,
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
