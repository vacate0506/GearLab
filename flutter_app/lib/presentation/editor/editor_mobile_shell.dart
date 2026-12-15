part of 'editor_page.dart';

// ---------------------------------------------------------------------------
// Android Scheme 2: Full-bleed preview + collapsible tool sheet + bottom dock
// ---------------------------------------------------------------------------

enum _AndroidMenuAction { undo, redo, preferences, toggleSync, reset }

class _AndroidScheme2Shell extends StatefulWidget {
  const _AndroidScheme2Shell({
    required this.controller,
    required this.wmCustomController,
    required this.wmCustomFocus,
    required this.collageHeaderController,
    required this.collageHeaderFocus,
    required this.activeSheet,
    required this.onToggleSheet,
    required this.onCollapseSheet,
    required this.onImport,
    required this.onExport,
    required this.onToggleSyncAll,
    required this.onReset,
    required this.onClear,
    required this.onRemovePhoto,
    required this.onPreferences,
    required this.canUndo,
    required this.canRedo,
    required this.onUndo,
    required this.onRedo,
  });

  final GearLabController controller;
  final TextEditingController wmCustomController;
  final FocusNode wmCustomFocus;
  final TextEditingController collageHeaderController;
  final FocusNode collageHeaderFocus;
  final int? activeSheet;
  final ValueChanged<int> onToggleSheet;
  final VoidCallback onCollapseSheet;
  final VoidCallback onImport;
  final ValueChanged<ExportScope?> onExport;
  final VoidCallback onToggleSyncAll;
  final VoidCallback onReset;
  final VoidCallback onClear;
  final ValueChanged<int> onRemovePhoto;
  final VoidCallback onPreferences;
  final bool canUndo;
  final bool canRedo;
  final VoidCallback onUndo;
  final VoidCallback onRedo;

  @override
  State<_AndroidScheme2Shell> createState() => _AndroidScheme2ShellState();
}

class _AndroidScheme2ShellState extends State<_AndroidScheme2Shell> {
  bool _sheetExpanded = false;

