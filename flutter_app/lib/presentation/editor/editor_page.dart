import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_preferences.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/catalog.dart';
import '../../domain/collage_renderer.dart';
import '../../domain/models.dart';
import '../../domain/poster_renderer.dart';
import '../../domain/watermark_renderer.dart';
import '../../l10n/generated/app_localizations.dart';
import 'camera_panel.dart';
import 'collage_sections.dart';
import 'color_picker_dialog.dart';
import 'editor_controller.dart';
import 'export_dialog.dart';
import 'preferences_dialog.dart';
import 'watermark_sections.dart';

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
    controller.preferences.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    controller.removeListener(_onControllerChanged);
    controller.preferences.removeListener(_onControllerChanged);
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
      ComposeMode.camera => controller.template.hasScreen ? 4 : 3,
      ComposeMode.watermark => 2,
      ComposeMode.collage => 2,
    };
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

  void _syncTextFields() {
    final StyleSettings style = controller.currentStyle;
    final String? path = controller.selectedPhoto?.path;
    final bool selectionChanged = path != _fieldPath;
    _fieldPath = path;
    if (selectionChanged ||
        (!_titleFocus.hasFocus && _titleController.text != style.title)) {
      _titleController.text = style.title;
    }
    if (selectionChanged ||
        (!_subtitleFocus.hasFocus && _subtitleController.text != style.subtitle)) {
      _subtitleController.text = style.subtitle;
    }
    if (selectionChanged ||
        (!_wmCustomFocus.hasFocus &&
            _wmCustomController.text != style.watermark.customText)) {
      _wmCustomController.text = style.watermark.customText;
    }
    if (selectionChanged ||
        (!_collageHeaderFocus.hasFocus &&
            _collageHeaderController.text != style.collage.headerTitle)) {
      _collageHeaderController.text = style.collage.headerTitle;
    }
  }

  Future<void> _import() async {
    if (controller.busy) return;
    try {
      final int count = await controller.pickImages();
      if (!mounted || count <= 0) return;
      _announce(
        count == 1
            ? AppLocalizations.of(context).importedCountOne
            : AppLocalizations.of(context).importedCount(count),
      );
    } catch (error) {
      if (!mounted) return;
      _announce('$error');
    }
  }

  Future<void> _openExport(ExportScope? scope) async {
    if (controller.busy) return;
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
  }

  Future<void> _showPreferences() async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) =>
          PreferencesDialog(controller: controller),
    );
  }

  void _announce(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _selectRelative(int delta) {
    if (controller.photos.isEmpty) return;
    final int total = controller.photos.length;
    final int index = controller.selectedIndex < 0
        ? 0
        : (controller.selectedIndex + delta).clamp(0, total - 1);
    controller.selectPhoto(index);
  }

  void _removeSelected() {
    if (controller.selectedIndex >= 0) {
      controller.removePhoto(controller.selectedIndex);
    }
  }

  bool get _isEditingText {
    if (_textInputFocused) return true;
    final BuildContext? focusCtx = FocusManager.instance.primaryFocus?.context;
    if (focusCtx == null) return false;
    if (focusCtx.widget is EditableText) return true;
    return focusCtx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event, bool touch) {
    if (touch) return KeyEventResult.ignored;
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
    final bool touch = context.isTouchPlatform;
    final double width = MediaQuery.sizeOf(context).width;
    final bool compact = width < 720;
    final bool medium = width < 1100;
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
      onKeyEvent: (FocusNode node, KeyEvent event) =>
          _handleKeyEvent(node, event, touch),
      child: Scaffold(
        backgroundColor: p.canvas,
        body: compact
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
                onCollapseSheet: () => setState(() => _mobileSheet = null),
                onImport: _import,
                onExport: _openExport,
                onReset: _confirmReset,
                onClear: _confirmClear,
                onPreferences: _showPreferences,
              )
            : Column(
                children: <Widget>[
                  ColoredBox(
                    color: p.surface,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: MediaQuery.paddingOf(context).top,
                      ),
                      child: _TopBar(
                        controller: controller,
                        compact: false,
                        onImport: _import,
                        onExport: _openExport,
                        onPreferences: _showPreferences,
                      ),
                    ),
                  ),
                  Expanded(
                    child: _DesktopLayout(
                      controller: controller,
                      titleController: _titleController,
                      subtitleController: _subtitleController,
                      titleFocus: _titleFocus,
                      subtitleFocus: _subtitleFocus,
                      wmCustomController: _wmCustomController,
                      wmCustomFocus: _wmCustomFocus,
                      collageHeaderController: _collageHeaderController,
                      collageHeaderFocus: _collageHeaderFocus,
                      medium: medium,
                      onImport: _import,
                      onExport: _openExport,
                      onReset: _confirmReset,
                      onClear: _confirmClear,
                      onPreferences: _showPreferences,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shell
// ---------------------------------------------------------------------------

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.controller,
    required this.compact,
    required this.onImport,
    required this.onExport,
    required this.onPreferences,
  });

  final GearLabController controller;
  final bool compact;
  final VoidCallback onImport;
  final ValueChanged<ExportScope?> onExport;
  final VoidCallback onPreferences;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final double width = MediaQuery.sizeOf(context).width;
    final bool showNote = width >= 960;
    final bool showMenus = !compact;
    return Container(
      height: compact ? GlSize.topBarCompact : GlSize.topBar,
      padding: EdgeInsets.symmetric(horizontal: compact ? GlSpace.md : GlSpace.xl),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(bottom: BorderSide(color: p.line)),
      ),
      child: Row(
        children: <Widget>[
          _Brand(compact: compact),
          if (showNote) ...<Widget>[
            const SizedBox(width: GlSpace.xl),
            Expanded(
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.lock_outline, size: 13, color: p.ink3),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        l10n.localOnlyNote,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GlType.caption.copyWith(color: p.ink3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else
            const Spacer(),
          if (showMenus) ...<Widget>[
            _ThemeMenu(controller: controller),
            const SizedBox(width: 2),
            _LanguageMenu(controller: controller),
            const SizedBox(width: 2),
            GlIconButton(
              icon: Icons.tune,
              tooltip: l10n.preferences,
              onPressed: onPreferences,
            ),
            const SizedBox(width: GlSpace.sm),
          ] else
            GlIconButton(
              icon: Icons.more_horiz,
              tooltip: l10n.preferences,
              onPressed: onPreferences,
            ),
          if (compact)
            GlIconButton(
              icon: Icons.add_photo_alternate_outlined,
              tooltip: l10n.importPhotos,
              onPressed: onImport,
            )
          else ...<Widget>[
            GlButton(
              label: l10n.importPhotos,
              icon: Icons.add_photo_alternate_outlined,
              onPressed: onImport,
            ),
            const SizedBox(width: GlSpace.sm),
            GlButton(
              label: l10n.exportWork,
              icon: Icons.download_outlined,
              onPressed: controller.photos.isEmpty ? null : () => onExport(null),
            ),
          ],
        ],
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final double iconSize = compact ? 24 : 28;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(GlRadius.sm),
          child: Image.asset(
            'assets/app_icon.png',
            width: iconSize,
            height: iconSize,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: GlSpace.sm),
        Text(
          'GEARLAB',
          style: GlType.wordmark.copyWith(
            color: p.ink,
            fontSize: compact ? 13 : 15,
          ),
        ),
        if (!compact) ...<Widget>[
          const SizedBox(width: GlSpace.md),
          Container(width: 1, height: 13, color: p.line),
          const SizedBox(width: GlSpace.md),
          Text(
            l10n.brandSubtitle,
            style: GlType.caption.copyWith(color: p.ink3),
          ),
        ],
      ],
    );
  }
}

class _ThemeMenu extends StatelessWidget {
  const _ThemeMenu({required this.controller});

  final GearLabController controller;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return PopupMenuButton<GlThemePreference>(
      tooltip: l10n.theme,
      padding: EdgeInsets.zero,
      onSelected: controller.setThemePreference,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<GlThemePreference>>[
        CheckedPopupMenuItem<GlThemePreference>(
          value: GlThemePreference.system,
          checked: controller.preferences.value.theme == GlThemePreference.system,
          child: Text(l10n.themeSystem),
        ),
        CheckedPopupMenuItem<GlThemePreference>(
          value: GlThemePreference.light,
          checked: controller.preferences.value.theme == GlThemePreference.light,
          child: Text(l10n.themeLight),
        ),
        CheckedPopupMenuItem<GlThemePreference>(
          value: GlThemePreference.dark,
          checked: controller.preferences.value.theme == GlThemePreference.dark,
          child: Text(l10n.themeDark),
        ),
      ],
      child: SizedBox(
        width: 32,
        height: 32,
        child: Icon(
          dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
          size: 18,
          color: p.ink2,
        ),
      ),
    );
  }
}

