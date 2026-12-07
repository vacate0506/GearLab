part of 'editor_page.dart';

class _StagePane extends StatelessWidget {
  const _StagePane({
    required this.controller,
    required this.onImport,
    this.minimalChrome = false,
  });

  final GearLabController controller;
  final VoidCallback onImport;
  final bool minimalChrome;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final PhotoItem? photo = controller.selectedPhoto;
    final ComposeMode mode = controller.currentStyle.mode;
    final bool isCollage = mode == ComposeMode.collage;
    final bool isSlice =
        isCollage && controller.currentStyle.collage.template.isSlice;
    final int sliceCount = controller.currentStyle.collage.template.sliceCount;
    final String dimensions = photo == null
        ? '—'
        : '${photo.sourceWidth} × ${photo.sourceHeight}';
    final Widget stageBody = photo == null
        ? GlEmptyState(
            icon: Icons.camera_outlined,
            title: l10n.emptyStageTitle,
            message: l10n.emptyStageBody,
            action: GlButton(
              label: l10n.importPhotos,
              icon: Icons.add_photo_alternate_outlined,
              variant: GlButtonVariant.primary,
              onPressed: onImport,
            ),
          )
        : _PosterStage(
            controller: controller,
            minimalChrome: minimalChrome,
          );

    if (minimalChrome) {
      final EdgeInsets safe = MediaQuery.paddingOf(context);
      final int liveCount = controller.activeCollageLiveCount;
      final bool showMotionPill = controller.activeCollageHasMotionPhoto;
      final String leftLabel;
      if (isSlice) {
        final String base = l10n.collageSliceBadge(sliceCount);
        leftLabel = liveCount > 0 ? '$base · ${l10n.motionLiveBadge}' : base;
      } else if (isCollage) {
        final String countStr =
            '${controller.collagePhotos.length.toString().padLeft(2, '0')}/${controller.photos.length.toString().padLeft(2, '0')}';
        leftLabel = liveCount > 0
            ? '$countStr · ${l10n.collageStageLiveCount(liveCount)}'
            : countStr;
      } else {
        leftLabel = l10n.currentOf(
          controller.selectedIndex + 1,
          controller.photos.length,
        );
      }
      return Container(
        color: p.canvas,
        child: Column(
          children: <Widget>[
            if (photo != null)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  GlSpace.md + safe.left,
                  GlSpace.xs,
                  GlSpace.md + safe.right,
                  0,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: context.density.touch
                        ? context.density.tapTarget
                        : 40,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Flexible(child: _StageBadge(label: leftLabel)),
                      if (showMotionPill || !isCollage || isSlice) ...<Widget>[
                        const SizedBox(width: GlSpace.sm),
                        if (showMotionPill)
                          Flexible(
                            child: ValueListenableBuilder<MotionPreviewSession>(
                              valueListenable: controller.motionPreview,
                              builder: (
                                BuildContext context,
                                MotionPreviewSession session,
                                Widget? _,
                              ) {
                                final bool playing = !session.isEmpty;
                                return _StageMotionPreviewPill(
                                  playing: playing,
                                  label: playing
                                      ? l10n.motionPreviewStop
                                      : l10n.motionPreviewPlay,
                                  onTap: () => controller.toggleMotionPreview(),
                                );
                              },
                            ),
                          )
                        else
                          Flexible(child: _StageBadge(label: dimensions)),
                      ],
                    ],
                  ),
                ),
              ),
            Expanded(child: stageBody),
          ],
        ),
      );
    }

    return Container(
      color: p.canvas,
      child: Column(
        children: <Widget>[
          Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(
              horizontal: GlSpace.lg,
              vertical: GlSpace.xs,
            ),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: p.line),
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(width: 5, height: 5, color: p.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GlType.section.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(width: GlSpace.sm),
                Text(
                  isSlice
                      ? '$dimensions · ${l10n.collageSliceBadge(sliceCount)}'
                      : isCollage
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
              constraints: const BoxConstraints(minHeight: 34),
              padding: const EdgeInsets.symmetric(
                horizontal: GlSpace.lg,
                vertical: GlSpace.xs,
              ),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: p.lineSoft)),
              ),
              child: Row(
                children: <Widget>[
                  Text(
                    isSlice
                        ? l10n.currentOf(
                            controller.selectedIndex + 1,
                            controller.photos.length,
                          )
                        : isCollage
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
                  Expanded(
                    child: Text(
                      (isCollage && !isSlice) ? '' : photo.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.caption.copyWith(color: p.ink3),
                    ),
                  ),
                  const SizedBox(width: GlSpace.sm),
                  Flexible(
                    child: Text(
                      switch (mode) {
                        ComposeMode.camera => l10n.stageFooterSplit,
                        ComposeMode.watermark => l10n.stageFooterWatermark,
                        ComposeMode.collage =>
                          isSlice
                              ? l10n.stageFooterSlice
                              : l10n.stageFooterCollage,
                      },
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.caption.copyWith(color: p.ink3),
                    ),
                  ),
                  const SizedBox(width: GlSpace.md),
                  Text(
                    l10n.stageFooterFormat,
                    style: GlType.numeric.copyWith(color: p.ink3),
                  ),
                  const SizedBox(width: GlSpace.md),
                  Text(
                    l10n.stageFooterWidth(controller.exportWidth),
                    style: GlType.numeric.copyWith(color: p.ink3),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GlType.numeric.copyWith(fontSize: 10.5, color: p.ink2),
        ),
      ),
    );
  }
}

