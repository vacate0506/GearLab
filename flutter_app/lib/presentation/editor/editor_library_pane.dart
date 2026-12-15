part of 'editor_page.dart';

// ---------------------------------------------------------------------------
// Panes
// ---------------------------------------------------------------------------

String _photoMetaLabel(PhotoItem photo, AppLocalizations l10n) {
  final String modelLabel;
  if (photo.style.mode == ComposeMode.film) {
    modelLabel = FilmStockCatalog.of(
      photo.style.watermark.filmEdge.stock,
    ).displayName;
  } else if (photo.style.mode == ComposeMode.watermark) {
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

/// Toggles [index] in the active collage and announces slot-limit or
/// minimum-one guardrails instead of failing silently.
void _toggleCollagePhotoWithFeedback(
  BuildContext context,
  GearLabController controller,
  int index,
) {
  final CollageToggleResult result = controller.toggleCollagePhoto(index);
  if (result == CollageToggleResult.toggled) return;
  final AppLocalizations l10n = AppLocalizations.of(context);
  final String message = switch (result) {
    CollageToggleResult.slotLimitReached => l10n.collageSlotLimitReached(
      controller.collageMaxSlots ?? controller.collagePhotos.length,
    ),
    CollageToggleResult.minOneRequired => l10n.collageMinOnePhoto,
    CollageToggleResult.toggled => '',
  };
  if (message.isEmpty) return;
  final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        persist: false,
        duration: const Duration(milliseconds: 2600),
        content: Text(message),
      ),
    );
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
            size: GlIconSize.md,
            onPressed: controller.photos.isEmpty ? null : onClear,
          ),
          if (context.isLargeTextScale)
            GlIconButton(
              icon: Icons.add,
              tooltip: controller.platform.isMacOS
                  ? '${l10n.importPhotos} (⌘O)'
                  : (controller.platform.isWindows
                        ? '${l10n.importPhotos} (Ctrl+O)'
                        : l10n.importPhotos),
              size: GlIconSize.md,
              onPressed: onImport,
            )
          else
            GlCompactPill(
              label: l10n.collageImportShort,
              tooltip: controller.platform.isMacOS
                  ? '${l10n.importPhotos} (⌘O)'
                  : (controller.platform.isWindows
                        ? '${l10n.importPhotos} (Ctrl+O)'
                        : l10n.importPhotos),
              icon: Icons.add,
              outlined: true,
              onTap: onImport,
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
                    compact: true,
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
                      final int? maxSlots = controller.collageMaxSlots;
                      final bool slotsFull =
                          maxSlots != null && activeCollage.length >= maxSlots;
                      return _CollagePhotoRow(
                        key: ValueKey<PhotoItem>(photo),
                        index: index,
                        photo: photo,
                        orderNumber: orderPos >= 0 ? orderPos + 1 : null,
                        slotsFull: slotsFull,
                        isStart: controller.collageStartPhotoIndex == index,
                        onStartFromHere: () =>
                            controller.setCollageStartIndex(index),
                        onToggle: () => _toggleCollagePhotoWithFeedback(
                          context,
                          controller,
                          index,
                        ),
                        onMoveUp: index > 0
                            ? () => controller.reorderPhoto(index, index - 1)
                            : null,
                        onMoveDown: index < controller.photos.length - 1
                            ? () => controller.reorderPhoto(index, index + 1)
                            : null,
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
          if (controller.platform.supportsDrop && controller.photos.length < 3)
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
                  Icon(
                    Icons.file_download_outlined,
                    size: GlIconSize.sm,
                    color: p.ink3,
                  ),
                  const SizedBox(width: GlSpace.xs),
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
      padding: const EdgeInsets.symmetric(
        horizontal: GlSpace.xs,
        vertical: GlSpace.xxs,
      ),
      decoration: BoxDecoration(
        color: p.accent,
        borderRadius: BorderRadius.circular(GlRadius.xs),
      ),
      child: Text(
        AppLocalizations.of(context).collageStartBadge,
        style: GlType.micro.copyWith(
          height: 1.2,
          color: p.onAccent,
          fontWeight: FontWeight.w600,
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
    this.slotsFull = false,
    required this.isStart,
    required this.onStartFromHere,
    required this.onToggle,
    this.onMoveUp,
    this.onMoveDown,
    required this.onRemove,
  });

  final int index;
  final PhotoItem photo;
  final int? orderNumber;
  final bool slotsFull;
  final bool isStart;
  final VoidCallback onStartFromHere;
  final VoidCallback onToggle;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final GlDensity d = context.density;
    final bool active = orderNumber != null;
    final double touchMin = d.touch ? d.tapTarget : 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        GlSpace.xs,
        GlSpace.sm,
        GlSpace.sm,
        GlSpace.sm,
      ),
      decoration: BoxDecoration(
        color: active ? p.raised : Colors.transparent,
        border: Border(
          left: BorderSide(
            color: active ? p.accent : Colors.transparent,
            width: 2,
          ),
          bottom: BorderSide(color: p.lineSoft),
        ),
      ),
      child: Row(
        children: <Widget>[
          _CollageDragHandle(
            index: index,
            touchMin: touchMin,
            tooltip: l10n.collageDragHint,
            moveUpLabel: l10n.watermarkMoveUp,
            moveDownLabel: l10n.watermarkMoveDown,
            onMoveUp: onMoveUp,
            onMoveDown: onMoveDown,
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
                          minWidth: 24,
                          minHeight: 24,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: GlSpace.xs,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active ? p.ink : p.raised,
                          borderRadius: BorderRadius.circular(GlRadius.pill),
                          border: Border.all(
                            color: active
                                ? p.ink
                                : (slotsFull ? p.lineSoft : p.lineStrong),
                          ),
                        ),
                        child: Text(
                          active ? '$orderNumber' : '',
                          style: GlType.numericSmall.copyWith(
                            color: p.surface,
                            fontWeight: FontWeight.w600,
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
                    ClipRRect(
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
                              opacity: AlwaysStoppedAnimation<double>(
                                active ? 1.0 : 0.56,
                              ),
                            ),
                            if (photo.isMotionPhoto)
                              Positioned(
                                right: GlSpace.xxs,
                                top: GlSpace.xxs,
                                child: GlMotionBadge(
                                  size: GlIconSize.sm,
                                  semanticLabel: l10n.motionLiveBadge,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: GlSpace.sm),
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
                          const SizedBox(height: GlSpace.xxs),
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
          GlIconButton(
            icon: Icons.close,
            tooltip: l10n.deletePhoto,
            size: GlIconSize.md,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

class _CollageDragHandle extends StatefulWidget {
  const _CollageDragHandle({
    required this.index,
    required this.touchMin,
    required this.tooltip,
    required this.moveUpLabel,
    required this.moveDownLabel,
    this.onMoveUp,
    this.onMoveDown,
  });

  final int index;
  final double touchMin;
  final String tooltip;
  final String moveUpLabel;
  final String moveDownLabel;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  @override
  State<_CollageDragHandle> createState() => _CollageDragHandleState();
}

class _CollageDragHandleState extends State<_CollageDragHandle> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Semantics(
      label: widget.tooltip,
      customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
        CustomSemanticsAction(label: widget.moveUpLabel): ?widget.onMoveUp,
        CustomSemanticsAction(label: widget.moveDownLabel): ?widget.onMoveDown,
      },
      child: Focus(
        onFocusChange: (bool focused) {
          if (_focused != focused) setState(() => _focused = focused);
        },
        onKeyEvent: (FocusNode node, KeyEvent event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          if (event.logicalKey == LogicalKeyboardKey.arrowUp &&
              widget.onMoveUp != null) {
            widget.onMoveUp!();
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowDown &&
              widget.onMoveDown != null) {
            widget.onMoveDown!();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: ReorderableDragStartListener(
            index: widget.index,
            child: Tooltip(
              message: widget.tooltip,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: widget.touchMin,
                  minHeight: widget.touchMin,
                ),
                child: Container(
                  color: Colors.transparent,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: GlSpace.xxs,
                    vertical: GlSpace.sm,
                  ),
                  child: DecoratedBox(
                    decoration: _focused
                        ? BoxDecoration(
                            borderRadius: BorderRadius.circular(GlRadius.xs),
                            border: Border.all(color: p.focus, width: 1.5),
                          )
                        : const BoxDecoration(),
                    child: Padding(
                      padding: const EdgeInsets.all(GlSpace.xxs),
                      child: Icon(
                        Icons.drag_indicator,
                        size: GlIconSize.md,
                        color: _focused ? p.accent : p.lineStrong,
                      ),
                    ),
                  ),
                ),
              ),
            ),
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
    final bool isMultiCollage =
        controller.currentStyle.mode == ComposeMode.collage &&
        !controller.currentStyle.collage.template.isSlice;
    final bool windowMode = isMultiCollage && controller.hasCollageWindowMode;
    final bool touch = context.density.touch;
    return Material(
      color: p.surface,
      child: GlPaneHeader(
        title: l10n.library,
        meta: windowMode
            ? l10n.collageWindowCount(
                controller.collagePhotos.length,
                controller.collageMaxSlots!,
              )
            : (controller.photos.length == 1
                  ? l10n.allPhotosOne
                  : l10n.allPhotos(controller.photos.length)),
        actions: <Widget>[
          if (isMultiCollage && controller.photos.isNotEmpty)
            GlCompactPill(
              label: l10n.collageSelectReorder,
              icon: Icons.tune_outlined,
              outlined: true,
              onTap: () => _showMediumCollageManager(
                context,
                controller: controller,
                onRemovePhoto: onRemovePhoto,
              ),
            ),
          if (controller.photos.isNotEmpty)
            PopupMenuButton<_LibraryAction>(
              tooltip: MaterialLocalizations.of(context).showMenuTooltip,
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
                  width: touch ? context.density.tapTarget : GlSize.action,
                  height: touch ? context.density.tapTarget : GlSize.action,
                  child: Icon(
                    Icons.delete_outline,
                    size: touch ? GlIconSize.lg : GlIconSize.md,
                    color: p.ink2,
                  ),
                ),
              ),
            ),
          GlIconButton(
            icon: Icons.add,
            tooltip: l10n.importPhotos,
            size: GlIconSize.md,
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
        constraints: const BoxConstraints(minHeight: 72),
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
      height: 72,
      color: p.surface,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(
          horizontal: GlSpace.lg,
          vertical: GlSpace.sm,
        ),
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
            showIndexBadge: !isMultiCollage,
            thumbnail: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                RawImage(
                  image: photo.previewThumbnail,
                  fit: BoxFit.cover,
                  opacity: AlwaysStoppedAnimation<double>(
                    !isMultiCollage || orderPos >= 0 ? 1.0 : 0.52,
                  ),
                ),
                if (isMultiCollage && orderPos >= 0)
                  Positioned(
                    top: GlSpace.xs,
                    left: GlSpace.xs,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: GlSpace.xs,
                        vertical: GlSpace.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: GlPalette.dark.surface.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(GlRadius.xs),
                      ),
                      child: Text(
                        (orderPos + 1).toString().padLeft(2, '0'),
                        style: GlType.micro.copyWith(
                          color: GlPalette.dark.ink,
                          height: 1.1,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const <FontFeature>[GlType.tabular],
                        ),
                      ),
                    ),
                  ),
                if (isStart)
                  const Positioned(
                    right: GlSpace.xs,
                    bottom: GlSpace.xs,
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

Future<void> _showMediumCollageManager(
  BuildContext context, {
  required GearLabController controller,
  ValueChanged<int>? onRemovePhoto,
}) {
  if (context.useTouchSheet) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => _MediumCollageManagerBody(
        controller: controller,
        asBottomSheet: true,
        onRemovePhoto: onRemovePhoto,
      ),
    );
  }
  return showDialog<void>(
    context: context,
    builder: (BuildContext ctx) => _MediumCollageManagerBody(
      controller: controller,
      asBottomSheet: false,
      onRemovePhoto: onRemovePhoto,
    ),
  );
}

class _MediumCollageManagerBody extends StatefulWidget {
  const _MediumCollageManagerBody({
    required this.controller,
    required this.asBottomSheet,
    this.onRemovePhoto,
  });

  final GearLabController controller;
  final bool asBottomSheet;
  final ValueChanged<int>? onRemovePhoto;

  @override
  State<_MediumCollageManagerBody> createState() =>
      _MediumCollageManagerBodyState();
}

class _MediumCollageManagerBodyState extends State<_MediumCollageManagerBody> {
  String? _inlineNotice;
  Timer? _noticeTimer;

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }

  void _showInlineNotice(String message) {
    _noticeTimer?.cancel();
    setState(() => _inlineNotice = message);
    _noticeTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _inlineNotice = null);
    });
  }

  void _handleToggle(BuildContext context, int index) {
    final CollageToggleResult result = widget.controller.toggleCollagePhoto(
      index,
    );
    if (result == CollageToggleResult.toggled) {
      if (_inlineNotice != null) {
        _noticeTimer?.cancel();
        setState(() => _inlineNotice = null);
      }
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String message = switch (result) {
      CollageToggleResult.slotLimitReached => l10n.collageSlotLimitReached(
        widget.controller.collageMaxSlots ??
            widget.controller.collagePhotos.length,
      ),
      CollageToggleResult.minOneRequired => l10n.collageMinOnePhoto,
      CollageToggleResult.toggled => '',
    };
    if (message.isNotEmpty) _showInlineNotice(message);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final GearLabController controller = widget.controller;
    final double maxListHeight = math.min(
      420.0,
      MediaQuery.sizeOf(context).height * 0.56,
    );
    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext ctx, Widget? _) {
        final List<PhotoItem> activeCollage = controller.collagePhotos;
        final int? maxSlots = controller.collageMaxSlots;
        final bool slotsFull =
            maxSlots != null && activeCollage.length >= maxSlots;
        return GlDialogFrame(
          title: l10n.collageSelectReorder,
          description: maxSlots != null
              ? l10n.collageWindowCount(activeCollage.length, maxSlots)
              : l10n.collageSelectedCount(activeCollage.length),
          maxWidth: 480,
          scrollable: false,
          asBottomSheet: widget.asBottomSheet,
          showDragHandle: widget.asBottomSheet,
          onClose: () => Navigator.of(ctx).pop(),
          actions: <Widget>[
            GlButton(
              label: l10n.done,
              variant: GlButtonVariant.primary,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (_inlineNotice != null) ...<Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: GlSpace.md,
                    vertical: GlSpace.xs,
                  ),
                  decoration: BoxDecoration(
                    color: p.accentSoft,
                    borderRadius: BorderRadius.circular(GlRadius.sm),
                    border: Border.all(
                      color: p.accent.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Text(
                    _inlineNotice!,
                    style: GlType.caption.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(height: GlSpace.sm),
              ],
              SizedBox(
                height: maxListHeight,
                child: controller.photos.isEmpty
                    ? Center(
                        child: Text(
                          l10n.emptyLibraryBody,
                          style: GlType.caption.copyWith(color: p.ink3),
                        ),
                      )
                    : ReorderableListView.builder(
                        padding: EdgeInsets.zero,
                        buildDefaultDragHandles: false,
                        itemCount: controller.photos.length,
                        onReorderItem: controller.reorderPhoto,
                        itemBuilder: (BuildContext listCtx, int index) {
                          final PhotoItem photo = controller.photos[index];
                          final int orderPos = activeCollage.indexOf(photo);
                          return _CollagePhotoRow(
                            key: ValueKey<PhotoItem>(photo),
                            index: index,
                            photo: photo,
                            orderNumber: orderPos >= 0 ? orderPos + 1 : null,
                            slotsFull: slotsFull,
                            isStart: controller.collageStartPhotoIndex == index,
                            onStartFromHere: () =>
                                controller.setCollageStartIndex(index),
                            onToggle: () => _handleToggle(listCtx, index),
                            onMoveUp: index > 0
                                ? () =>
                                      controller.reorderPhoto(index, index - 1)
                                : null,
                            onMoveDown: index < controller.photos.length - 1
                                ? () =>
                                      controller.reorderPhoto(index, index + 1)
                                : null,
                            onRemove: () {
                              final ValueChanged<int>? remove =
                                  widget.onRemovePhoto;
                              if (remove != null) {
                                remove(index);
                              } else {
                                controller.removePhoto(index);
                              }
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
