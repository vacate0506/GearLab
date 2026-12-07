part of 'editor_page.dart';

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
    required this.onRemovePhoto,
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
  final ValueChanged<int> onRemovePhoto;
  final VoidCallback onPreferences;

  @override
  Widget build(BuildContext context) {
    final bool multiCollagePhotoSheet =
        activeSheet != null &&
        activeSheet! < 0 &&
        controller.currentStyle.mode == ComposeMode.collage &&
        !controller.currentStyle.collage.template.isSlice;
    final EdgeInsets padding = MediaQuery.paddingOf(context);
    final bool keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double availH = constraints.maxHeight;
        final bool showDock = !keyboardVisible;
        final double chromeReserve =
            padding.top + 60.0 + (showDock ? padding.bottom + 64.0 : 0.0);
        final double bodyBudget = math.max(0.0, availH - chromeReserve);
        // Keep enough stage preview when tall, but yield gracefully to the
        // sheet when the soft keyboard or landscape viewport shrinks height.
        const double kMinSheetHeight = 128.0;
        final double minStage = keyboardVisible
            ? math.min(48.0, bodyBudget * 0.16)
            : math.min(120.0, bodyBudget * 0.34);
        final double maxSheet = math.max(0.0, bodyBudget - minStage);
        final bool hideStageForSheet =
            activeSheet != null &&
            (keyboardVisible ? maxSheet < kMinSheetHeight : (maxSheet < kMinSheetHeight && bodyBudget >= kMinSheetHeight));
        final double effectiveBudget = hideStageForSheet
            ? bodyBudget
            : maxSheet;
        final double preferredSheet = multiCollagePhotoSheet
            ? (availH * 0.44).clamp(296.0, 388.0)
            : (availH * 0.48).clamp(220.0, 440.0);
        final bool keepSheetOpen =
            activeSheet != null &&
            (keyboardVisible || effectiveBudget >= 96.0);
        final double sheetHeight = keepSheetOpen
            ? math.min(preferredSheet, effectiveBudget)
            : 0.0;
        return Column(
          children: <Widget>[
            _AndroidTopBar(
              controller: controller,
              onExport: onExport,
              onReset: onReset,
              onPreferences: onPreferences,
            ),
            if (!hideStageForSheet)
              Expanded(
                child: _StagePane(
                  controller: controller,
                  onImport: onImport,
                  minimalChrome: true,
                ),
              ),
            if (keepSheetOpen)
              hideStageForSheet
                  ? Expanded(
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
                        onRemovePhoto: onRemovePhoto,
                        onReset: onReset,
                        onCollapse: onCollapseSheet,
                      ),
                    )
                  : SizedBox(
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
                        onRemovePhoto: onRemovePhoto,
                        onReset: onReset,
                        onCollapse: onCollapseSheet,
                      ),
                    ),
            if (showDock)
              _AndroidDock(
                controller: controller,
                activeSheet: activeSheet,
                onTapItem: onToggleSheet,
              ),
          ],
        );
      },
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
    final bool canExport = controller.photos.isNotEmpty;
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
        GlSpace.md + safe.left,
        safe.top + 6,
        GlSpace.md + safe.right,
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
          const SizedBox(width: GlSpace.sm),
          Material(
            color: p.raised,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(GlRadius.sm),
              side: BorderSide(color: p.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: PopupMenuButton<_AndroidMenuAction>(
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
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(Icons.more_vert, size: 20, color: p.ink2),
                ),
              ),
            ),
          ),
          const SizedBox(width: GlSpace.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: FilledButton(
              onPressed: canExport ? () => onExport(null) : null,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: GlSpace.md),
                minimumSize: const Size(0, 48),
              ),
              child: Text(
                _exportActionLabel(controller, l10n),
                style: GlType.button.copyWith(fontSize: 12.5),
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
    required this.onRemovePhoto,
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
  final ValueChanged<int> onRemovePhoto;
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
    final bool isMultiCollagePhotoSheet =
        sheetIndex < 0 &&
        mode == ComposeMode.collage &&
        !controller.currentStyle.collage.template.isSlice;
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    return Container(
      padding: EdgeInsets.only(left: safe.left, right: safe.right),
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
      child: isMultiCollagePhotoSheet
          ? _AndroidCollageContactSheet(
              controller: controller,
              onImport: onImport,
              onClear: onClear,
              onRemovePhoto: onRemovePhoto,
              onCollapse: onCollapse,
            )
          : Column(
              children: <Widget>[
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragEnd: (DragEndDetails details) {
                    if ((details.primaryVelocity ?? 0) > 220) {
                      onCollapse();
                    }
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const SizedBox(height: GlSpace.sm),
                      Container(
                        width: 32,
                        height: 4,
                        decoration: BoxDecoration(
                          color: p.lineStrong.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.only(
                          left: GlSpace.md,
                          right: GlSpace.xs,
                        ),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: p.line)),
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                _sheetTitle(l10n, mode),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GlType.section.copyWith(color: p.ink),
                              ),
                            ),
                            if (sheetIndex >= 0 && mode != ComposeMode.collage) ...<Widget>[
                              const SizedBox(width: GlSpace.sm),
                              _SheetHeaderPill(
                                label: l10n.syncAll,
                                selected: controller.syncAll,
                                toggled: true,
                                showStatusDot: true,
                                onTap: () => controller.setSyncAll(!controller.syncAll),
                              ),
                              const SizedBox(width: GlSpace.xs),
                              GlIconButton(
                                icon: Icons.restart_alt,
                                tooltip: l10n.reset,
                                onPressed: onReset,
                              ),
                            ],
                            GlIconButton(
                              icon: Icons.keyboard_arrow_down,
                              tooltip: l10n.dockCollapse,
                              size: 20,
                              onPressed: onCollapse,
                            ),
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
                          onRemovePhoto: onRemovePhoto,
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
    required this.onRemovePhoto,
  });

  final GearLabController controller;
  final VoidCallback onImport;
  final VoidCallback onClear;
  final ValueChanged<int> onRemovePhoto;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;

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
                        photo.sourceHeight,
                        photo.sourceWidth,
                      ),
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
                ),
        ),
      ],
    );
  }
}