class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu({required this.controller});

  final GearLabController controller;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final String? code = controller.preferences.value.localeCode;
    return PopupMenuButton<String>(
      tooltip: l10n.language,
      padding: EdgeInsets.zero,
      onSelected: (String value) {
        controller.setLocaleCode(value == 'system' ? null : value);
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        CheckedPopupMenuItem<String>(
          value: 'system',
          checked: code == null,
          child: Text(l10n.languageSystem),
        ),
        CheckedPopupMenuItem<String>(
          value: 'zh',
          checked: code == 'zh',
          child: Text(l10n.languageZh),
        ),
        CheckedPopupMenuItem<String>(
          value: 'en',
          checked: code == 'en',
          child: Text(l10n.languageEn),
        ),
      ],
      child: SizedBox(
        width: 32,
        height: 32,
        child: Icon(Icons.translate, size: 18, color: p.ink2),
      ),
    );
  }
}

class _DesktopLayout extends StatelessWidget {
  const _DesktopLayout({
    required this.controller,
    required this.titleController,
    required this.subtitleController,
    required this.titleFocus,
    required this.subtitleFocus,
    required this.wmCustomController,
    required this.wmCustomFocus,
    required this.collageHeaderController,
    required this.collageHeaderFocus,
    required this.medium,
    required this.onImport,
    required this.onExport,
    required this.onReset,
    required this.onClear,
    required this.onPreferences,
  });

  final GearLabController controller;
  final TextEditingController titleController;
  final TextEditingController subtitleController;
  final FocusNode titleFocus;
  final FocusNode subtitleFocus;
  final TextEditingController wmCustomController;
  final FocusNode wmCustomFocus;
  final TextEditingController collageHeaderController;
  final FocusNode collageHeaderFocus;
  final bool medium;
  final VoidCallback onImport;
  final ValueChanged<ExportScope?> onExport;
  final VoidCallback onReset;
  final VoidCallback onClear;
  final VoidCallback onPreferences;

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final double libraryWidth = width >= 1440 ? GlSize.libraryLarge : GlSize.library;
    final double inspectorWidth = width >= 1440
        ? GlSize.inspectorLarge
        : (medium ? GlSize.inspectorMedium : GlSize.inspector);
    Widget inspector() => _InspectorPane(
      controller: controller,
      titleController: titleController,
      subtitleController: subtitleController,
      titleFocus: titleFocus,
      subtitleFocus: subtitleFocus,
      wmCustomController: wmCustomController,
      wmCustomFocus: wmCustomFocus,
      collageHeaderController: collageHeaderController,
      collageHeaderFocus: collageHeaderFocus,
      onReset: onReset,
      onExport: onExport,
      onPreferences: onPreferences,
    );
    if (medium) {
      return Row(
        children: <Widget>[
          Expanded(
            child: Column(
              children: <Widget>[
                _PhotoStripHeader(
                  controller: controller,
                  onImport: onImport,
                  onClear: onClear,
                ),
                _PhotoStrip(controller: controller),
                Expanded(child: _StagePane(controller: controller)),
              ],
            ),
          ),
          SizedBox(width: inspectorWidth, child: inspector()),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          width: libraryWidth,
          child: _LibraryPane(
            controller: controller,
            onImport: onImport,
            onClear: onClear,
          ),
        ),
        Expanded(child: _StagePane(controller: controller)),
        SizedBox(width: inspectorWidth, child: inspector()),
      ],
    );
  }
}

class _ModeSwitcher extends StatelessWidget {
  const _ModeSwitcher({required this.controller, this.compact = false});