  @override
  void didUpdateWidget(covariant _AndroidScheme2Shell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeSheet == null && _sheetExpanded) {
      _sheetExpanded = false;
    }
  }

  void _handleSheetDrag(bool expand) {
    if (expand) {
      if (!_sheetExpanded) setState(() => _sheetExpanded = true);
    } else if (_sheetExpanded) {
      setState(() => _sheetExpanded = false);
    } else {
      widget.onCollapseSheet();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool multiCollagePhotoSheet =
        widget.activeSheet != null &&
        widget.activeSheet! < 0 &&
        widget.controller.currentStyle.mode == ComposeMode.collage &&
        !widget.controller.currentStyle.collage.template.isSlice;
    final EdgeInsets padding = MediaQuery.paddingOf(context);
    final bool keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    final bool touch = context.density.touch;
    return ValueListenableBuilder<bool>(
      valueListenable: widget.controller.eyedropperActive,
      builder: (BuildContext context, bool picking, Widget? _) {
        final bool touchPicking =
            touch &&
            picking &&
            widget.controller.currentStyle.mode == ComposeMode.camera &&
            !widget.controller.currentStyle.cameraOnly &&
            widget.controller.currentStyle.cameraBgStyle ==
                CameraBgStyle.solid &&
            widget.controller.selectedPhoto != null;
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double availH = constraints.maxHeight;
            final bool showDock = !keyboardVisible && !touchPicking;
            final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final double topBarReserve =
                60.0 + ((textScale - 1.0).clamp(0.0, 1.0) * 28.0);
            final double chromeReserve =
                padding.top +
                topBarReserve +
                (showDock ? padding.bottom + GlSize.dockHeight + 2.0 : 0.0);
            final double bodyBudget = math.max(0.0, availH - chromeReserve);
            // Keep a generous photo preview when tall, while yielding cleanly when
            // the soft keyboard or landscape viewport compresses vertical space.
            const double kMinSheetHeight = 128.0;
            final double minStage = keyboardVisible
                ? math.min(48.0, bodyBudget * 0.16)
                : math.min(148.0, bodyBudget * 0.36);
            final double maxSheet = math.max(0.0, bodyBudget - minStage);
            final bool hideStageForSheet =
                widget.activeSheet != null &&
                (keyboardVisible
                    ? maxSheet < kMinSheetHeight
                    : (maxSheet < kMinSheetHeight &&
                          bodyBudget >= kMinSheetHeight));
            final double effectiveBudget = hideStageForSheet
                ? bodyBudget
                : maxSheet;
            final double preferredSheet = _sheetExpanded
                ? (availH * 0.60).clamp(280.0, 520.0)
                : (multiCollagePhotoSheet
                      ? (availH * 0.42).clamp(288.0, 376.0)
                      : (availH * 0.44).clamp(220.0, 396.0));
            final bool keepSheetOpen =
                widget.activeSheet != null &&
                (keyboardVisible || effectiveBudget >= 96.0);
            final double sheetHeight = keepSheetOpen
                ? math.min(preferredSheet, effectiveBudget)
                : 0.0;
            final Widget? sheetWidget = keepSheetOpen
                ? _AndroidBottomSheet(
                    controller: widget.controller,
                    sheetIndex: widget.activeSheet!,
                    expanded: _sheetExpanded,
                    wmCustomController: widget.wmCustomController,
                    wmCustomFocus: widget.wmCustomFocus,
                    collageHeaderController: widget.collageHeaderController,
                    collageHeaderFocus: widget.collageHeaderFocus,
                    onImport: widget.onImport,
                    onClear: widget.onClear,
                    onRemovePhoto: widget.onRemovePhoto,
                    onToggleSyncAll: widget.onToggleSyncAll,
                    onReset: widget.onReset,
                    canUndo: widget.canUndo,
                    canRedo: widget.canRedo,
                    onUndo: widget.onUndo,
                    onRedo: widget.onRedo,
                    onExpandToggle: () => _handleSheetDrag(!_sheetExpanded),
                    onDragUp: () => _handleSheetDrag(true),
                    onDragDown: () => _handleSheetDrag(false),
                    onCollapse: () {
                      if (_sheetExpanded) setState(() => _sheetExpanded = false);
                      widget.onCollapseSheet();
                    },
                  )
                : null;
            final bool showCollapsedSync =
                widget.controller.currentStyle.mode != ComposeMode.collage &&
                widget.controller.photos.length > 1;
            final bool showCollapsedQuickBar =
                !keepSheetOpen &&
                showDock &&
                widget.controller.photos.isNotEmpty &&
                availH >= GlBreakpoint.compactHeight &&
                (widget.canUndo || widget.canRedo || showCollapsedSync);
            return Column(
              children: <Widget>[
                _AndroidTopBar(
                  controller: widget.controller,
                  onExport: widget.onExport,
                  onToggleSyncAll: widget.onToggleSyncAll,
                  onReset: widget.onReset,
                  onPreferences: widget.onPreferences,
                  canUndo: widget.canUndo,
                  canRedo: widget.canRedo,
                  onUndo: widget.onUndo,
                  onRedo: widget.onRedo,
                ),
                if (!hideStageForSheet)
                  Expanded(
                    child: Stack(
                      children: <Widget>[
                        Positioned.fill(
                          child: _StagePane(
                            controller: widget.controller,
                            onImport: widget.onImport,
                            minimalChrome: true,
                            onBackdropTap: keepSheetOpen
                                ? () {
                                    if (_sheetExpanded) {
                                      setState(() => _sheetExpanded = false);
                                    }
                                    widget.onCollapseSheet();
                                  }
                                : null,
                          ),
                        ),
                        if (showCollapsedQuickBar)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: GlSpace.xs,
                            child: _AndroidCollapsedQuickBar(
                              controller: widget.controller,
                              canUndo: widget.canUndo,
                              canRedo: widget.canRedo,
                              showSync: showCollapsedSync,
                              onUndo: widget.onUndo,
                              onRedo: widget.onRedo,
                              onToggleSyncAll: widget.onToggleSyncAll,
                            ),
                          ),
                      ],
                    ),
                  ),
                if (sheetWidget != null)
                  hideStageForSheet
                      ? Expanded(child: sheetWidget)
                      : SizedBox(height: sheetHeight, child: sheetWidget),
                if (showDock)
                  _AndroidDock(
                    controller: widget.controller,
                    activeSheet: widget.activeSheet,
                    onTapItem: widget.onToggleSheet,
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _AndroidTopBar extends StatelessWidget {
  const _AndroidTopBar({
    required this.controller,
    required this.onExport,
    required this.onToggleSyncAll,
    required this.onReset,
    required this.onPreferences,
    required this.canUndo,
    required this.canRedo,
    required this.onUndo,
    required this.onRedo,
  });

  final GearLabController controller;
  final ValueChanged<ExportScope?> onExport;
  final VoidCallback onToggleSyncAll;
  final VoidCallback onReset;
  final VoidCallback onPreferences;
  final bool canUndo;
  final bool canRedo;
  final VoidCallback onUndo;
  final VoidCallback onRedo;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool canExport = controller.photos.isNotEmpty;
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final String exportLabel =
        controller.currentStyle.mode == ComposeMode.collage
        ? _exportActionLabel(controller, l10n)
        : l10n.exportShort;
    final String exportTooltip = _exportActionLabel(controller, l10n);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double availWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final bool iconOnlyExport =
            availWidth < GlBreakpoint.mobileExportIconOnly ||
            (textScale > 1.25 && availWidth < GlBreakpoint.contactGrid4) ||
            (textScale > 1.15 &&
                availWidth < GlBreakpoint.mobileExportCompact &&
                exportLabel.length > 6);
        return Container(
          padding: EdgeInsets.fromLTRB(
            GlSpace.md + safe.left,
            safe.top + GlSpace.xs,
            GlSpace.md + safe.right,
            GlSpace.xs,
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
              const SizedBox(width: GlSpace.xs),
              Material(
                type: MaterialType.transparency,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(GlRadius.md),
                ),
                clipBehavior: Clip.antiAlias,
                child: PopupMenuButton<_AndroidMenuAction>(
                  tooltip: MaterialLocalizations.of(context).showMenuTooltip,
                  padding: EdgeInsets.zero,
                  onSelected: (_AndroidMenuAction action) {
                    switch (action) {
                      case _AndroidMenuAction.undo:
                        onUndo();
                      case _AndroidMenuAction.redo:
                        onRedo();
                      case _AndroidMenuAction.preferences:
                        onPreferences();
                      case _AndroidMenuAction.toggleSync:
                        onToggleSyncAll();
                      case _AndroidMenuAction.reset:
                        onReset();
                    }
                  },
                  itemBuilder: (BuildContext context) =>
                      <PopupMenuEntry<_AndroidMenuAction>>[
                        PopupMenuItem<_AndroidMenuAction>(
                          value: _AndroidMenuAction.undo,
                          enabled: canUndo,
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.undo,
                                size: GlIconSize.md,
                                color: canUndo ? p.ink2 : p.ink3,
                              ),
                              const SizedBox(width: GlSpace.sm),
                              Text(l10n.undo),
                            ],
                          ),
                        ),
                        PopupMenuItem<_AndroidMenuAction>(
                          value: _AndroidMenuAction.redo,
                          enabled: canRedo,
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.redo,
                                size: GlIconSize.md,
                                color: canRedo ? p.ink2 : p.ink3,
                              ),
                              const SizedBox(width: GlSpace.sm),
                              Text(l10n.redo),
                            ],
                          ),
                        ),
                        const PopupMenuDivider(),
                        if (controller.currentStyle.mode != ComposeMode.collage)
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
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: SizedBox(
                      width: context.density.tapTarget,
                      height: context.density.tapTarget,
                      child: Center(
                        child: Icon(
                          Icons.more_vert,
                          size: GlIconSize.touch,
                          color: p.ink2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: GlSpace.xs),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Tooltip(
                  message: exportTooltip,
                  child: FilledButton(
                    onPressed: canExport ? () => onExport(null) : null,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: GlSpace.md,
                      ),
                      minimumSize: const Size(48, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(GlRadius.md),
                      ),
                    ),
                    child: iconOnlyExport
                        ? Icon(
                            _exportActionIcon(controller),
                            size: GlIconSize.touch,
                          )
                        : (exportLabel.length <= 6
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      _exportActionIcon(controller),
                                      size: GlIconSize.md,
                                    ),
                                    const SizedBox(width: GlSpace.xs),
                                    Text(exportLabel, style: GlType.button),
                                  ],
                                )
                              : Text(exportLabel, style: GlType.button)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AndroidCollapsedQuickBar extends StatelessWidget {
  const _AndroidCollapsedQuickBar({
    required this.controller,
    required this.canUndo,
    required this.canRedo,
    required this.showSync,
    required this.onUndo,
    required this.onRedo,
    required this.onToggleSyncAll,
  });

  final GearLabController controller;
  final bool canUndo;
  final bool canRedo;
  final bool showSync;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onToggleSyncAll;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    return Padding(
      key: const ValueKey<String>('mobile_collapsed_quick_bar'),
      padding: EdgeInsets.only(
        left: GlSpace.md + safe.left,
        right: GlSpace.md + safe.right,
      ),
      child: Center(
        child: Material(
          color: p.surface.withValues(alpha: 0.94),
          elevation: 2,
          shadowColor: p.shadow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GlRadius.pill),
            side: BorderSide(color: p.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: GlSpace.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                GlIconButton(
                  icon: Icons.undo,
                  tooltip: l10n.undo,
                  size: GlIconSize.touch,
                  onPressed: canUndo ? onUndo : null,
                ),
                GlIconButton(
                  icon: Icons.redo,
                  tooltip: l10n.redo,
                  size: GlIconSize.touch,
                  onPressed: canRedo ? onRedo : null,
                ),
                if (showSync) ...<Widget>[
                  Container(
                    width: 1,
                    height: GlIconSize.touch,
                    margin: const EdgeInsets.symmetric(horizontal: GlSpace.xs),
                    color: p.line,
                  ),
                  Flexible(
                    child: GlCompactPill(
                      label: l10n.syncAll,
                      tooltip: l10n.syncAllTooltip,
                      icon: Icons.link,
                      selected: controller.syncAll,
                      toggled: true,
                      neutralActive: true,
                      onTap: onToggleSyncAll,
                    ),
                  ),
                  const SizedBox(width: GlSpace.xs),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AndroidBottomSheet extends StatelessWidget {
  const _AndroidBottomSheet({
    required this.controller,
    required this.sheetIndex,
    required this.expanded,
    required this.wmCustomController,
    required this.wmCustomFocus,
    required this.collageHeaderController,
    required this.collageHeaderFocus,
    required this.onImport,
    required this.onClear,
    required this.onRemovePhoto,
    required this.onToggleSyncAll,
    required this.onReset,
    required this.canUndo,
    required this.canRedo,
    required this.onUndo,
    required this.onRedo,
    required this.onExpandToggle,
    required this.onDragUp,
    required this.onDragDown,
    required this.onCollapse,
  });

  final GearLabController controller;
  final int sheetIndex;
  final bool expanded;
  final TextEditingController wmCustomController;
  final FocusNode wmCustomFocus;
  final TextEditingController collageHeaderController;
  final FocusNode collageHeaderFocus;
  final VoidCallback onImport;
  final VoidCallback onClear;
  final ValueChanged<int> onRemovePhoto;
  final VoidCallback onToggleSyncAll;
  final VoidCallback onReset;
  final bool canUndo;
  final bool canRedo;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onExpandToggle;
  final VoidCallback onDragUp;
  final VoidCallback onDragDown;
  final VoidCallback onCollapse;

  String _sheetTitle(AppLocalizations l10n, ComposeMode mode) {
    if (sheetIndex < 0) return l10n.library;
    switch (mode) {
      case ComposeMode.camera:
        return switch (sheetIndex) {
          0 => l10n.sectionCamera,
          1 => l10n.sectionText,
          2 => controller.template.hasScreen
              ? l10n.sectionLayoutAndScreen
              : l10n.sectionLayout,
          3 => l10n.sectionBackground,
          _ => l10n.sectionScreen,
        };
      case ComposeMode.watermark:
        return switch (sheetIndex) {
          0 => l10n.watermarkSectionText,
          1 => l10n.watermarkSectionBackdrop,
          _ => l10n.watermarkSectionFrame,
        };
      case ComposeMode.film:
        return switch (sheetIndex) {
          0 => l10n.filmSectionEdge,
          1 => l10n.filmSectionDateBack,
          _ => l10n.filmSectionCraft,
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
    final bool isMultiCollagePhotoSheet =
        sheetIndex < 0 &&
        mode == ComposeMode.collage &&
        !controller.currentStyle.collage.template.isSlice;
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(GlRadius.xl),
        ),
        side: BorderSide(color: p.line),
      ),
      elevation: p.isLight ? 8 : 2,
      shadowColor: p.shadow,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.only(left: safe.left, right: safe.right),
        child: isMultiCollagePhotoSheet
          ? _AndroidCollageContactSheet(
              controller: controller,
              expanded: expanded,
              onImport: onImport,
              onClear: onClear,
              onRemovePhoto: onRemovePhoto,
              onExpandToggle: onExpandToggle,
              onDragUp: onDragUp,
              onDragDown: onDragDown,
              onCollapse: onCollapse,
            )
          : Column(
              children: <Widget>[
                _SheetHeaderChrome(
                  expanded: expanded,
                  onCollapse: onCollapse,
                  onDragUp: onDragUp,
                  onDragDown: onDragDown,
                  onTapHandle: onExpandToggle,
                  leading: sheetIndex < 0 && controller.photos.isNotEmpty
                      ? Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                _sheetTitle(l10n, mode),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GlType.paneTitle.copyWith(color: p.ink),
                              ),
                            ),
                            const SizedBox(width: GlSpace.sm),
                            Text(
                              controller.photos.length.toString(),
                              style: GlType.numeric.copyWith(color: p.ink3),
                            ),
                          ],
                        )
                      : Text(
                          _sheetTitle(l10n, mode),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GlType.paneTitle.copyWith(color: p.ink),
                        ),
                  actions: <Widget>[
                    if (sheetIndex < 0) ...<Widget>[
                      if (controller.photos.isNotEmpty) ...<Widget>[
                        const SizedBox(width: GlSpace.xs),
                        GlCompactPill(
                          label: l10n.clearPhotos,
                          outlined: true,
                          onTap: onClear,
                        ),
                      ],
                      const SizedBox(width: GlSpace.xs),
                      GlCompactPill(
                        label: l10n.collageImportShort,
                        icon: Icons.add,
                        outlined: true,
                        onTap: onImport,
                      ),
                    ] else ...<Widget>[
                      if ((canUndo || canRedo) &&
                          !context.isLargeTextScale &&
                          MediaQuery.sizeOf(context).width - safe.horizontal >=
                              GlBreakpoint.mobileExportIconOnly) ...<Widget>[
                        if (canUndo) ...<Widget>[
                          const SizedBox(width: GlSpace.xs),
                          GlIconButton(
                            icon: Icons.undo,
                            tooltip: l10n.undo,
                            onPressed: onUndo,
                          ),
                        ],
                        if (canRedo) ...<Widget>[
                          const SizedBox(width: GlSpace.xxs),
                          GlIconButton(
                            icon: Icons.redo,
                            tooltip: l10n.redo,
                            onPressed: onRedo,
                          ),
                        ],
                      ],
                      if (mode != ComposeMode.collage) ...<Widget>[
                        const SizedBox(width: GlSpace.xs),
                        GlCompactPill(
                          label: l10n.syncAll,
                          tooltip: l10n.syncAllTooltip,
                          icon: Icons.link,
                          selected: controller.syncAll,
                          toggled: true,
                          neutralActive: true,
                          onTap: onToggleSyncAll,
                        ),
                      ],
                      const SizedBox(width: GlSpace.xs),
                      GlIconButton(
                        icon: Icons.restart_alt,
                        tooltip: l10n.reset,
                        onPressed: onReset,
                      ),
                    ],
                  ],
                ),
                Expanded(
                  child: sheetIndex < 0
                      ? _AndroidPhotoSheet(
                          controller: controller,
                          onImport: onImport,
                          onRemovePhoto: onRemovePhoto,
                        )
                      : SingleChildScrollView(
                          key: ValueKey<(ComposeMode, int)>((mode, sheetIndex)),
                          padding: const EdgeInsets.only(bottom: GlSpace.lg),
                          child: switch (mode) {
                            ComposeMode.watermark => WatermarkSectionContent(
                              index: sheetIndex,
                              controller: controller,
                              customController: wmCustomController,
                              customFocus: wmCustomFocus,
                              compact: true,
                            ),
                            ComposeMode.film => FilmSectionContent(
                              index: sheetIndex,
                              controller: controller,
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
                              compact: true,
                            ),
                          },
                        ),
                ),
              ],
            ),
      ),
    );
  }
}

class _SheetHeaderChrome extends StatelessWidget {
  const _SheetHeaderChrome({
    required this.leading,
    required this.expanded,
    required this.onCollapse,
    this.onDragUp,
    this.onDragDown,
    this.onTapHandle,
    this.actions = const <Widget>[],
  });

  final Widget leading;
  final bool expanded;
  final List<Widget> actions;
  final VoidCallback onCollapse;
  final VoidCallback? onDragUp;
  final VoidCallback? onDragDown;
  final VoidCallback? onTapHandle;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final AppLocalizations l10n = AppLocalizations.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragEnd: (DragEndDetails d) {
        final double v = d.primaryVelocity ?? 0;
        if (v > 220) {
          (onDragDown ?? onCollapse)();
        } else if (v < -220) {
          onDragUp?.call();
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTapHandle,
              child: const SizedBox(
                width: double.infinity,
                child: GlSheetHandle(bottomMargin: GlSpace.xxs),
              ),
            ),
          ),
          Container(
            constraints: BoxConstraints(minHeight: context.density.tapTarget),
            padding: const EdgeInsets.only(left: GlSpace.md, right: GlSpace.xs),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.lineSoft)),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: onTapHandle != null
                      ? Semantics(
                          button: true,
                          onTap: onTapHandle,
                          hint: expanded ? l10n.dockCollapse : l10n.sheetExpand,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(GlRadius.sm),
                            onTap: onTapHandle,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: context.density.tapTarget,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: leading,
                              ),
                            ),
                          ),
                        )
                      : leading,
                ),
                ...actions,
                GlIconButton(
                  icon: Icons.keyboard_arrow_down,
                  tooltip: l10n.dockCollapse,
                  size: GlIconSize.lg,
                  onPressed: onCollapse,
                ),
              ],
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
    required this.onRemovePhoto,
  });

  final GearLabController controller;
  final VoidCallback onImport;
  final ValueChanged<int> onRemovePhoto;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;

    if (controller.photos.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(GlSpace.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.emptyLibraryBody,
                textAlign: TextAlign.center,
                style: GlType.caption.copyWith(color: p.ink3),
              ),
              const SizedBox(height: GlSpace.md),
              GlButton(
                label: l10n.importPhotos,
                icon: Icons.add_photo_alternate_outlined,
                variant: GlButtonVariant.primary,
                onPressed: onImport,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: GlSpace.md),
      itemCount: controller.photos.length,
      itemBuilder: (BuildContext context, int index) {
        final PhotoItem photo = controller.photos[index];
        return GlPhotoRow(
          index: index,
          name: photo.name,
          meta: _photoMetaLabel(photo, l10n),
          thumbnail: RawImage(
            image: photo.previewThumbnail,
            fit: BoxFit.cover,
          ),
          selected: index == controller.selectedIndex,
          isMotionPhoto:
              controller.currentStyle.mode == ComposeMode.collage &&
              photo.isMotionPhoto,
          motionBadgeLabel: l10n.motionLiveBadge,
          onTap: () => controller.selectPhoto(index),
          onRemove: () => onRemovePhoto(index),
          removeTooltip: l10n.deletePhoto,
        );
      },
    );
  }
}