class _AndroidCollageContactSheet extends StatefulWidget {
  const _AndroidCollageContactSheet({
    required this.controller,
    required this.onImport,
    required this.onClear,
    required this.onRemovePhoto,
    required this.onCollapse,
  });

  final GearLabController controller;
  final VoidCallback onImport;
  final VoidCallback onClear;
  final ValueChanged<int> onRemovePhoto;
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
        : '${activeCollage.length.toString().padLeft(2, '0')}/${photos.length.toString().padLeft(2, '0')}';

    return Column(
      children: <Widget>[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragEnd: (DragEndDetails details) {
            if ((details.primaryVelocity ?? 0) > 220) {
              widget.onCollapse();
            }
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(height: GlSpace.sm),
              Container(
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                  color: p.lineStrong.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Container(
                constraints: BoxConstraints(
                  minHeight: context.density.tapTarget,
                ),
                padding: const EdgeInsets.only(
                  left: GlSpace.md,
                  right: GlSpace.xs,
                ),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: p.line)),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              l10n.library,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GlType.section.copyWith(color: p.ink),
                            ),
                          ),
                          const SizedBox(width: GlSpace.sm),
                          Flexible(
                            child: Text(
                              countText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GlType.numeric.copyWith(
                                fontSize: 12,
                                color: p.ink3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (photos.isNotEmpty) ...<Widget>[
                      const SizedBox(width: GlSpace.xs),
                      _SheetHeaderPill(
                        label: manageMode ? l10n.done : l10n.collageManage,
                        selected: manageMode,
                        toggled: true,
                        onTap: () => setState(() => _manageMode = !manageMode),
                      ),
                    ],
                    const SizedBox(width: GlSpace.xs),
                    if (manageMode)
                      _SheetHeaderPill(
                        label: l10n.clearPhotos,
                        outlined: true,
                        onTap: () {
                          setState(() => _manageMode = false);
                          widget.onClear();
                        },
                      )
                    else
                      _SheetHeaderPill(
                        label: l10n.collageImportShort,
                        icon: Icons.add,
                        outlined: true,
                        onTap: widget.onImport,
                      ),
                    GlIconButton(
                      icon: Icons.keyboard_arrow_down,
                      tooltip: l10n.dockCollapse,
                      size: 20,
                      onPressed: widget.onCollapse,
                    ),
                  ],
                ),
              ),
            ],
          ),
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
                    final int cols = w >= 680 ? 5 : (w >= 520 ? 4 : 3);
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
                        return _ContactSheetTile(
                          key: ValueKey<PhotoItem>(photo),
                          index: index,
                          photo: photo,
                          orderNumber: orderPos >= 0 ? orderPos + 1 : null,
                          manageMode: manageMode,
                          onToggle: () => controller.toggleCollagePhoto(index),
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
                  photos.length.toString().padLeft(2, '0'),
                  style: GlType.numeric.copyWith(fontSize: 11, color: p.ink3),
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
    required this.manageMode,
    required this.onToggle,
    required this.onRemove,
    required this.onDropFrom,
  });

  final int index;
  final PhotoItem photo;
  final int? orderNumber;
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
              color: dragHovered
                  ? p.accent
                  : (active ? p.ink : p.lineSoft),
              width: dragHovered ? 2.0 : (active ? 1.5 : 1.0),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Opacity(
                opacity: active || manageMode ? 1.0 : 0.42,
                child: RawImage(
                  image: photo.previewThumbnail,
                  fit: BoxFit.cover,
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
                                minWidth: 22,
                                minHeight: 18,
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
                                style: GlType.numeric.copyWith(
                                  fontSize: 10,
                                  height: 1.1,
                                  color: GlPalette.dark.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          : Container(
                              width: 18,
                              height: 18,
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
                          size: 13,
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
                                  width: 22,
                                  height: 22,
                                  child: Icon(
                                    Icons.close,
                                    size: 14,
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
                height: 78,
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

/// Sleek 30dp stadium pill tailored for mobile bottom-sheet headers, wrapped
/// in a 48dp touch cushion so controls breathe vertically without sacrificing
/// tap ergonomics.
class _SheetHeaderPill extends StatelessWidget {
  const _SheetHeaderPill({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.toggled = false,
    this.outlined = false,
    this.showStatusDot = false,
    this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final bool toggled;
  final bool outlined;
  final bool showStatusDot;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final GlDensity d = context.density;
    final Color bg = selected
        ? p.accentSoft
        : (outlined ? p.raised : p.sunken);
    final Color fg = selected
        ? p.accentText
        : (outlined ? p.ink : p.ink2);
    final BorderSide side = selected
        ? BorderSide(color: p.accent.withValues(alpha: 0.55))
        : (outlined ? BorderSide(color: p.line) : BorderSide.none);

    final Widget pill = Material(
      color: bg,
      shape: StadiumBorder(side: side),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 30),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: GlSpace.md,
              vertical: GlSpace.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (showStatusDot) ...<Widget>[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: selected ? p.accent : p.lineStrong,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: GlSpace.xs),
                ] else if (icon != null) ...<Widget>[
                  Icon(icon, size: 14, color: fg),
                  const SizedBox(width: GlSpace.xs),
                ],
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GlType.caption.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      toggled: toggled ? selected : null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: d.tapTarget),
          child: Center(widthFactor: 1.0, child: pill),
        ),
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
              (index: 2, icon: Icons.aspect_ratio, label: l10n.tabLayout, badge: null),
              (index: 3, icon: Icons.palette_outlined, label: l10n.tabBackground, badge: null),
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

    return Material(
      color: p.surface,
      child: Container(
        padding: EdgeInsets.fromLTRB(safe.left, 0, safe.right, safe.bottom),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.line)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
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
                  excludeSemantics: true,
                  label: semanticLabel,
                  child: InkWell(
                  mouseCursor: SystemMouseCursors.click,
                  onTap: () => onTapItem(item.index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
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
