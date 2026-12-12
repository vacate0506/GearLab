part of 'editor_page.dart';

// ---------------------------------------------------------------------------
// Panes
// ---------------------------------------------------------------------------

String _photoMetaLabel(PhotoItem photo, AppLocalizations l10n) {
  final String modelLabel;
  if (photo.style.mode == ComposeMode.watermark) {
    final List<String> lines = resolveWatermarkTextLines(
      settings: photo.style.watermark,
      exif: photo.exif,
    );
    modelLabel = lines.isNotEmpty ? lines.first : l10n.stageFooterWatermark;
  } else {
    modelLabel = CameraCatalog.find(photo.style.cameraId).model;
  }
  return l10n.photoMeta(modelLabel, photo.sourceHeight, photo.sourceWidth);
}

class _LibraryPane extends StatelessWidget {
  const _LibraryPane({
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
    final bool isCollage = controller.currentStyle.mode == ComposeMode.collage;
    final bool isSlice =
        isCollage && controller.currentStyle.collage.template.isSlice;
    final bool isMultiCollage = isCollage && !isSlice;
    final List<PhotoItem> activeCollage = controller.collagePhotos;
    final bool windowMode = isMultiCollage && controller.hasCollageWindowMode;
    return GlPane(
      header: GlPaneHeader(
        title: l10n.library,
        meta: isMultiCollage
            ? (windowMode
                  ? l10n.collageWindowCount(
                      activeCollage.length,
                      controller.collageMaxSlots!,
                    )
                  : l10n.collageSelectedCount(activeCollage.length))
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
          if (windowMode)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: GlSpace.md,
                vertical: GlSpace.xs,
              ),
              decoration: BoxDecoration(
                color: p.raised,
                border: Border(bottom: BorderSide(color: p.lineSoft)),
              ),
              child: Text(
                l10n.collageStartHint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GlType.caption.copyWith(color: p.ink3),
              ),
            ),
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
                : isMultiCollage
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
                          return MouseRegion(
                            cursor: SystemMouseCursors.grabbing,
                            child: Material(
                              color: p.raised,
                              elevation: 6,
                              shadowColor: p.shadow,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  GlRadius.sm,
                                ),
                                side: BorderSide(color: p.accent, width: 1.2),
                              ),
                              child: child,
                            ),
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
                        isStart: controller.collageStartPhotoIndex == index,
                        onStartFromHere: () =>
                            controller.setCollageStartIndex(index),
                        onToggle: () => controller.toggleCollagePhoto(index),
                        onRemove: () => onRemovePhoto(index),
                      );
                    },
                  )
                : ListView.builder(
                    padding: EdgeInsets.zero,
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
                            controller.currentStyle.mode ==
                                ComposeMode.collage &&
                            photo.isMotionPhoto,
                        motionBadgeLabel: l10n.motionLiveBadge,
                        onTap: () => controller.selectPhoto(index),
                        onRemove: () => onRemovePhoto(index),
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
                  Expanded(
                    child: Text(
                      l10n.dropHint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.caption.copyWith(color: p.ink3),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CollageStartBadge extends StatelessWidget {
  const _CollageStartBadge();

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: p.accent,
        borderRadius: BorderRadius.circular(GlRadius.xs),
      ),
      child: Text(
        AppLocalizations.of(context).collageStartBadge,
        style: GlType.micro.copyWith(
          height: 1.2,
          color: p.onAccent,
          fontWeight: FontWeight.w700,
        ),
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
    required this.isStart,
    required this.onStartFromHere,
    required this.onToggle,
    required this.onRemove,
  });

  final int index;
  final PhotoItem photo;
  final int? orderNumber;
  final bool isStart;
  final VoidCallback onStartFromHere;
  final VoidCallback onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final GlDensity d = context.density;
    final bool active = orderNumber != null;
    final double touchMin = d.touch ? d.tapTarget : 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 8, GlSpace.sm, 8),
      decoration: BoxDecoration(
        color: active
            ? p.accentSoft.withValues(alpha: 0.45)
            : Colors.transparent,
        border: Border(
          left: BorderSide(
            color: active ? p.accent : Colors.transparent,
            width: 2.5,
          ),
          bottom: BorderSide(color: p.lineSoft),
        ),
      ),
      child: Row(
        children: <Widget>[
          MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: ReorderableDragStartListener(
              index: index,
              child: Tooltip(
                message: l10n.collageDragHint,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: touchMin,
                    minHeight: touchMin,
                  ),
                  child: Container(
                    color: Colors.transparent,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: GlSpace.xxs,
                      vertical: GlSpace.sm,
                    ),
                    child: Icon(
                      Icons.drag_indicator,
                      size: 16,
                      color: p.lineStrong,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: GlSpace.xxs),
          Semantics(
            toggled: active,
            onTap: onToggle,
            excludeSemantics: true,
            label: active ? '${photo.name} #$orderNumber' : photo.name,
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                mouseCursor: SystemMouseCursors.click,
                customBorder: const CircleBorder(),
                onTap: onToggle,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: touchMin,
                    minHeight: touchMin,
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(GlSpace.xs),
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 22,
                          minHeight: 22,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: GlSpace.xs,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active ? p.accent : p.raised,
                          borderRadius: BorderRadius.circular(GlRadius.pill),
                          border: Border.all(
                            color: active ? p.accent : p.lineStrong,
                          ),
                        ),
                        child: Text(
                          active ? '$orderNumber' : '',
                          style: GlType.numericSmall.copyWith(
                            color: p.onAccent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: GlSpace.sm),
          Expanded(
            child: Semantics(
              button: true,
              selected: isStart,
              onTap: onStartFromHere,
              excludeSemantics: true,
              label: '${photo.name}, ${photo.sourceWidth} × ${photo.sourceHeight}',
              child: Material(
                type: MaterialType.transparency,
                borderRadius: BorderRadius.circular(GlRadius.sm),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  mouseCursor: SystemMouseCursors.click,
                  borderRadius: BorderRadius.circular(GlRadius.sm),
                  onTap: onStartFromHere,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: context.density.touch
                          ? context.density.tapTarget
                          : 40,
                    ),
                    child: Row(
                      children: <Widget>[
                    Opacity(
                      opacity: active ? 1.0 : 0.56,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(GlRadius.sm),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: Stack(
                            fit: StackFit.expand,
                            children: <Widget>[
                              RawImage(
                                image: photo.previewThumbnail,
                                fit: BoxFit.cover,
                              ),
                              if (photo.isMotionPhoto)
                                Positioned(
                                  right: 2,
                                  top: 2,
                                  child: GlMotionBadge(
                                    size: 11,
                                    semanticLabel: l10n.motionLiveBadge,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  photo.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GlType.label.copyWith(
                                    color: active ? p.ink : p.ink3,
                                    fontWeight: active
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (isStart) ...<Widget>[
                                const SizedBox(width: GlSpace.xs),
                                const _CollageStartBadge(),
                              ],
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '${photo.sourceWidth} × ${photo.sourceHeight}',
                            style: GlType.numericSmall.copyWith(color: p.ink3),
                          ),
                        ],
                      ),
                    ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (context.density.touch)
            GlIconButton(
              icon: Icons.close,
              tooltip: l10n.deletePhoto,
              size: 16,
              onPressed: onRemove,
            )
          else
            IconButton(
              onPressed: onRemove,
              tooltip: l10n.deletePhoto,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
              icon: Icon(Icons.close, size: 14, color: p.ink3),
            ),
        ],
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
    this.onRemovePhoto,
  });

  final GearLabController controller;
  final VoidCallback onImport;
  final VoidCallback? onClear;
  final ValueChanged<int>? onRemovePhoto;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool isMultiCollage =
        controller.currentStyle.mode == ComposeMode.collage &&
        !controller.currentStyle.collage.template.isSlice;
    final bool windowMode = isMultiCollage && controller.hasCollageWindowMode;
    final bool touch = context.density.touch;
    return Material(
      color: p.surface,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: touch ? 48 : 38),
        child: Padding(
          padding: const EdgeInsets.only(left: GlSpace.lg, right: GlSpace.sm),
          child: Row(
        children: <Widget>[
          Text(
            l10n.library,
            style: GlType.section.copyWith(color: p.ink),
          ),
          const SizedBox(width: 6),
          Text(
            windowMode
                ? l10n.collageWindowCount(
                    controller.collagePhotos.length,
                    controller.collageMaxSlots!,
                  )
                : controller.photos.length.toString().padLeft(2, '0'),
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
                      final ValueChanged<int>? remove = onRemovePhoto;
                      if (remove != null) {
                        remove(controller.selectedIndex);
                      } else {
                        controller.removePhoto(controller.selectedIndex);
                      }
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
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: SizedBox(
                  width: touch ? 48 : 32,
                  height: touch ? 48 : 32,
                  child: Icon(
                    Icons.delete_outline,
                    size: touch ? 18 : 16,
                    color: p.ink2,
                  ),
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
        ),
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
        constraints: const BoxConstraints(minHeight: 70),
        color: p.surface,
        padding: const EdgeInsets.symmetric(
          horizontal: GlSpace.lg,
          vertical: GlSpace.sm,
        ),
        alignment: Alignment.centerLeft,
        child: Text(
          AppLocalizations.of(context).emptyLibraryBody,
          style: GlType.caption.copyWith(color: p.ink3),
        ),
      );
    }
    final bool isMultiCollage =
        controller.currentStyle.mode == ComposeMode.collage &&
        !controller.currentStyle.collage.template.isSlice;
    final List<PhotoItem> activeCollage = isMultiCollage
        ? controller.collagePhotos
        : const <PhotoItem>[];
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
          final int orderPos = isMultiCollage
              ? activeCollage.indexOf(photo)
              : -1;
          final bool isStart =
              isMultiCollage && controller.collageStartPhotoIndex == index;
          return GlPhotoStripCard(
            index: index,
            thumbnail: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Opacity(
                  opacity: !isMultiCollage || orderPos >= 0 ? 1.0 : 0.52,
                  child: RawImage(
                    image: photo.previewThumbnail,
                    fit: BoxFit.cover,
                  ),
                ),
                if (isStart)
                  const Positioned(
                    right: 3,
                    bottom: 3,
                    child: _CollageStartBadge(),
                  ),
              ],
            ),
            selected: isMultiCollage
                ? orderPos >= 0
                : index == controller.selectedIndex,
            isMotionPhoto:
                controller.currentStyle.mode == ComposeMode.collage &&
                photo.isMotionPhoto,
            motionBadgeLabel: AppLocalizations.of(context).motionLiveBadge,
            onTap: () => isMultiCollage
                ? controller.setCollageStartIndex(index)
                : controller.selectPhoto(index),
            label: photo.name,
          );
        },
      ),
    );
  }
}