class _PosterStage extends StatefulWidget {
  const _PosterStage({
    required this.controller,
    this.minimalChrome = false,
  });

  final GearLabController controller;
  final bool minimalChrome;

  @override
  State<_PosterStage> createState() => _PosterStageState();
}

class _PosterStageState extends State<_PosterStage> {
  bool _hover = false;
  int? _draggingCellIndex;
  Offset? _lastDoubleTapLocal;

  ui.Image? _blurredBackdrop;
  int? _blurredPhotoId;
  ({int photoId, int aspectKey, int blurKey})? _blurredKey;
  ({int photoId, int aspectKey, int blurKey})? _inFlightBlurKey;
  int _blurSeq = 0;

  @override
  void dispose() {
    _clearBlurredBackdrop();
    super.dispose();
  }

  ({ui.Image photo, WatermarkPlan plan, double bgBlur})? _pendingBlurRequest;

  void _clearBlurredBackdrop() {
    _blurSeq++;
    _inFlightBlurKey = null;
    _pendingBlurRequest = null;
    _blurredKey = null;
    _blurredPhotoId = null;
    _blurredBackdrop?.dispose();
    _blurredBackdrop = null;
  }

  void _ensureBlurredBackdrop({
    required ui.Image photo,
    required WatermarkPlan plan,
    required double bgBlur,
  }) {
    final ({int photoId, int aspectKey, int blurKey}) key = (
      photoId: identityHashCode(photo),
      aspectKey: (plan.aspect * 1000).round(),
      blurKey: (bgBlur * 100).round(),
    );
    if (_blurredKey == key || _inFlightBlurKey == key) return;
    // Coalesce high-frequency slider drags to at most one in-flight GPU blur
    // job plus the latest pending parameters.
    if (_inFlightBlurKey != null) {
      _pendingBlurRequest = (photo: photo, plan: plan, bgBlur: bgBlur);
      return;
    }
    _inFlightBlurKey = key;
    final int seq = ++_blurSeq;
    buildBlurredWatermarkBackdrop(
      photo: photo,
      plan: plan,
      bgBlur: bgBlur,
    ).then((ui.Image rendered) {
      if (!mounted || seq != _blurSeq) {
        rendered.dispose();
        return;
      }
      final ui.Image? previous = _blurredBackdrop;
      _blurredBackdrop = rendered;
      _blurredPhotoId = key.photoId;
      _blurredKey = key;
      _inFlightBlurKey = null;
      previous?.dispose();
      setState(() {});
      final ({ui.Image photo, WatermarkPlan plan, double bgBlur})? next =
          _pendingBlurRequest;
      _pendingBlurRequest = null;
      if (next != null) {
        _ensureBlurredBackdrop(
          photo: next.photo,
          plan: next.plan,
          bgBlur: next.bgBlur,
        );
      }
    }).catchError((Object _) {
      if (_inFlightBlurKey == key) _inFlightBlurKey = null;
      final ({ui.Image photo, WatermarkPlan plan, double bgBlur})? next =
          _pendingBlurRequest;
      _pendingBlurRequest = null;
      if (mounted && next != null) {
        _ensureBlurredBackdrop(
          photo: next.photo,
          plan: next.plan,
          bgBlur: next.bgBlur,
        );
      }
    });
  }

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
    if (photo == null) {
      if (_blurredBackdrop != null) _clearBlurredBackdrop();
      return const SizedBox.shrink();
    }
    final StyleSettings style = widget.controller.currentStyle;
    final ComposeMode mode = style.mode;
    final double aspect = photo.aspect;
    final bool touch = context.isTouchPlatform;
    final int index = widget.controller.selectedIndex;
    final int total = widget.controller.photos.length;
    final bool isSlice =
        mode == ComposeMode.collage && style.collage.template.isSlice;
    final bool supportsCellPan =
        mode == ComposeMode.collage && style.collage.template.supportsCellPan;
    final bool isLongStrip =
        mode == ComposeMode.collage && style.collage.template.isLongStrip;
    final bool showArrows = total > 1 && (mode != ComposeMode.collage || isSlice);
    final List<PhotoItem> collageItems = mode == ComposeMode.collage
        ? (isSlice ? <PhotoItem>[photo] : widget.controller.collagePhotos)
        : const <PhotoItem>[];
    final List<ui.Image> collageImages = mode == ComposeMode.collage
        ? collageItems.map((PhotoItem item) => item.image).toList(growable: false)
        : const <ui.Image>[];
    final List<double> collageAspects = mode == ComposeMode.collage
        ? collageItems.map((PhotoItem item) => item.aspect).toList(growable: false)
        : const <double>[];
    final double stageAspect;
    WatermarkPlan? watermarkProbe;
    switch (mode) {
      case ComposeMode.watermark:
        final int effectiveLineCount = resolveWatermarkEffectiveLineCount(
          settings: style.watermark,
          exif: photo.exif,
          fallbackTemplate: widget.controller.template,
        );
        watermarkProbe = WatermarkPlan.compute(
          outputWidth: 1000.0,
          photoAspect: aspect,
          settings: style.watermark,
          lineCount: effectiveLineCount,
        );
        stageAspect = watermarkProbe.aspect;
      case ComposeMode.collage:
        final CollagePlan plan = CollagePlan.compute(
          outputWidth: 1000.0,
          photoAspects: collageAspects,
          settings: style.collage,
        );
        stageAspect = plan.aspect;
      case ComposeMode.camera:
        stageAspect = aspect / 2;
    }