  final GearLabController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return GlSegmentedControl<ComposeMode>(
      value: controller.currentStyle.mode,
      onChanged: controller.setComposeMode,
      options: <GlSegmentedOption<ComposeMode>>[
        GlSegmentedOption<ComposeMode>(
          value: ComposeMode.camera,
          label: l10n.modeCameraShort,
          icon: compact ? null : Icons.photo_camera_outlined,
        ),
        GlSegmentedOption<ComposeMode>(
          value: ComposeMode.watermark,
          label: l10n.modeWatermarkShort,
          icon: compact ? null : Icons.branding_watermark_outlined,
        ),
        GlSegmentedOption<ComposeMode>(
          value: ComposeMode.collage,
          label: l10n.modeCollage,
          icon: compact ? null : Icons.grid_view_outlined,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Android Scheme 2: Full-bleed preview + collapsible tool sheet + bottom dock
// ---------------------------------------------------------------------------

enum _AndroidMenuAction { preferences, toggleSync, reset }

class _AndroidScheme2Shell extends StatelessWidget {
  const _AndroidScheme2Shell({
    required this.controller,
    required this.titleController,
    required this.subtitleController,
    required this.titleFocus,
    required this.subtitleFocus,
    required this.wmCustomController,
    required this.wmCustomFocus,
    required this.collageHeaderController,
    required this.collageHeaderFocus,
    required this.activeSheet,
    required this.onToggleSheet,
    required this.onCollapseSheet,
    required this.onImport,
    required this.onExport,
    required this.onReset,
    required this.onClear,
    required this.onPreferences,
  });

  final GearLabController controller;
  final TextEditingController titleController;
  final TextEditingController subtitleController;
  final FocusNode titleFocus;
  final FocusNode subtitleFocus;
  final TextEditingController wmCustomController;
  final FocusNode wmCustomFocus;
  final TextEditingController collageHeaderController;
  final FocusNode collageHeaderFocus;
  final int? activeSheet;
  final ValueChanged<int> onToggleSheet;
  final VoidCallback onCollapseSheet;
  final VoidCallback onImport;
  final ValueChanged<ExportScope?> onExport;
  final VoidCallback onReset;
  final VoidCallback onClear;
  final VoidCallback onPreferences;

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.sizeOf(context).height;
    final bool compactCollagePhotoStrip =
        activeSheet != null &&
        activeSheet! < 0 &&
        controller.currentStyle.mode == ComposeMode.collage;
    final double sheetHeight = compactCollagePhotoStrip
        ? 204.0
        : (screenHeight * 0.48).clamp(260.0, 440.0);
    return Column(
      children: <Widget>[
        _AndroidTopBar(
          controller: controller,
          onExport: onExport,
          onReset: onReset,
          onPreferences: onPreferences,
        ),
        Expanded(
          child: _StagePane(
            controller: controller,
            compact: true,
            minimalChrome: true,
          ),
        ),
        if (activeSheet != null)
          SizedBox(
            height: sheetHeight,
            child: _AndroidBottomSheet(
              controller: controller,
              sheetIndex: activeSheet!,
              titleController: titleController,
              subtitleController: subtitleController,
              titleFocus: titleFocus,
              subtitleFocus: subtitleFocus,
              wmCustomController: wmCustomController,
              wmCustomFocus: wmCustomFocus,
              collageHeaderController: collageHeaderController,
              collageHeaderFocus: collageHeaderFocus,
              onImport: onImport,
              onClear: onClear,
              onReset: onReset,
              onCollapse: onCollapseSheet,
            ),
          ),
        _AndroidDock(
          controller: controller,
          activeSheet: activeSheet,
          onTapItem: onToggleSheet,
        ),
      ],
    );
  }
}

class _AndroidTopBar extends StatelessWidget {
  const _AndroidTopBar({
    required this.controller,
    required this.onExport,
    required this.onReset,
    required this.onPreferences,
  });

  final GearLabController controller;
  final ValueChanged<ExportScope?> onExport;
  final VoidCallback onReset;
  final VoidCallback onPreferences;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool isCollage = controller.currentStyle.mode == ComposeMode.collage;
    final bool canExport = controller.photos.isNotEmpty;
    return Container(
      padding: EdgeInsets.fromLTRB(
        GlSpace.md,
        MediaQuery.paddingOf(context).top + 6,
        GlSpace.md,
        6,
      ),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(bottom: BorderSide(color: p.line)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _ModeSwitcher(controller: controller, compact: true),
          ),
          const SizedBox(width: 6),
          PopupMenuButton<_AndroidMenuAction>(
            tooltip: l10n.preferences,
            padding: EdgeInsets.zero,
            onSelected: (_AndroidMenuAction action) {
              switch (action) {
                case _AndroidMenuAction.preferences:
                  onPreferences();
                case _AndroidMenuAction.toggleSync:
                  controller.setSyncAll(!controller.syncAll);
                case _AndroidMenuAction.reset:
                  onReset();
              }
            },
            itemBuilder: (BuildContext context) =>
                <PopupMenuEntry<_AndroidMenuAction>>[
                  CheckedPopupMenuItem<_AndroidMenuAction>(
                    value: _AndroidMenuAction.toggleSync,
                    checked: controller.syncAll,
                    child: Text(l10n.syncAll),
                  ),
                  PopupMenuItem<_AndroidMenuAction>(
                    value: _AndroidMenuAction.reset,
                    child: Text(l10n.reset),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem<_AndroidMenuAction>(
                    value: _AndroidMenuAction.preferences,
                    child: Text(l10n.preferences),
                  ),
                ],
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: p.raised,
                borderRadius: BorderRadius.circular(GlRadius.sm),
                border: Border.all(color: p.line),
              ),
              child: Icon(Icons.more_horiz, size: 18, color: p.ink2),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            height: 32,
            child: FilledButton(
              onPressed: canExport ? () => onExport(null) : null,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                isCollage ? l10n.collageExport : l10n.exportWork,
                style: GlType.button.copyWith(
                  fontSize: 12,
                  color: canExport ? p.onAccent : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AndroidBottomSheet extends StatelessWidget {
  const _AndroidBottomSheet({
    required this.controller,
    required this.sheetIndex,
    required this.titleController,
    required this.subtitleController,
    required this.titleFocus,
    required this.subtitleFocus,
    required this.wmCustomController,
    required this.wmCustomFocus,
    required this.collageHeaderController,
    required this.collageHeaderFocus,
    required this.onImport,
    required this.onClear,
    required this.onReset,
    required this.onCollapse,
  });

  final GearLabController controller;
  final int sheetIndex;
  final TextEditingController titleController;
  final TextEditingController subtitleController;
  final FocusNode titleFocus;
  final FocusNode subtitleFocus;
  final TextEditingController wmCustomController;
  final FocusNode wmCustomFocus;
  final TextEditingController collageHeaderController;
  final FocusNode collageHeaderFocus;
  final VoidCallback onImport;
  final VoidCallback onClear;
  final VoidCallback onReset;
  final VoidCallback onCollapse;

  String _sheetTitle(AppLocalizations l10n, ComposeMode mode) {
    if (sheetIndex < 0) return l10n.library;
    switch (mode) {
      case ComposeMode.camera:
        return switch (sheetIndex) {
          0 => l10n.sectionCamera,
          1 => l10n.sectionText,
          2 => l10n.sectionLayout,
          3 => l10n.sectionBackground,
          _ => l10n.sectionScreen,
        };
      case ComposeMode.watermark:
        return switch (sheetIndex) {
          0 => l10n.watermarkSectionText,
          1 => l10n.watermarkSectionBackdrop,
          _ => l10n.watermarkSectionFrame,
        };
      case ComposeMode.collage:
        return switch (sheetIndex) {
          0 => l10n.collageSectionTemplate,
          1 => l10n.collageSectionLayout,
          _ => l10n.collageSectionStyle,
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final ComposeMode mode = controller.currentStyle.mode;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(GlRadius.lg),
        ),
        border: Border(top: BorderSide(color: p.lineStrong)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: p.shadow,
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          const SizedBox(height: 6),
          Container(
            width: 32,
            height: 3.5,
            decoration: BoxDecoration(
              color: p.lineStrong,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: GlSpace.md),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.line)),
            ),
            child: Row(
              children: <Widget>[
                Text(
                  _sheetTitle(l10n, mode),
                  style: GlType.section.copyWith(color: p.ink),
                ),
                const Spacer(),
                if (sheetIndex >= 0 && mode != ComposeMode.collage) ...<Widget>[
                  InkWell(
                    onTap: () => controller.setSyncAll(!controller.syncAll),
                    borderRadius: BorderRadius.circular(GlRadius.sm),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: controller.syncAll ? p.accentSoft : p.raised,
                        borderRadius: BorderRadius.circular(GlRadius.sm),
                        border: Border.all(
                          color: controller.syncAll ? p.accent : p.line,
                        ),
                      ),
                      child: Text(
                        l10n.syncAll,
                        style: GlType.caption.copyWith(
                          color: controller.syncAll ? p.accentText : p.ink3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: onReset,
                    tooltip: l10n.reset,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 28,
                    ),
                    icon: Icon(Icons.restart_alt, size: 16, color: p.ink2),
                  ),
                ],
                const SizedBox(width: 2),
                TextButton(
                  onPressed: onCollapse,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 28),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    foregroundColor: p.ink2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        l10n.dockCollapse,
                        style: GlType.caption.copyWith(color: p.ink2),
                      ),
                      const SizedBox(width: 2),
                      Icon(Icons.keyboard_arrow_down, size: 15, color: p.ink3),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: sheetIndex < 0
                ? _AndroidPhotoSheet(
                    controller: controller,
                    onImport: onImport,
                    onClear: onClear,
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: GlSpace.lg),
                    child: switch (mode) {
                      ComposeMode.watermark => WatermarkSectionContent(
                        index: sheetIndex,
                        controller: controller,
                        customController: wmCustomController,
                        customFocus: wmCustomFocus,
                        compact: true,
                      ),
                      ComposeMode.collage => CollageSectionContent(
                        index: sheetIndex,
                        controller: controller,
                        headerController: collageHeaderController,
                        headerFocus: collageHeaderFocus,
                        compact: true,
                      ),
                      ComposeMode.camera => _SectionContent(
                        index: sheetIndex,
                        controller: controller,
                        titleController: titleController,
                        subtitleController: subtitleController,
                        titleFocus: titleFocus,
                        subtitleFocus: subtitleFocus,
                        compact: true,
                      ),
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _AndroidPhotoSheet extends StatelessWidget {
  const _AndroidPhotoSheet({
    required this.controller,
    required this.onImport,
    required this.onClear,
  });

  final GearLabController controller;
  final VoidCallback onImport;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool isCollage = controller.currentStyle.mode == ComposeMode.collage;
    final List<PhotoItem> activeCollage = controller.collagePhotos;

    if (isCollage) {
      return Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(GlSpace.md, 6, GlSpace.md, 4),
            child: Row(
              children: <Widget>[
                Icon(Icons.drag_indicator, size: 14, color: p.ink3),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    l10n.collageDragHint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GlType.caption.copyWith(color: p.ink3),
                  ),
                ),
                if (controller.photos.isNotEmpty) ...<Widget>[
                  GlButton(
                    label: l10n.clearPhotos,
                    onPressed: onClear,
                  ),
                  const SizedBox(width: 6),
                ],
                GlButton(
                  label: l10n.importPhotos,
                  icon: Icons.add,
                  variant: GlButtonVariant.primary,
                  onPressed: onImport,
                ),
              ],
            ),
          ),
          Expanded(
            child: controller.photos.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: GlSpace.lg,
                      ),
                      child: Text(
                        l10n.emptyLibraryBody,
                        textAlign: TextAlign.center,
                        style: GlType.caption.copyWith(color: p.ink3),
                      ),
                    ),
                  )
                : ReorderableListView.builder(
                    scrollDirection: Axis.horizontal,
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.fromLTRB(
                      GlSpace.md,
                      4,
                      GlSpace.md,
                      10,
                    ),
                    itemCount: controller.photos.length,
                    onReorderItem: controller.reorderPhoto,
                    proxyDecorator:
                        (
                          Widget child,
                          int index,
                          Animation<double> animation,
                        ) {
                          return Material(
                            color: Colors.transparent,
                            elevation: 6,
                            shadowColor: p.shadow,
                            borderRadius: BorderRadius.circular(GlRadius.md),
                            child: child,
                          );
                        },
                    itemBuilder: (BuildContext context, int index) {
                      final PhotoItem photo = controller.photos[index];
                      final int orderPos = activeCollage.indexOf(photo);
                      return _CollageFilmstripCard(
                        key: ValueKey<PhotoItem>(photo),
                        index: index,
                        photo: photo,
                        orderNumber: orderPos >= 0 ? orderPos + 1 : null,
                        onToggle: () => controller.toggleCollagePhoto(index),
                        onRemove: () => controller.removePhoto(index),
                      );
                    },
                  ),
          ),
        ],
      );
    }

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            GlSpace.md,
            GlSpace.sm,
            GlSpace.md,
            GlSpace.sm,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: GlButton(
                  label: l10n.importPhotos,
                  icon: Icons.add_photo_alternate_outlined,
                  variant: GlButtonVariant.primary,
                  onPressed: onImport,
                ),
              ),
              if (controller.photos.isNotEmpty) ...<Widget>[
                const SizedBox(width: GlSpace.sm),
                GlButton(
                  label: l10n.clearPhotos,
                  icon: Icons.delete_sweep_outlined,
                  onPressed: onClear,
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: controller.photos.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(GlSpace.lg),
                    child: Text(
                      l10n.emptyLibraryBody,
                      textAlign: TextAlign.center,
                      style: GlType.caption.copyWith(color: p.ink3),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: GlSpace.md),
                  itemCount: controller.photos.length,
                  itemBuilder: (BuildContext context, int index) {
                    final PhotoItem photo = controller.photos[index];
                    final CameraTemplate tpl = CameraCatalog.find(
                      photo.style.cameraId,
                    );
                    return GlPhotoRow(
                      index: index,
                      name: photo.name,
                      meta: l10n.photoMeta(
                        tpl.model,
                        photo.image.height,
                        photo.image.width,
                      ),
                      thumbnail: RawImage(
                        image: photo.image,
                        fit: BoxFit.cover,
                      ),
                      selected: index == controller.selectedIndex,
                      onTap: () => controller.selectPhoto(index),
                      onRemove: () => controller.removePhoto(index),
                      removeTooltip: l10n.deletePhoto,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _AndroidDock extends StatelessWidget {
  const _AndroidDock({
    required this.controller,
    required this.activeSheet,
    required this.onTapItem,
  });

  final GearLabController controller;
  final int? activeSheet;
  final ValueChanged<int> onTapItem;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final ComposeMode mode = controller.currentStyle.mode;
    final bool hasScreen = controller.template.hasScreen;
    final List<({int index, IconData icon, String label, String? badge})> items =
        <({int index, IconData icon, String label, String? badge})>[
          (
            index: -1,
            icon: Icons.photo_library_outlined,
            label: l10n.dockPhotos,
            badge: controller.photos.isEmpty
                ? null
                : '${controller.photos.length}',
          ),
          ...switch (mode) {
            ComposeMode.camera => <({int index, IconData icon, String label, String? badge})>[
              (index: 0, icon: Icons.photo_camera_outlined, label: l10n.tabCamera, badge: null),
              (index: 1, icon: Icons.title, label: l10n.tabText, badge: null),
              (index: 2, icon: Icons.aspect_ratio, label: l10n.tabLayout, badge: null),
              (index: 3, icon: Icons.palette_outlined, label: l10n.tabBackground, badge: null),
              if (hasScreen)
                (index: 4, icon: Icons.monitor_outlined, label: l10n.tabScreen, badge: null),
            ],
            ComposeMode.watermark => <({int index, IconData icon, String label, String? badge})>[
              (index: 0, icon: Icons.text_fields, label: l10n.watermarkTabText, badge: null),
              (index: 1, icon: Icons.blur_on, label: l10n.watermarkTabBackdrop, badge: null),
              (index: 2, icon: Icons.crop_free, label: l10n.watermarkTabFrame, badge: null),
            ],
            ComposeMode.collage => <({int index, IconData icon, String label, String? badge})>[
              (index: 0, icon: Icons.grid_view_outlined, label: l10n.collageTabTemplate, badge: null),
              (index: 1, icon: Icons.space_dashboard_outlined, label: l10n.collageTabLayout, badge: null),
              (index: 2, icon: Icons.palette_outlined, label: l10n.collageTabStyle, badge: null),
            ],
          },
        ];

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: SizedBox(
        height: 56,
        child: Row(
          children: items.map((({int index, IconData icon, String label, String? badge}) item) {
            final bool selected = activeSheet == item.index;
            return Expanded(
              child: InkWell(
                onTap: () => onTapItem(item.index),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Icon(
                          item.icon,
                          size: 20,
                          color: selected ? p.accent : p.ink2,
                        ),
                        if (item.badge != null)
                          Positioned(
                            right: -9,
                            top: -5,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: selected ? p.accent : p.ink2,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                item.badge!,
                                style: GlType.micro.copyWith(
                                  fontSize: 9,
                                  color: p.onAccent,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.caption.copyWith(
                        fontSize: 10.5,
                        color: selected ? p.accentText : p.ink2,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(growable: false),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Panes
// ---------------------------------------------------------------------------

class _LibraryPane extends StatelessWidget {
  const _LibraryPane({
    required this.controller,
    required this.onImport,
    required this.onClear,
  });

  final GearLabController controller;
  final VoidCallback onImport;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool isCollage = controller.currentStyle.mode == ComposeMode.collage;
    final List<PhotoItem> activeCollage = controller.collagePhotos;
    return GlPane(
      header: GlPaneHeader(
        title: l10n.library,
        meta: isCollage
            ? l10n.collageSelectedCount(activeCollage.length)
            : (controller.photos.length == 1
                  ? l10n.allPhotosOne
                  : l10n.allPhotos(controller.photos.length)),
        actions: <Widget>[
          GlIconButton(
            icon: Icons.delete_sweep_outlined,
            tooltip: l10n.clearPhotos,
            size: 16,
            onPressed: controller.photos.isEmpty ? null : onClear,
          ),
          GlIconButton(
            icon: Icons.add,
            tooltip: l10n.importPhotos,
            size: 16,
            onPressed: onImport,
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          Expanded(
            child: controller.photos.isEmpty
                ? GlEmptyState(
                    icon: Icons.photo_library_outlined,
                    title: l10n.emptyLibraryTitle,
                    message: l10n.emptyLibraryBody,
                    action: GlButton(
                      label: l10n.importPhotos,
                      icon: Icons.add_photo_alternate_outlined,
                      onPressed: onImport,
                    ),
                  )
                : isCollage
                ? ReorderableListView.builder(
                    padding: EdgeInsets.zero,
                    buildDefaultDragHandles: false,
                    itemCount: controller.photos.length,
                    onReorderItem: controller.reorderPhoto,
                    proxyDecorator:
                        (
                          Widget child,
                          int index,
                          Animation<double> animation,
                        ) {
                          return Material(
                            color: p.raised,
                            elevation: 6,
                            shadowColor: p.shadow,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(GlRadius.sm),
                              side: BorderSide(color: p.accent, width: 1.2),
                            ),
                            child: child,
                          );
                        },
                    itemBuilder: (BuildContext context, int index) {
                      final PhotoItem photo = controller.photos[index];
                      final int orderPos = activeCollage.indexOf(photo);
                      return _CollagePhotoRow(
                        key: ValueKey<PhotoItem>(photo),
                        index: index,
                        photo: photo,
                        orderNumber: orderPos >= 0 ? orderPos + 1 : null,
                        onToggle: () => controller.toggleCollagePhoto(index),
                        onRemove: () => controller.removePhoto(index),
                      );
                    },
                  )
                : ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: controller.photos.length,
                    itemBuilder: (BuildContext context, int index) {
                      final PhotoItem photo = controller.photos[index];
                      final CameraTemplate tpl = CameraCatalog.find(
                        photo.style.cameraId,
                      );
                      final String modelLabel;
                      if (photo.style.mode == ComposeMode.watermark) {
                        final List<String> lines = resolveWatermarkTextLines(
                          settings: photo.style.watermark,
                          exif: photo.exif,
                          fallbackTemplate: tpl,
                        );
                        modelLabel = lines.isNotEmpty ? lines.first : tpl.model;
                      } else {
                        modelLabel = tpl.model;
                      }
                      return GlPhotoRow(
                        index: index,
                        name: photo.name,
                        meta: l10n.photoMeta(
                          modelLabel,
                          photo.image.height,
                          photo.image.width,
                        ),
                        thumbnail: RawImage(
                          image: photo.image,
                          fit: BoxFit.cover,
                        ),
                        selected: index == controller.selectedIndex,
                        onTap: () => controller.selectPhoto(index),
                        onRemove: () => controller.removePhoto(index),
                        removeTooltip: l10n.deletePhoto,
                      );
                    },
                  ),
          ),
          if (controller.platform.supportsDrop)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: GlSpace.lg,
                vertical: GlSpace.sm,
              ),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: p.lineSoft)),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.file_download_outlined, size: 13, color: p.ink3),
                  const SizedBox(width: 5),
                  Text(
                    l10n.dropHint,
                    style: GlType.caption.copyWith(color: p.ink3),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CollagePhotoRow extends StatelessWidget {
  const _CollagePhotoRow({
    super.key,
    required this.index,
    required this.photo,
    required this.orderNumber,
    required this.onToggle,
    required this.onRemove,
  });

  final int index;
  final PhotoItem photo;
  final int? orderNumber;
  final VoidCallback onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool active = orderNumber != null;
    return ReorderableDragStartListener(
      index: index,
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 8, GlSpace.sm, 8),
          decoration: BoxDecoration(
            color: active
                ? p.accentSoft.withValues(alpha: 0.45)
                : Colors.transparent,
            border: Border(bottom: BorderSide(color: p.lineSoft)),
          ),
          child: Row(
            children: <Widget>[
              Tooltip(
                message: l10n.collageDragHint,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Icon(
                    Icons.drag_indicator,
                    size: 16,
                    color: p.lineStrong,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onToggle,
                child: Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? p.accent : p.raised,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: active ? p.accent : p.lineStrong,
                    ),
                  ),
                  child: Text(
                    active ? '$orderNumber' : '',
                    style: GlType.numeric.copyWith(
                      fontSize: 10.5,
                      color: p.onAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(GlRadius.sm),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: RawImage(image: photo.image, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      photo.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.label.copyWith(
                        color: active ? p.ink : p.ink3,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${photo.image.width} × ${photo.image.height}',
                      style: GlType.numeric.copyWith(
                        fontSize: 10.5,
                        color: p.ink3,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onRemove,
                tooltip: l10n.deletePhoto,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                icon: Icon(Icons.close, size: 14, color: p.ink3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CollageFilmstripCard extends StatelessWidget {
  const _CollageFilmstripCard({
    super.key,
    required this.index,
    required this.photo,
    required this.orderNumber,
    required this.onToggle,
    required this.onRemove,
  });

  final int index;
  final PhotoItem photo;
  final int? orderNumber;
  final VoidCallback onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool active = orderNumber != null;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Opacity(
        opacity: active ? 1.0 : 0.56,
        child: Container(
          width: 86,
          decoration: BoxDecoration(
            color: p.raised,
            borderRadius: BorderRadius.circular(GlRadius.md),
            border: Border.all(
              color: active ? p.accent : p.line,
              width: active ? 1.5 : 1.0,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: ReorderableDelayedDragStartListener(
                  index: index,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      RawImage(image: photo.image, fit: BoxFit.cover),
                      Positioned(
                        top: 5,
                        left: 5,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onToggle,
                          child: Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: active ? p.accent : p.raised,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: active ? p.accent : p.lineStrong,
                                width: 1.5,
                              ),
                              boxShadow: const <BoxShadow>[
                                BoxShadow(
                                  color: Color(0x4D000000),
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Text(
                              active ? '$orderNumber' : '',
                              style: GlType.numeric.copyWith(
                                fontSize: 10.5,
                                color: p.onAccent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 5,
                        right: 5,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onRemove,
                          child: Container(
                            width: 20,
                            height: 20,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: Color(0x8C171411),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ReorderableDragStartListener(
                index: index,
                child: Container(
                  height: 22,
                  color: p.raised,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.drag_handle,
                    size: 14,
                    color: p.lineStrong,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _LibraryAction { removeCurrent, clearAll }

class _PhotoStripHeader extends StatelessWidget {
  const _PhotoStripHeader({
    required this.controller,
    required this.onImport,
    this.onClear,
  });

  final GearLabController controller;
  final VoidCallback onImport;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    return Container(
      height: 38,
      padding: const EdgeInsets.only(left: GlSpace.lg, right: GlSpace.sm),
      color: p.surface,
      child: Row(
        children: <Widget>[
          Text(
            l10n.library,
            style: GlType.section.copyWith(color: p.ink),
          ),
          const SizedBox(width: 6),
          Text(
            controller.photos.length.toString().padLeft(2, '0'),
            style: GlType.numeric.copyWith(color: p.ink3),
          ),
          const Spacer(),
          if (controller.photos.isNotEmpty)
            PopupMenuButton<_LibraryAction>(
              tooltip: l10n.deletePhoto,
              padding: EdgeInsets.zero,
              onSelected: (_LibraryAction action) {
                switch (action) {
                  case _LibraryAction.removeCurrent:
                    if (controller.selectedPhoto != null) {
                      controller.removePhoto(controller.selectedIndex);
                    }
                  case _LibraryAction.clearAll:
                    onClear?.call();
                }
              },
              itemBuilder: (BuildContext context) =>
                  <PopupMenuEntry<_LibraryAction>>[
                    PopupMenuItem<_LibraryAction>(
                      value: _LibraryAction.removeCurrent,
                      enabled: controller.selectedPhoto != null,
                      child: Text(l10n.deletePhoto),
                    ),
                    if (onClear != null)
                      PopupMenuItem<_LibraryAction>(
                        value: _LibraryAction.clearAll,
                        child: Text(l10n.clearPhotos),
                      ),
                  ],
              child: SizedBox(
                width: 32,
                height: 32,
                child: Icon(
                  Icons.delete_outline,
                  size: 16,
                  color: controller.photos.isEmpty ? p.ink3 : p.ink2,
                ),
              ),
            ),
          GlIconButton(
            icon: Icons.add,
            tooltip: l10n.importPhotos,
            size: 16,
            onPressed: onImport,
          ),
        ],
      ),
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({required this.controller});

  final GearLabController controller;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    if (controller.photos.isEmpty) {
      return Container(
        height: 70,
        color: p.surface,
        padding: const EdgeInsets.symmetric(horizontal: GlSpace.lg),
        alignment: Alignment.centerLeft,
        child: Text(
          AppLocalizations.of(context).emptyLibraryBody,
          style: GlType.caption.copyWith(color: p.ink3),
        ),
      );
    }
    return Container(
      height: 70,
      color: p.surface,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: GlSpace.lg, vertical: 6),
        scrollDirection: Axis.horizontal,
        itemCount: controller.photos.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(width: GlSpace.sm),
        itemBuilder: (BuildContext context, int index) {
          final PhotoItem photo = controller.photos[index];
          return GlPhotoStripCard(
            index: index,
            thumbnail: RawImage(image: photo.image, fit: BoxFit.cover),
            selected: index == controller.selectedIndex,
            onTap: () => controller.selectPhoto(index),
            label: photo.name,
          );
        },
      ),
    );
  }
}

class _StagePane extends StatelessWidget {
  const _StagePane({
    required this.controller,
    this.compact = false,
    this.minimalChrome = false,
  });

  final GearLabController controller;
  final bool compact;
  final bool minimalChrome;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final PhotoItem? photo = controller.selectedPhoto;
    final ComposeMode mode = controller.currentStyle.mode;
    final bool isCollage = mode == ComposeMode.collage;
    final String dimensions = photo == null
        ? '—'
        : '${photo.image.width} × ${photo.image.height}';
    final Widget stageBody = photo == null
        ? GlEmptyState(
            icon: Icons.camera_outlined,
            title: l10n.emptyStageTitle,
            message: l10n.emptyStageBody,
            action: GlButton(
              label: l10n.importPhotos,
              icon: Icons.add_photo_alternate_outlined,
              variant: GlButtonVariant.primary,
              onPressed: _importFromStage(context),
            ),
          )
        : _PosterStage(
            controller: controller,
            compact: compact,
            minimalChrome: minimalChrome,
          );

    if (minimalChrome) {
      return Container(
        color: p.canvas,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            stageBody,
            if (photo != null)
              Positioned(
                left: 10,
                top: 8,
                child: _StageBadge(
                  label: isCollage
                      ? l10n.collageSelectedCount(
                          controller.collagePhotos.length,
                        )
                      : l10n.currentOf(
                          controller.selectedIndex + 1,
                          controller.photos.length,
                        ),
                ),
              ),
            if (photo != null && !isCollage)
              Positioned(
                right: 10,
                top: 8,
                child: _StageBadge(label: dimensions),
              ),
          ],
        ),
      );
    }

    return Container(
      color: p.canvas,
      child: Column(
        children: <Widget>[
          Container(
            height: compact ? 38 : 44,
            padding: const EdgeInsets.symmetric(horizontal: GlSpace.lg),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: p.line),
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(width: 5, height: 5, color: p.accent),
                const SizedBox(width: 6),
                Text(
                  l10n.preview,
                  style: GlType.section.copyWith(color: p.ink),
                ),
                const Spacer(),
                Text(
                  isCollage
                      ? l10n.collageSelectedCount(
                          controller.collagePhotos.length,
                        )
                      : dimensions,
                  style: GlType.numeric.copyWith(color: p.ink2),
                ),
              ],
            ),
          ),
          Expanded(child: stageBody),
          if (photo != null)
            Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: GlSpace.lg),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: p.lineSoft)),
              ),
              child: Row(
                children: <Widget>[
                  Text(
                    isCollage
                        ? l10n.collageSelectedCount(
                            controller.collagePhotos.length,
                          )
                        : l10n.currentOf(
                            controller.selectedIndex + 1,
                            controller.photos.length,
                          ),
                    style: GlType.numeric.copyWith(color: p.ink2),
                  ),
                  const SizedBox(width: GlSpace.md),
                  if (!compact)
                    Expanded(
                      child: Text(
                        isCollage ? '' : photo.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GlType.caption.copyWith(color: p.ink3),
                      ),
                    )
                  else
                    const Spacer(),
                  if (!compact) ...<Widget>[
                    Text(
                      switch (mode) {
                        ComposeMode.camera => l10n.stageFooterSplit,
                        ComposeMode.watermark => l10n.stageFooterWatermark,
                        ComposeMode.collage => l10n.stageFooterCollage,
                      },
                      style: GlType.caption.copyWith(color: p.ink3),
                    ),
                    const SizedBox(width: GlSpace.md),
                    Text(
                      l10n.stageFooterFormat,
                      style: GlType.numeric.copyWith(color: p.ink3),
                    ),
                    const SizedBox(width: GlSpace.md),
                    Text(
                      l10n.stageFooterWidth(2160),
                      style: GlType.numeric.copyWith(color: p.ink3),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  VoidCallback _importFromStage(BuildContext context) {
    final _EditorPageState? state =
        context.findAncestorStateOfType<_EditorPageState>();
    return state != null ? state._import : () {};
  }
}

class _StageBadge extends StatelessWidget {
  const _StageBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(GlRadius.sm),
          border: Border.all(color: p.line),
        ),
        child: Text(
          label,
          style: GlType.numeric.copyWith(fontSize: 10.5, color: p.ink2),
        ),
      ),
    );
  }
}

class _PosterStage extends StatefulWidget {
  const _PosterStage({
    required this.controller,
    required this.compact,
    this.minimalChrome = false,
  });

  final GearLabController controller;
  final bool compact;
  final bool minimalChrome;

  @override
  State<_PosterStage> createState() => _PosterStageState();
}

class _PosterStageState extends State<_PosterStage> {
  bool _hover = false;

  void _step(int delta) {
    final int total = widget.controller.photos.length;
    if (total == 0) return;
    final int current = widget.controller.selectedIndex;
    final int next = (current + delta).clamp(0, total - 1);
    if (next == current) return;
    widget.controller.selectPhoto(next);
  }

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PhotoItem? photo = widget.controller.selectedPhoto;
    if (photo == null) return const SizedBox.shrink();
    final StyleSettings style = widget.controller.currentStyle;
    final ComposeMode mode = style.mode;
    final double aspect = photo.aspect;
    final bool touch = context.isTouchPlatform;
    final int index = widget.controller.selectedIndex;
    final int total = widget.controller.photos.length;
    final bool showArrows = total > 1 && mode != ComposeMode.collage;
    final List<PhotoItem> collageItems = mode == ComposeMode.collage
        ? widget.controller.collagePhotos
        : const <PhotoItem>[];
    final List<ui.Image> collageImages = mode == ComposeMode.collage
        ? collageItems.map((PhotoItem item) => item.image).toList(growable: false)
        : const <ui.Image>[];
    final double stageAspect;
    switch (mode) {
      case ComposeMode.watermark:
        final List<String> lines = resolveWatermarkTextLines(
          settings: style.watermark,
          exif: photo.exif,
          fallbackTemplate: widget.controller.template,
        );
        final WatermarkPlan plan = WatermarkPlan.compute(
          outputWidth: 1000.0,
          photoAspect: aspect,
          settings: style.watermark,
          lineCount: lines.length,
        );
        stageAspect = plan.aspect;
      case ComposeMode.collage:
        final List<double> aspects = collageItems
            .map((PhotoItem item) => item.aspect)
            .toList(growable: false);
        final CollagePlan plan = CollagePlan.compute(
          outputWidth: 1000.0,
          photoAspects: aspects,
          settings: style.collage,
        );
        stageAspect = plan.aspect;
      case ComposeMode.camera:
        stageAspect = aspect / 2;
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wideStrip =
            mode == ComposeMode.collage && stageAspect > 2.4;
        final double horizontalMargin = wideStrip
            ? (widget.minimalChrome ? 16 : (widget.compact ? 24 : 48))
            : (widget.minimalChrome ? 24 : (widget.compact ? 56 : 120));
        final double verticalMargin = widget.minimalChrome
            ? 44
            : (widget.compact ? 32 : 74);
        final double maxWidth = math.max(80, constraints.maxWidth - horizontalMargin);
        final double maxHeight = math.max(120, constraints.maxHeight - verticalMargin);
        final double width = math.min(maxWidth, maxHeight * stageAspect);
        final double height = width / stageAspect;
        final Widget artwork = Center(
          child: RepaintBoundary(
            child: Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: p.shadow,
                    blurRadius: 28,
                    spreadRadius: -8,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: ValueListenableBuilder<int>(
                valueListenable: CameraCatalog.revision,
                builder: (BuildContext context, int _, Widget? child) {
                  final TextStyle defaultText = DefaultTextStyle.of(context).style;
                  return CustomPaint(
                    painter: switch (mode) {
                      ComposeMode.watermark => WatermarkPainter(
                        settings: style.watermark,
                        exif: photo.exif,
                        fallbackTemplate: widget.controller.template,
                        photo: photo.image,
                        fontFamily: defaultText.fontFamily,
                        fontFamilyFallback: defaultText.fontFamilyFallback,
                      ),
                      ComposeMode.collage => CollagePainter(
                        settings: style.collage,
                        photos: collageImages,
                        fontFamily: defaultText.fontFamily,
                        fontFamilyFallback: defaultText.fontFamilyFallback,
                      ),
                      ComposeMode.camera => PosterPainter(
                        style: style,
                        template: widget.controller.template,
                        photo: photo.image,
                        camera: CameraCatalog
                            .images[widget.controller.template.id],
                        fontFamily: defaultText.fontFamily,
                        fontFamilyFallback: defaultText.fontFamilyFallback,
                      ),
                    },
                  );
                },
              ),
            ),
          ),
        );
        return MouseRegion(
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: Stack(
            children: <Widget>[
              if (!widget.minimalChrome)
                Positioned.fill(
                  child: GlCropMarks(
                    color: p.lineStrong.withValues(alpha: 0.5),
                    inset: 18,
                  ),
                ),
              if (mode == ComposeMode.collage)
                Positioned.fill(
                  child: InteractiveViewer(
                    key: ValueKey<CollageTemplate>(style.collage.template),
                    minScale: 1.0,
                    maxScale: 6.0,
                    child: artwork,
                  ),
                )
              else
                artwork,
              if (showArrows) ...<Widget>[
                Positioned(
                  left: 6,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _StageArrow(
                      icon: Icons.chevron_left,
                      tooltip: '${l10n.previousPhoto} (←)',
                      enabled: index > 0,
                      visible: _hover || touch,
                      onPressed: () => _step(-1),
                    ),
                  ),
                ),
                Positioned(
                  right: 6,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _StageArrow(
                      icon: Icons.chevron_right,
                      tooltip: '${l10n.nextPhoto} (→)',
                      enabled: index >= 0 && index < total - 1,
                      visible: _hover || touch,
                      onPressed: () => _step(1),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _StageArrow extends StatefulWidget {
  const _StageArrow({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.visible,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final bool visible;
  final VoidCallback onPressed;

  @override
  State<_StageArrow> createState() => _StageArrowState();
}

class _StageArrowState extends State<_StageArrow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool shown = widget.visible && widget.enabled;
    return IgnorePointer(
      ignoring: !shown,
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: GlDuration.fast,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: Tooltip(
            message: widget.tooltip,
            waitDuration: const Duration(milliseconds: 450),
            child: GestureDetector(
              onTap: widget.onPressed,
              child: AnimatedContainer(
                duration: GlDuration.fast,
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: p.raised,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _hover ? p.lineStrong : p.line,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: p.shadow,
                      blurRadius: 12,
                      spreadRadius: -4,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  widget.icon,
                  size: 18,
                  color: _hover ? p.ink : p.ink2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InspectorPane extends StatefulWidget {
  const _InspectorPane({
    required this.controller,
    required this.titleController,
    required this.subtitleController,
    required this.titleFocus,
    required this.subtitleFocus,
    required this.wmCustomController,
    required this.wmCustomFocus,
    required this.collageHeaderController,
    required this.collageHeaderFocus,
    required this.onReset,
    required this.onExport,
    required this.onPreferences,
  });

  final GearLabController controller;
  final TextEditingController titleController;
  final TextEditingController subtitleController;
  final FocusNode titleFocus;
  final FocusNode subtitleFocus;
  final TextEditingController wmCustomController;
  final FocusNode wmCustomFocus;
  final TextEditingController collageHeaderController;
  final FocusNode collageHeaderFocus;
  final VoidCallback onReset;
  final ValueChanged<ExportScope?> onExport;
  final VoidCallback onPreferences;

  @override
  State<_InspectorPane> createState() => _InspectorPaneState();
}

class _InspectorPaneState extends State<_InspectorPane> {
  final ScrollController _scrollController = ScrollController();
  ComposeMode? _lastMode;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final ComposeMode mode = widget.controller.currentStyle.mode;
    if (_lastMode != null && _lastMode != mode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      });
    }
    _lastMode = mode;
    final bool hasScreen = widget.controller.template.hasScreen;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(left: BorderSide(color: p.line)),
      ),
      child: Column(
        children: <Widget>[
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: GlSpace.lg),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.line)),
            ),
            child: Row(
              children: <Widget>[
                Text(
                  l10n.layoutSettings,
                  style: GlType.section.copyWith(color: p.ink),
                ),
                const Spacer(),
                if (mode != ComposeMode.collage) ...<Widget>[
                  Text(
                    l10n.syncAll,
                    style: GlType.caption.copyWith(color: p.ink3),
                  ),
                  Transform.scale(
                    scale: 0.78,
                    child: Switch(
                      value: widget.controller.syncAll,
                      onChanged: widget.controller.setSyncAll,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
                IconButton(
                  onPressed: widget.onReset,
                  tooltip: l10n.reset,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  icon: Icon(Icons.restart_alt, size: 17, color: p.ink2),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: GlSpace.lg,
              vertical: GlSpace.sm,
            ),
            child: _ModeSwitcher(controller: widget.controller),
          ),
          Expanded(
            child: Scrollbar(
              controller: _scrollController,
              thumbVisibility: true,
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(
                  context,
                ).copyWith(scrollbars: false),
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.only(bottom: GlSpace.lg),
                  children: switch (mode) {
                    ComposeMode.watermark => <Widget>[
                      WatermarkSectionContent(
                        index: 0,
                        controller: widget.controller,
                        customController: widget.wmCustomController,
                        customFocus: widget.wmCustomFocus,
                      ),
                      WatermarkSectionContent(
                        index: 1,
                        controller: widget.controller,
                        customController: widget.wmCustomController,
                        customFocus: widget.wmCustomFocus,
                      ),
                      WatermarkSectionContent(
                        index: 2,
                        controller: widget.controller,
                        customController: widget.wmCustomController,
                        customFocus: widget.wmCustomFocus,
                      ),
                    ],
                    ComposeMode.collage => <Widget>[
                      CollageSectionContent(
                        index: 0,
                        controller: widget.controller,
                        headerController: widget.collageHeaderController,
                        headerFocus: widget.collageHeaderFocus,
                      ),
                      CollageSectionContent(
                        index: 1,
                        controller: widget.controller,
                        headerController: widget.collageHeaderController,
                        headerFocus: widget.collageHeaderFocus,
                      ),
                      CollageSectionContent(
                        index: 2,
                        controller: widget.controller,
                        headerController: widget.collageHeaderController,
                        headerFocus: widget.collageHeaderFocus,
                      ),
                    ],
                    ComposeMode.camera => <Widget>[
                      _SectionContent(
                        index: 0,
                        controller: widget.controller,
                        titleController: widget.titleController,
                        subtitleController: widget.subtitleController,
                        titleFocus: widget.titleFocus,
                        subtitleFocus: widget.subtitleFocus,
                      ),
                      _SectionContent(
                        index: 1,
                        controller: widget.controller,
                        titleController: widget.titleController,
                        subtitleController: widget.subtitleController,
                        titleFocus: widget.titleFocus,
                        subtitleFocus: widget.subtitleFocus,
                      ),
                      _SectionContent(
                        index: 2,
                        controller: widget.controller,
                        titleController: widget.titleController,
                        subtitleController: widget.subtitleController,
                        titleFocus: widget.titleFocus,
                        subtitleFocus: widget.subtitleFocus,
                      ),
                      _SectionContent(
                        index: 3,
                        controller: widget.controller,
                        titleController: widget.titleController,
                        subtitleController: widget.subtitleController,
                        titleFocus: widget.titleFocus,
                        subtitleFocus: widget.subtitleFocus,
                      ),
                      if (hasScreen)
                        _SectionContent(
                          index: 4,
                          controller: widget.controller,
                          titleController: widget.titleController,
                          subtitleController: widget.subtitleController,
                          titleFocus: widget.titleFocus,
                          subtitleFocus: widget.subtitleFocus,
                        ),
                    ],
                  },
                ),
              ),
            ),
          ),
          _DesktopActionBar(
            controller: widget.controller,
            onExport: widget.onExport,
          ),
        ],
      ),
    );
  }
}

class _DesktopActionBar extends StatelessWidget {
  const _DesktopActionBar({required this.controller, required this.onExport});

  final GearLabController controller;
  final ValueChanged<ExportScope?> onExport;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (controller.currentStyle.mode == ComposeMode.collage) {
      return GlActionBar(
        padding: const EdgeInsets.fromLTRB(
          GlSpace.lg,
          GlSpace.md,
          GlSpace.lg,
          GlSpace.md,
        ),
        children: <Widget>[
          Expanded(
            child: GlButton(
              label: l10n.collageExport,
              icon: Icons.download_outlined,
              variant: GlButtonVariant.primary,
              onPressed: controller.photos.isEmpty
                  ? null
                  : () => onExport(ExportScope.all),
            ),
          ),
        ],
      );
    }
    return GlActionBar(
      padding: const EdgeInsets.fromLTRB(
        GlSpace.lg,
        GlSpace.md,
        GlSpace.lg,
        GlSpace.md,
      ),
      children: <Widget>[
        GlButton(
          label: l10n.exportCurrent,
          onPressed: controller.selectedPhoto == null
              ? null
              : () => onExport(ExportScope.current),
        ),
        const SizedBox(width: GlSpace.sm),
        Expanded(
          flex: 2,
          child: GlButton(
            label: controller.photos.length == 1
                ? l10n.exportAllOne
                : l10n.exportAll(controller.photos.length),
            icon: Icons.download_outlined,
            variant: GlButtonVariant.primary,
            onPressed: controller.photos.isEmpty
                ? null
                : () => onExport(ExportScope.all),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Inspector sections
// ---------------------------------------------------------------------------

class _SectionContent extends StatelessWidget {
  const _SectionContent({
    required this.index,
    required this.controller,
    required this.titleController,
    required this.subtitleController,
    required this.titleFocus,
    required this.subtitleFocus,
    this.compact = false,
  });

  final int index;
  final GearLabController controller;
  final TextEditingController titleController;
  final TextEditingController subtitleController;
  final FocusNode titleFocus;
  final FocusNode subtitleFocus;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final EdgeInsets padding = compact
        ? const EdgeInsets.fromLTRB(GlSpace.md, GlSpace.md, GlSpace.md, GlSpace.md)
        : const EdgeInsets.fromLTRB(
            GlSpace.lg,
            GlSpace.md,
            GlSpace.lg,
            GlSpace.md,
          );
    switch (index) {
      case 0:
        return _CameraSection(
          controller: controller,
          padding: padding,
        );
      case 1:
        return _TextSection(
          controller: controller,
          titleController: titleController,
          subtitleController: subtitleController,
          titleFocus: titleFocus,
          subtitleFocus: subtitleFocus,
          padding: padding,
        );
      case 2:
        return _LayoutSection(controller: controller, padding: padding);
      case 3:
        return _BackgroundSection(controller: controller, padding: padding);
      default:
        return _ScreenSection(controller: controller, padding: padding);
    }
  }
}

class _CameraSection extends StatelessWidget {
  const _CameraSection({required this.controller, required this.padding});

  final GearLabController controller;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return GlSection(
      title: l10n.sectionCamera,
      padding: padding,
      trailing: TextButton(
        onPressed: () => showCameraPanel(context, controller),
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 26),
          padding: const EdgeInsets.symmetric(horizontal: GlSpace.sm),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
          foregroundColor: context.gl.ink2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.browseAllCameras(CameraCatalog.all.length),
              style: GlType.caption.copyWith(color: context.gl.ink2),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.chevron_right,
              size: 14,
              color: context.gl.ink3,
            ),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _CameraStrip(controller: controller),
        ],
      ),
    );
  }
}

class _CameraStrip extends StatefulWidget {
  const _CameraStrip({required this.controller});

  final GearLabController controller;

  @override
  State<_CameraStrip> createState() => _CameraStripState();
}

class _CameraStripState extends State<_CameraStrip> {
  final ScrollController _scroll = ScrollController();
  bool _canBack = false;
  bool _canForward = true;
  String _cameraId = '';
  CameraCategory _category = CameraCategory.digital;

  List<CameraTemplate> get _visibleTemplates => CameraCatalog.all
      .where((CameraTemplate t) => t.category == _category)
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _cameraId = widget.controller.currentStyle.cameraId;
    _category = widget.controller.template.category;
    widget.controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onScroll();
      _scrollToSelected();
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    final String id = widget.controller.currentStyle.cameraId;
    if (id == _cameraId) return;
    _cameraId = id;
    final CameraCategory nextCat = widget.controller.template.category;
    if (nextCat != _category) {
      setState(() => _category = nextCat);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToSelected();
        _onScroll();
      });
    } else {
      _scrollToSelected();
    }
  }

  void _switchCategory(CameraCategory next) {
    if (next == _category) return;
    setState(() => _category = next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final int idx = _visibleTemplates.indexWhere(
        (CameraTemplate t) => t.id == widget.controller.currentStyle.cameraId,
      );
      if (idx >= 0) {
        _scrollToSelected();
      } else {
        _scroll.jumpTo(0);
      }
      _onScroll();
    });
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final bool back = _scroll.offset > 2;
    final bool forward =
        _scroll.offset < _scroll.position.maxScrollExtent - 2;
    if (back != _canBack || forward != _canForward) {
      setState(() {
        _canBack = back;
        _canForward = forward;
      });
    }
  }

  void _page(double direction) {
    if (!_scroll.hasClients) return;
    final double target = (_scroll.offset + direction * 240).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    _scroll.animateTo(
      target,
      duration: GlDuration.normal,
      curve: Curves.easeOutCubic,
    );
  }

  void _scrollToSelected() {
    if (!_scroll.hasClients) return;
    final int index = _visibleTemplates.indexWhere(
      (CameraTemplate template) =>
          template.id == widget.controller.currentStyle.cameraId,
    );
    if (index < 0) return;
    const double itemStride = GlSize.cameraCard + GlSpace.sm;
    final double target = (index * itemStride - itemStride).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    _scroll.jumpTo(target);
  }

  void _select(String id) {
    widget.controller.setCamera(id);
    _cameraId = widget.controller.currentStyle.cameraId;
    final int index = _visibleTemplates.indexWhere(
      (CameraTemplate template) => template.id == id,
    );
    if (index < 0 || !_scroll.hasClients) return;
    const double itemStride = GlSize.cameraCard + GlSpace.sm;
    final double target = (index * itemStride - itemStride).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    _scroll.animateTo(
      target,
      duration: GlDuration.normal,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String selected = widget.controller.currentStyle.cameraId;
    final List<CameraTemplate> templates = _visibleTemplates;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GlSegmentedControl<CameraCategory>(
          value: _category,
          onChanged: _switchCategory,
          options: <GlSegmentedOption<CameraCategory>>[
            GlSegmentedOption<CameraCategory>(
              value: CameraCategory.digital,
              label: l10n.cameraCategoryDigital,
            ),
            GlSegmentedOption<CameraCategory>(
              value: CameraCategory.film,
              label: l10n.cameraCategoryFilm,
            ),
          ],
        ),
        const SizedBox(height: GlSpace.sm),
        SizedBox(
          height: GlSize.cameraStrip + 24,
          child: Column(
            children: <Widget>[
              SizedBox(
                height: GlSize.cameraStrip,
                child: Listener(
                  onPointerSignal: (PointerSignalEvent event) {
                    if (event is PointerScrollEvent && _scroll.hasClients) {
                      _scroll.jumpTo(
                        (_scroll.offset + event.scrollDelta.dy).clamp(
                          0.0,
                          _scroll.position.maxScrollExtent,
                        ),
                      );
                    }
                  },
                  child: ValueListenableBuilder<int>(
                    valueListenable: CameraCatalog.revision,
                    builder: (BuildContext context, int _, Widget? child) {
                      return ListView.separated(
                        controller: _scroll,
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        itemCount: templates.length,
                        separatorBuilder: (BuildContext context, int index) =>
                            const SizedBox(width: GlSpace.sm),
                        itemBuilder: (BuildContext context, int index) {
                          final CameraTemplate template = templates[index];
                          final String? finishLabel = switch (template.finish) {
                            CameraFinish.black => l10n.cameraFinishBlack,
                            CameraFinish.silver => l10n.cameraFinishSilver,
                            null => null,
                          };
                          return GlCameraCard(
                            image: CameraCatalog.images[template.id],
                            brand: template.brand,
                            model: template.model,
                            selected: template.id == selected,
                            width: GlSize.cameraCard,
                            stageHeight: 48,
                            showBrand: true,
                            finishBadge: finishLabel == null
                                ? null
                                : GlCameraFinishBadge(
                                    label: finishLabel,
                                    silver:
                                        template.finish == CameraFinish.silver,
                                    compact: true,
                                  ),
                            onTap: () => _select(template.id),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
              SizedBox(
                height: 24,
                child: Row(
                  children: <Widget>[
                    _StripArrow(
                      icon: Icons.chevron_left,
                      enabled: _canBack,
                      onPressed: () => _page(-1),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          l10n.cameraHint,
                          style: GlType.caption.copyWith(color: context.gl.ink3),
                        ),
                      ),
                    ),
                    _StripArrow(
                      icon: Icons.chevron_right,
                      enabled: _canForward,
                      onPressed: () => _page(1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StripArrow extends StatelessWidget {
  const _StripArrow({
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return SizedBox(
      width: 24,
      height: 24,
      child: IconButton(
        onPressed: enabled ? onPressed : null,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
        icon: Icon(
          icon,
          size: 16,
          color: enabled ? p.ink2 : p.lineStrong,
        ),
      ),
    );
  }
}

class _TextSection extends StatelessWidget {
  const _TextSection({
    required this.controller,
    required this.titleController,
    required this.subtitleController,
    required this.titleFocus,
    required this.subtitleFocus,
    required this.padding,
  });

  final GearLabController controller;
  final TextEditingController titleController;
  final TextEditingController subtitleController;
  final FocusNode titleFocus;
  final FocusNode subtitleFocus;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final StyleSettings style = controller.currentStyle;
    return GlSection(
      title: l10n.sectionText,
      padding: padding,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(l10n.showTitle, style: GlType.label.copyWith(color: p.ink3)),
          Transform.scale(
            scale: 0.74,
            child: Switch(
              value: style.showTitle,
              onChanged: controller.setShowTitle,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlField(
            label: l10n.titleLabel,
            child: GlTextField(
              controller: titleController,
              focusNode: titleFocus,
              hint: l10n.titleHint,
              enabled: style.showTitle,
              maxLength: 80,
              textInputAction: TextInputAction.next,
              onChanged: controller.setTitle,
            ),
          ),
          const SizedBox(height: GlSpace.md),
          GlField(
            label: l10n.subtitleLabel,
            child: GlTextField(
              controller: subtitleController,
              focusNode: subtitleFocus,
              hint: l10n.subtitleHint,
              maxLength: 120,
              onChanged: controller.setSubtitle,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.titleHelper,
            style: GlType.caption.copyWith(color: p.ink3),
          ),
        ],
      ),
    );
  }
}

class _LayoutSection extends StatelessWidget {
  const _LayoutSection({required this.controller, required this.padding});

  final GearLabController controller;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StyleSettings style = controller.currentStyle;
    return GlSection(
      title: l10n.sectionLayout,
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlInfoRow(label: l10n.photoRatio, value: l10n.photoRatioValue),
          GlInfoRow(label: l10n.split, value: l10n.splitValue),
          const SizedBox(height: GlSpace.sm),
          GlSliderRow(
            label: l10n.cameraSize,
            value: style.cameraScale,
            min: 0.34,
            max: 0.72,
            divisions: 38,
            valueLabel: '${(style.cameraScale * 100).round()}%',
            supporting: l10n.layoutNote,
            onChanged: controller.setCameraScale,
          ),
        ],
      ),
    );
  }
}

class _BackgroundSection extends StatelessWidget {
  const _BackgroundSection({required this.controller, required this.padding});

  final GearLabController controller;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final Color color = controller.currentStyle.topColor;
    return GlSection(
      title: l10n.sectionBackground,
      padding: padding,
      trailing: InkWell(
        onTap: () => _pickColor(context),
        borderRadius: BorderRadius.circular(GlRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(GlRadius.sm),
            border: Border.all(color: p.line),
          ),
          child: Text(
            _hex(color),
            style: GlType.numeric.copyWith(color: _labelOn(color)),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlColorSwatches(
            colors: GlBackdrops.all,
            value: color,
            size: 24,
            onChanged: controller.setTopColor,
          ),
          const SizedBox(height: GlSpace.md),
          Row(
            children: <Widget>[
              GlIconButton(
                icon: Icons.colorize_outlined,
                tooltip: l10n.backgroundLabel,
                size: 16,
                onPressed: () => _pickColor(context),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  l10n.backgroundNote,
                  style: GlType.caption.copyWith(color: p.ink3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickColor(BuildContext context) async {
    final Color? color = await showDialog<Color>(
      context: context,
      builder: (BuildContext context) => GlColorPickerDialog(
        initial: controller.currentStyle.topColor,
      ),
    );
    if (color != null) controller.setTopColor(color);
  }

  static String _hex(Color color) {
    return '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
  }

  /// The swatch IS the selected band colour, so the label has to stay readable
  /// on it. That colour comes from the photo, not from the theme, which is why
  /// the absolute ink/paper pair is used instead of the active palette.
  static Color _labelOn(Color background) {
    return background.computeLuminance() > 0.5
        ? GlPalette.light.ink
        : GlPalette.light.raised;
  }
}

class _ScreenSection extends StatelessWidget {
  const _ScreenSection({required this.controller, required this.padding});

  final GearLabController controller;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StyleSettings style = controller.currentStyle;
    return GlSection(
      title: l10n.sectionScreen,
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlSegmentedControl<ScreenFitMode>(
            value: style.screenFit,
            onChanged: controller.setScreenFit,
            options: <GlSegmentedOption<ScreenFitMode>>[
              GlSegmentedOption<ScreenFitMode>(
                value: ScreenFitMode.fill,
                label: l10n.fill,
              ),
              GlSegmentedOption<ScreenFitMode>(
                value: ScreenFitMode.fit,
                label: l10n.fit,
              ),
            ],
          ),
          const SizedBox(height: GlSpace.sm),
          GlSwitchRow(
            label: l10n.glare,
            value: style.screenGlare,
            onChanged: controller.setScreenGlare,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.screenNote,
            style: GlType.caption.copyWith(color: context.gl.ink3),
          ),
        ],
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
      child: const SizedBox.shrink(),
    );
  }
}
