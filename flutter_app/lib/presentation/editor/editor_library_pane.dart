part of 'editor_page.dart';

// ---------------------------------------------------------------------------
// Panes
// ---------------------------------------------------------------------------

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
    return GlPane(
      header: GlPaneHeader(
        title: l10n.library,
        meta: isMultiCollage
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
                        onRemove: () => onRemovePhoto(index),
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
              Semantics(
                button: true,
                selected: active,
                label: photo.name,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onToggle,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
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
                ),
              ),
              const SizedBox(width: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(GlRadius.sm),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: RawImage(
                    image: photo.previewThumbnail,
                    fit: BoxFit.cover,
                  ),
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
                      '${photo.sourceWidth} × ${photo.sourceHeight}',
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
                      RawImage(
                        image: photo.previewThumbnail,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        child: Semantics(
                          button: true,
                          selected: active,
                          label: photo.name,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onToggle,
                            child: SizedBox(
                              width: 34,
                              height: 34,
                              child: Align(
                                alignment: Alignment.topLeft,
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 5, left: 5),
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
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Semantics(
                          button: true,
                          label: AppLocalizations.of(context).deletePhoto,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onRemove,
                            child: const SizedBox(
                              width: 34,
                              height: 34,
                              child: Align(
                                alignment: Alignment.topRight,
                                child: Padding(
                                  padding: EdgeInsets.only(top: 5, right: 5),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: Color(0x8C171411),
                                      shape: BoxShape.circle,
                                    ),
                                    child: SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: Icon(
                                        Icons.close,
                                        size: 13,
                                        color: Colors.white,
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
            thumbnail: RawImage(
              image: photo.previewThumbnail,
              fit: BoxFit.cover,
            ),
            selected: index == controller.selectedIndex,
            onTap: () => controller.selectPhoto(index),
            label: photo.name,
          );
        },
      ),
    );
  }
}