    final bool wantsBlurBackdrop =
        mode == ComposeMode.watermark &&
        style.watermark.bgStyle == WatermarkBgStyle.blur &&
        watermarkProbe != null;
    if (wantsBlurBackdrop) {
      _ensureBlurredBackdrop(
        photo: photo.image,
        plan: watermarkProbe,
        bgBlur: style.watermark.bgBlur,
      );
    } else if (_blurredBackdrop != null) {
      _clearBlurredBackdrop();
    }
    final ui.Image? activeBlurredBackdrop =
        wantsBlurBackdrop && _blurredPhotoId == identityHashCode(photo.image)
        ? _blurredBackdrop
        : null;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wideStrip =
            mode == ComposeMode.collage && stageAspect > 2.4;
        final double horizontalMargin = wideStrip
            ? (widget.minimalChrome ? 16 : 48)
            : (widget.minimalChrome ? 24 : 120);
        final double verticalMargin = widget.minimalChrome ? 20 : 74;
        final double maxWidth = math.max(80, constraints.maxWidth - horizontalMargin);
        final double maxHeight = math.max(120, constraints.maxHeight - verticalMargin);
        final double width = math.min(maxWidth, maxHeight * stageAspect);
        final double height = width / stageAspect;
        final CollagePlan? collageStagePlan =
            (supportsCellPan || widget.controller.activeCollageHasMotionPhoto)
            ? CollagePlan.compute(
                outputWidth: width,
                photoAspects: collageAspects,
                settings: style.collage,
              )
            : null;
        final CollagePlan? interactivePlan = supportsCellPan
            ? collageStagePlan
            : null;
        int? hitCellIndex(Offset localPos) {
          if (interactivePlan == null) return null;
          if (isSlice) return collageItems.isNotEmpty ? 0 : null;
          for (int i = 0; i < interactivePlan.cells.length; i++) {
            final CollageCell cell = interactivePlan.cells[i];
            if (cell.rect.contains(localPos) &&
                cell.photoIndex >= 0 &&
                cell.photoIndex < collageItems.length) {
              return i;
            }
          }
          return null;
        }

