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
    final bool compactCollagePhotoStrip =
        activeSheet != null &&
        activeSheet! < 0 &&
        controller.currentStyle.mode == ComposeMode.collage;
    final EdgeInsets padding = MediaQuery.paddingOf(context);
    final bool keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double availH = constraints.maxHeight;
        final double chromeReserve =
            padding.top + 56.0 + padding.bottom + 64.0;
        final double bodyBudget = math.max(0.0, availH - chromeReserve);
        // Keep enough stage preview when tall, but yield gracefully to the
        // sheet when the soft keyboard or landscape viewport shrinks height.
        final double minStage = keyboardVisible
            ? math.min(56.0, bodyBudget * 0.20)
            : math.min(120.0, bodyBudget * 0.34);
        final double maxSheet = math.max(0.0, bodyBudget - minStage);
        final double preferredSheet = compactCollagePhotoStrip
            ? 204.0
            : (availH * 0.48).clamp(220.0, 440.0);
        final double sheetHeight = math.min(preferredSheet, maxSheet);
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
                onImport: onImport,
                compact: true,
                minimalChrome: true,
              ),
            ),
            if (activeSheet != null && sheetHeight > 0)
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
                  onRemovePhoto: onRemovePhoto,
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
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: p.raised,
                borderRadius: BorderRadius.circular(GlRadius.sm),
                border: Border.all(color: p.line),
              ),
              child: Icon(Icons.more_horiz, size: 18, color: p.ink2),
            ),
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: FilledButton(
              onPressed: canExport ? () => onExport(null) : null,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                isCollage
                    ? (controller.currentStyle.collage.template.isSlice
                          ? l10n.collageSliceCount(
                              controller
                                  .currentStyle
                                  .collage
                                  .template
                                  .sliceCount,
                            )
                          : l10n.collageExport)
                    : l10n.exportWork,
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
                  constraints: const BoxConstraints(minHeight: 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: GlSpace.md,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: p.line)),
                  ),
                  child: Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          _sheetTitle(l10n, mode),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GlType.section.copyWith(color: p.ink),
                        ),
                      ),
                      const Spacer(),
                      if (sheetIndex >= 0 && mode != ComposeMode.collage) ...<Widget>[
                        InkWell(
                          onTap: () => controller.setSyncAll(!controller.syncAll),
                          borderRadius: BorderRadius.circular(GlRadius.sm),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: GlSpace.sm,
                              vertical: GlSpace.xs,
                            ),
                            decoration: BoxDecoration(
                              color: controller.syncAll ? p.ink : p.raised,
                              borderRadius: BorderRadius.circular(GlRadius.sm),
                              border: Border.all(
                                color: controller.syncAll ? p.ink : p.line,
                              ),
                            ),
                            child: Text(
                              l10n.syncAll,
                              style: GlType.caption.copyWith(
                                color: controller.syncAll ? p.surface : p.ink3,
                                fontWeight: FontWeight.w500,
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
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          icon: Icon(Icons.restart_alt, size: 18, color: p.ink2),
                        ),
                      ],
                      const SizedBox(width: 2),
                      TextButton(
                        onPressed: onCollapse,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 36),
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
                            Icon(Icons.keyboard_arrow_down, size: 16, color: p.ink3),
                          ],
                        ),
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
    final bool isMultiCollage =
        controller.currentStyle.mode == ComposeMode.collage &&
        !controller.currentStyle.collage.template.isSlice;
    final List<PhotoItem> activeCollage = controller.collagePhotos;

    if (isMultiCollage) {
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
                        onRemove: () => onRemovePhoto(index),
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
                        photo.sourceHeight,
                        photo.sourceWidth,
                      ),
                      thumbnail: RawImage(
                        image: photo.previewThumbnail,
                        fit: BoxFit.cover,
                      ),
                      selected: index == controller.selectedIndex,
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
                label: semanticLabel,
                child: InkWell(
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
    );
  }
}