class _AndroidCollageContactSheet extends StatefulWidget {
  const _AndroidCollageContactSheet({
    required this.controller,
    required this.expanded,
    required this.onImport,
    required this.onClear,
    required this.onRemovePhoto,
    required this.onExpandToggle,
    required this.onDragUp,
    required this.onDragDown,
    required this.onCollapse,
  });

  final GearLabController controller;
  final bool expanded;
  final VoidCallback onImport;
  final VoidCallback onClear;
  final ValueChanged<int> onRemovePhoto;
  final VoidCallback onExpandToggle;
  final VoidCallback onDragUp;
  final VoidCallback onDragDown;
  final VoidCallback onCollapse;

  @override
  State<_AndroidCollageContactSheet> createState() =>
      _AndroidCollageContactSheetState();
}

class _AndroidCollageContactSheetState
    extends State<_AndroidCollageContactSheet> {
  bool _manageMode = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final GearLabController controller = widget.controller;
    final List<PhotoItem> photos = controller.photos;
    final List<PhotoItem> activeCollage = controller.collagePhotos;
    final bool manageMode = _manageMode && photos.isNotEmpty;
    final String countText = controller.hasCollageWindowMode
        ? l10n.collageWindowCount(
            activeCollage.length,
            controller.collageMaxSlots!,
          )
        : '${activeCollage.length} / ${photos.length}';

    return Column(
      children: <Widget>[
        _SheetHeaderChrome(
          expanded: widget.expanded,
          onCollapse: widget.onCollapse,
          onDragUp: widget.onDragUp,
          onDragDown: widget.onDragDown,
          onTapHandle: widget.onExpandToggle,
          leading: Row(
            children: <Widget>[
              Flexible(
                child: Text(
                  l10n.library,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GlType.paneTitle.copyWith(color: p.ink),
                ),
              ),
              const SizedBox(width: GlSpace.sm),
              Flexible(
                child: Text(
                  countText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GlType.numeric.copyWith(color: p.ink3),
                ),
              ),
            ],
          ),
          actions: <Widget>[
            if (photos.isNotEmpty) ...<Widget>[
              const SizedBox(width: GlSpace.xs),
              if (MediaQuery.textScalerOf(context).scale(1.0) >= 1.75)
                GlIconButton(
                  icon: manageMode ? Icons.check : Icons.tune,
                  tooltip: manageMode ? l10n.done : l10n.collageManage,
                  selected: manageMode,
                  onPressed: () => setState(() => _manageMode = !manageMode),
                )
              else
                GlCompactPill(
                  label: manageMode ? l10n.done : l10n.collageManage,
                  selected: manageMode,
                  toggled: true,
                  neutralActive: true,
                  onTap: () => setState(() => _manageMode = !manageMode),
                ),
            ],
            const SizedBox(width: GlSpace.xs),
            if (manageMode)
              (MediaQuery.textScalerOf(context).scale(1.0) >= 1.75
                  ? GlIconButton(
                      icon: Icons.delete_sweep_outlined,
                      tooltip: l10n.clearPhotos,
                      onPressed: () {
                        setState(() => _manageMode = false);
                        widget.onClear();
                      },
                    )
                  : GlCompactPill(
                      label: l10n.clearPhotos,
                      outlined: true,
                      onTap: () {
                        setState(() => _manageMode = false);
                        widget.onClear();
                      },
                    ))
            else
              (MediaQuery.textScalerOf(context).scale(1.0) >= 1.75
                  ? GlIconButton(
                      icon: Icons.add,
                      tooltip: l10n.importPhotos,
                      onPressed: widget.onImport,
                    )
                  : GlCompactPill(
                      label: l10n.collageImportShort,
                      icon: Icons.add,
                      outlined: true,
                      onTap: widget.onImport,
                    )),
          ],
        ),
        Expanded(
          child: photos.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(GlSpace.lg),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          l10n.emptyLibraryBody,
                          textAlign: TextAlign.center,
                          style: GlType.caption.copyWith(color: p.ink3),
                        ),
                        const SizedBox(height: GlSpace.md),
                        GlButton(
                          label: l10n.importPhotos,
                          icon: Icons.add_photo_alternate_outlined,
                          onPressed: widget.onImport,
                        ),
                      ],
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final double w = constraints.maxWidth;
                    final int cols = w >= GlBreakpoint.contactGrid5
                        ? 5
                        : (w >= GlBreakpoint.contactGrid4 ? 4 : 3);
                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        GlSpace.md,
                        GlSpace.sm,
                        GlSpace.md,
                        GlSpace.sm,
                      ),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        crossAxisSpacing: GlSpace.sm,
                        mainAxisSpacing: GlSpace.sm,
                        childAspectRatio: 4 / 3,
                      ),
                      itemCount: photos.length,
                      itemBuilder: (BuildContext context, int index) {
                        final PhotoItem photo = photos[index];
                        final int orderPos = activeCollage.indexOf(photo);
                        final int? maxSlots = controller.collageMaxSlots;
                        final bool slotsFull =
                            maxSlots != null &&
                            activeCollage.length >= maxSlots;
                        return _ContactSheetTile(
                          key: ValueKey<PhotoItem>(photo),
                          index: index,
                          photo: photo,
                          orderNumber: orderPos >= 0 ? orderPos + 1 : null,
                          slotsFull: slotsFull,
                          manageMode: manageMode,
                          onToggle: () => _toggleCollagePhotoWithFeedback(
                            context,
                            controller,
                            index,
                          ),
                          onRemove: () => widget.onRemovePhoto(index),
                          onDropFrom: (int fromIndex) =>
                              controller.reorderPhoto(fromIndex, index),
                        );
                      },
                    );
                  },
                ),
        ),
        if (photos.isNotEmpty)
          Container(
            constraints: const BoxConstraints(minHeight: 28),
            padding: const EdgeInsets.symmetric(
              horizontal: GlSpace.md,
              vertical: GlSpace.xs,
            ),
            decoration: BoxDecoration(
              color: p.raised,
              border: Border(top: BorderSide(color: p.lineSoft)),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    manageMode ? l10n.collageManageHint : l10n.collageDirectHint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GlType.caption.copyWith(color: p.ink3),
                  ),
                ),
                const SizedBox(width: GlSpace.sm),
                Text(
                  photos.length.toString(),
                  style: GlType.numericSmall.copyWith(color: p.ink3),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ContactSheetTile extends StatelessWidget {
  const _ContactSheetTile({
    super.key,
    required this.index,
    required this.photo,
    required this.orderNumber,
    this.slotsFull = false,
    required this.manageMode,
    required this.onToggle,
    required this.onRemove,
    required this.onDropFrom,
  });

  final int index;
  final PhotoItem photo;
  final int? orderNumber;
  final bool slotsFull;
  final bool manageMode;
  final VoidCallback onToggle;
  final VoidCallback onRemove;
  final ValueChanged<int> onDropFrom;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool active = orderNumber != null;

    Widget buildTileSurface({required bool dragHovered, bool ghost = false}) {
      return Opacity(
        opacity: ghost ? 0.30 : 1.0,
        child: Container(
          decoration: BoxDecoration(
            color: p.sunken,
            borderRadius: BorderRadius.circular(GlRadius.md),
            border: Border.all(
              color: dragHovered || active ? p.accent : p.lineSoft,
              width: dragHovered ? 2.0 : (active ? 1.5 : 1.0),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              RawImage(
                image: photo.previewThumbnail,
                fit: BoxFit.cover,
                opacity: AlwaysStoppedAnimation<double>(
                  active || manageMode ? 1.0 : (slotsFull ? 0.28 : 0.42),
                ),
              ),
              if (!ghost && !manageMode)
                Positioned.fill(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(onTap: onToggle),
                  ),
                ),
              IgnorePointer(
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Positioned(
                      top: GlSpace.xs,
                      left: GlSpace.xs,
                      child: active
                          ? Container(
                              constraints: const BoxConstraints(
                                minWidth: 24,
                                minHeight: 20,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: GlSpace.xs,
                                vertical: GlSpace.xxs,
                              ),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: GlPalette.dark.surface.withValues(
                                  alpha: 0.78,
                                ),
                                borderRadius: BorderRadius.circular(
                                  GlRadius.xs,
                                ),
                              ),
                              child: Text(
                                orderNumber!.toString().padLeft(2, '0'),
                                style: GlType.micro.copyWith(
                                  height: 1.1,
                                  color: GlPalette.dark.ink,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const <FontFeature>[GlType.tabular],
                                ),
                              ),
                            )
                          : Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: GlPalette.dark.surface.withValues(
                                  alpha: 0.42,
                                ),
                                borderRadius: BorderRadius.circular(
                                  GlRadius.xs,
                                ),
                                border: Border.all(
                                  color: GlPalette.dark.ink.withValues(
                                    alpha: 0.65,
                                  ),
                                ),
                              ),
                            ),
                    ),
                    if (photo.isMotionPhoto)
                      Positioned(
                        left: GlSpace.xs,
                        bottom: GlSpace.xs,
                        child: GlMotionBadge(
                          size: GlIconSize.sm,
                          semanticLabel: l10n.motionLiveBadge,
                        ),
                      ),
                  ],
                ),
              ),
              if (manageMode && !ghost)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Semantics(
                    button: true,
                    label: l10n.deletePhoto,
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: onRemove,
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: context.density.tapTarget,
                          height: context.density.tapTarget,
                          child: Align(
                            alignment: Alignment.topRight,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                top: GlSpace.xs,
                                right: GlSpace.xs,
                              ),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: p.danger,
                                  shape: BoxShape.circle,
                                ),
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: Icon(
                                    Icons.close,
                                    size: GlIconSize.sm,
                                    color: p.dangerInk,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    if (manageMode) {
      return Semantics(
        label: photo.name,
        child: buildTileSurface(dragHovered: false),
      );
    }

    return Semantics(
      button: true,
      selected: active,
      label: photo.name,
      child: DragTarget<int>(
        onWillAcceptWithDetails: (DragTargetDetails<int> details) =>
            details.data != index,
        onAcceptWithDetails: (DragTargetDetails<int> details) =>
            onDropFrom(details.data),
        builder: (
          BuildContext context,
          List<int?> candidateData,
          List<dynamic> rejectedData,
        ) {
          final bool hovered = candidateData.isNotEmpty;
          return LongPressDraggable<int>(
            data: index,
            feedback: Material(
              color: Colors.transparent,
              elevation: 8,
              shadowColor: p.shadow,
              borderRadius: BorderRadius.circular(GlRadius.md),
              child: SizedBox(
                width: 104,
                height: 76,
                child: buildTileSurface(dragHovered: true),
              ),
            ),
            childWhenDragging: buildTileSurface(dragHovered: false, ghost: true),
            child: buildTileSurface(dragHovered: hovered),
          );
        },
      ),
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
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    // Keep bottom navigation strictly within Material 3's 3-5 destination cap.
    // Camera Screen controls live inside the Layout sheet on compact devices.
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
              (index: 2, icon: Icons.aspect_ratio_outlined, label: l10n.tabLayout, badge: null),
              (index: 3, icon: Icons.palette_outlined, label: l10n.tabBackground, badge: null),
            ],
            ComposeMode.watermark => <({int index, IconData icon, String label, String? badge})>[
              (index: 0, icon: Icons.text_fields, label: l10n.watermarkTabText, badge: null),
              (index: 1, icon: Icons.blur_on_outlined, label: l10n.watermarkTabBackdrop, badge: null),
              (index: 2, icon: Icons.crop_free_outlined, label: l10n.watermarkTabFrame, badge: null),
            ],
            ComposeMode.film => <({int index, IconData icon, String label, String? badge})>[
              (index: 0, icon: Icons.camera_roll_outlined, label: l10n.filmTabEdge, badge: null),
              (index: 1, icon: Icons.schedule_outlined, label: l10n.filmTabDateBack, badge: null),
              (index: 2, icon: Icons.flare_outlined, label: l10n.filmTabCraft, badge: null),
            ],
            ComposeMode.collage => <({int index, IconData icon, String label, String? badge})>[
              (index: 0, icon: Icons.grid_view_outlined, label: l10n.collageTabTemplate, badge: null),
              (index: 1, icon: Icons.space_dashboard_outlined, label: l10n.collageTabLayout, badge: null),
              (index: 2, icon: Icons.palette_outlined, label: l10n.collageTabStyle, badge: null),
            ],
          },
        ];

    return Material(
      color: p.surface,
      child: Container(
        padding: EdgeInsets.fromLTRB(safe.left, 0, safe.right, safe.bottom),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.line)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: GlSize.dockHeight),
          child: Row(
            children: items.map((({int index, IconData icon, String label, String? badge}) item) {
              final bool selected = activeSheet == item.index;
              final String semanticLabel = item.badge != null
                  ? '${item.label} (${item.badge})'
                  : item.label;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: selected,
                  onTap: () => onTapItem(item.index),
                  excludeSemantics: true,
                  label: semanticLabel,
                  child: InkWell(
                    mouseCursor: SystemMouseCursors.click,
                    onTap: () => onTapItem(item.index),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: GlSize.dockHeight,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          if (selected)
                            Positioned(
                              top: 0,
                              child: Container(
                                width: GlSpace.xl,
                                height: GlSpace.xxs,
                                decoration: BoxDecoration(
                                  color: p.accent,
                                  borderRadius: const BorderRadius.vertical(
                                    bottom: Radius.circular(GlRadius.xs),
                                  ),
                                ),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: GlSpace.xxs,
                              vertical: GlSpace.xs,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: <Widget>[
                                    Icon(
                                      item.icon,
                                      size: GlIconSize.touch,
                                      color: selected ? p.accent : p.ink2,
                                    ),
                                    if (item.badge != null)
                                      Positioned(
                                        right: -12,
                                        top: -4,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: GlSpace.xs,
                                            vertical: GlSpace.xxs,
                                          ),
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? p.accent
                                                : p.sunken,
                                            borderRadius: BorderRadius.circular(
                                              GlRadius.xs,
                                            ),
                                            border: selected
                                                ? null
                                                : Border.all(color: p.line),
                                          ),
                                          child: Text(
                                            item.badge!,
                                            style: GlType.micro.copyWith(
                                              height: 1.1,
                                              color: selected
                                                  ? p.onAccent
                                                  : p.ink2,
                                              fontFeatures: const <FontFeature>[
                                                GlType.tabular,
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: GlSpace.xs),
                                Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GlType.captionSmall.copyWith(
                                    color: selected ? p.accentText : p.ink2,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ),
            );
          }).toList(growable: false),
        ),
      ),
    ),
    );
  }
}