        Widget canvasWidget = AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[
            CameraCatalog.revision,
            widget.controller.stageRevision,
          ]),
          builder: (BuildContext context, Widget? child) {
            final TextStyle defaultText = DefaultTextStyle.of(context).style;
            final List<Offset> liveCollageAlignments = mode == ComposeMode.collage
                ? collageItems
                      .map((PhotoItem item) => style.collage.cropAlignFor(item.path))
                      .toList(growable: false)
                : const <Offset>[];
            return CustomPaint(
              painter: switch (mode) {
                ComposeMode.watermark => WatermarkPainter(
                  settings: style.watermark,
                  exif: photo.exif,
                  fallbackTemplate: widget.controller.template,
                  photo: photo.image,
                  preblurredBackdrop: activeBlurredBackdrop,
                  fontFamily: defaultText.fontFamily,
                  fontFamilyFallback: defaultText.fontFamilyFallback,
                ),
                ComposeMode.collage => CollagePainter(
                  settings: style.collage,
                  photos: collageImages,
                  cellAlignments: liveCollageAlignments,
                  activeCellIndex: supportsCellPan ? _draggingCellIndex : null,
                  fontFamily: defaultText.fontFamily,
                  fontFamilyFallback: defaultText.fontFamilyFallback,
                ),
                ComposeMode.camera => PosterPainter(
                  style: style,
                  template: widget.controller.template,
                  photo: photo.image,
                  camera: CameraCatalog.images[widget.controller.template.id],
                  fontFamily: defaultText.fontFamily,
                  fontFamilyFallback: defaultText.fontFamilyFallback,
                ),
              },
            );
          },
        );
        if (mode == ComposeMode.collage &&
            widget.controller.activeCollageHasMotionPhoto &&
            collageStagePlan != null) {
          final Widget staticCanvas = canvasWidget;
          canvasWidget = ValueListenableBuilder<MotionPreviewSession>(
            valueListenable: widget.controller.motionPreview,
            builder: (
              BuildContext context,
              MotionPreviewSession session,
              Widget? _,
            ) {
              if (session.isEmpty) return staticCanvas;
              return Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  staticCanvas,
                  IgnorePointer(
                    child: ValueListenableBuilder<int>(
                      valueListenable: widget.controller.stageRevision,
                      builder: (BuildContext context, int _, Widget? _) {
                        return _MotionPreviewTextureLayer(
                          plan: collageStagePlan,
                          settings: style.collage,
                          items: collageItems,
                          session: session,
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          );
        }
        if (supportsCellPan && interactivePlan != null) {
          canvasWidget = MouseRegion(
            cursor: _draggingCellIndex != null
                ? SystemMouseCursors.grabbing
                : SystemMouseCursors.grab,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (DragStartDetails details) {
                if (widget.controller.isMotionPreviewActive) {
                  widget.controller.stopMotionPreview();
                }
                final int? hit = hitCellIndex(details.localPosition);
                if (hit != _draggingCellIndex) {
                  setState(() => _draggingCellIndex = hit);
                }
              },
              onPanUpdate: (DragUpdateDetails details) {
                final int? idx = _draggingCellIndex;
                if (idx == null) return;
                final PhotoItem target;
                final Size cellSize;
                if (isSlice) {
                  if (collageItems.isEmpty) return;
                  target = collageItems.first;
                  cellSize = interactivePlan.size;
                } else {
                  if (idx < 0 || idx >= interactivePlan.cells.length) return;
                  final CollageCell cell = interactivePlan.cells[idx];
                  if (cell.photoIndex < 0 ||
                      cell.photoIndex >= collageItems.length) {
                    return;
                  }
                  target = collageItems[cell.photoIndex];
                  cellSize = cell.rect.size;
                }
                final Offset next = panCropAlignment(
                  current: style.collage.cropAlignFor(target.path),
                  dragDelta: details.delta,
                  photoSize: Size(
                    target.image.width.toDouble(),
                    target.image.height.toDouble(),
                  ),
                  cellSize: cellSize,
                );
                widget.controller.setCollageCellCropAlign(target.path, next);
              },
              onPanEnd: (_) {
                if (_draggingCellIndex != null) {
                  setState(() => _draggingCellIndex = null);
                }
              },
              onPanCancel: () {
                if (_draggingCellIndex != null) {
                  setState(() => _draggingCellIndex = null);
                }
              },
              onDoubleTapDown: (TapDownDetails details) {
                _lastDoubleTapLocal = details.localPosition;
              },
              onDoubleTap: () {
                final Offset? pos = _lastDoubleTapLocal;
                if (pos == null) return;
                final int? hit = hitCellIndex(pos);
                if (hit == null) return;
                final PhotoItem target;
                if (isSlice) {
                  if (collageItems.isEmpty) return;
                  target = collageItems.first;
                } else {
                  if (hit < 0 || hit >= interactivePlan.cells.length) return;
                  final CollageCell cell = interactivePlan.cells[hit];
                  if (cell.photoIndex < 0 ||
                      cell.photoIndex >= collageItems.length) {
                    return;
                  }
                  target = collageItems[cell.photoIndex];
                }
                widget.controller.setCollageCellCropAlign(
                  target.path,
                  Offset.zero,
                );
              },
              child: canvasWidget,
            ),
          );
        }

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
              child: canvasWidget,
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
              if (isLongStrip)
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
              if (!widget.minimalChrome &&
                  widget.controller.activeCollageHasMotionPhoto)
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: ValueListenableBuilder<MotionPreviewSession>(
                    valueListenable: widget.controller.motionPreview,
                    builder: (
                      BuildContext context,
                      MotionPreviewSession session,
                      Widget? _,
                    ) {
                      final bool playing = !session.isEmpty;
                      return _StageMotionPreviewPill(
                        playing: playing,
                        label: playing
                            ? l10n.motionPreviewStop
                            : l10n.motionPreviewPlay,
                        onTap: () => widget.controller.toggleMotionPreview(),
                      );
                    },
                  ),
                ),
              if (showArrows) ...<Widget>[
                Positioned(
                  left: 6 + (widget.minimalChrome ? MediaQuery.paddingOf(context).left : 0),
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
                  right: 6 + (widget.minimalChrome ? MediaQuery.paddingOf(context).right : 0),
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

class _MotionPreviewTextureLayer extends StatelessWidget {
  const _MotionPreviewTextureLayer({
    required this.plan,
    required this.settings,
    required this.items,
    required this.session,
  });

  final CollagePlan plan;
  final CollageSettings settings;
  final List<PhotoItem> items;
  final MotionPreviewSession session;

  @override
  Widget build(BuildContext context) {
    if (settings.template.isSlice) {
      if (items.isEmpty) return const SizedBox.shrink();
      final PhotoItem item = items.first;
      final String? vp = item.motionPhoto?.videoPath;
      final int? texId = vp == null ? null : session.textureIds[vp];
      if (texId == null) return const SizedBox.shrink();
      final Size texSize =
          session.sizes[vp] ??
          Size(
            item.sourceWidth.toDouble(),
            item.sourceHeight.toDouble(),
          );
      final Offset align = settings.cropAlignFor(item.path);
      return ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          alignment: Alignment(align.dx, align.dy),
          child: SizedBox(
            width: texSize.width,
            height: texSize.height,
            child: Texture(textureId: texId),
          ),
        ),
      );
    }

    return Stack(
      children: <Widget>[
        for (final CollageCell cell in plan.cells)
          if (cell.photoIndex >= 0 && cell.photoIndex < items.length)
            Builder(
              builder: (BuildContext context) {
                final PhotoItem item = items[cell.photoIndex];
                final String? vp = item.motionPhoto?.videoPath;
                final int? texId = vp == null ? null : session.textureIds[vp];
                if (texId == null) return const SizedBox.shrink();
                final Size texSize =
                    session.sizes[vp] ??
                    Size(
                      item.sourceWidth.toDouble(),
                      item.sourceHeight.toDouble(),
                    );
                final Offset align = settings.cropAlignFor(item.path);
                return Positioned.fromRect(
                  rect: cell.rect,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(plan.cornerRadius),
                    child: FittedBox(
                      fit: BoxFit.cover,
                      alignment: Alignment(align.dx, align.dy),
                      child: SizedBox(
                        width: texSize.width,
                        height: texSize.height,
                        child: Texture(textureId: texId),
                      ),
                    ),
                  ),
                );
              },
            ),
      ],
    );
  }
}

class _StageMotionPreviewPill extends StatelessWidget {
  const _StageMotionPreviewPill({
    required this.playing,
    required this.label,
    required this.onTap,
  });

  final bool playing;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final GlDensity d = context.density;
    final bool touch = d.touch;
    final Color bg = playing ? p.accent : p.raised;
    final Color fg = playing ? p.onAccent : p.ink;
    final Widget pill = Material(
      color: bg,
      shape: StadiumBorder(
        side: BorderSide(color: playing ? p.accent : p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: touch ? 32 : d.controlHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: GlSpace.md,
              vertical: GlSpace.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  playing
                      ? Icons.stop_circle_outlined
                      : Icons.motion_photos_on_rounded,
                  size: 16,
                  color: fg,
                ),
                const SizedBox(width: GlSpace.xs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GlType.caption.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final Widget interactive = !touch
        ? pill
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: d.tapTarget),
              child: Center(widthFactor: 1.0, child: pill),
            ),
          );
    return Semantics(
      button: true,
      toggled: playing,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: interactive,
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
    final bool touch = context.density.touch;
    final double size = touch ? 48 : 36;
    final bool shown = widget.visible && widget.enabled;
    return IgnorePointer(
      ignoring: !shown,
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: context.glDuration(GlDuration.fast),
        child: Semantics(
          button: true,
          enabled: shown,
          label: widget.tooltip,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hover = true),
            onExit: (_) => setState(() => _hover = false),
            child: Tooltip(
              message: widget.tooltip,
              waitDuration: const Duration(milliseconds: 450),
              child: Material(
                color: p.raised,
                elevation: 4,
                shadowColor: p.shadow,
                shape: CircleBorder(
                  side: BorderSide(color: _hover ? p.lineStrong : p.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  mouseCursor: SystemMouseCursors.click,
                  onTap: widget.onPressed,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: size,
                    height: size,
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
        ),
      ),
    );
  }
}
