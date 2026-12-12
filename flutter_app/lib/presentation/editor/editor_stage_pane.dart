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
                            child: _StageMotionPreviewToggle(
                              controller: controller,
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
                        ComposeMode.camera =>
                          photo.aspect < 0.99
                              ? _portraitSplitLabel(
                                  l10n,
                                  controller.currentStyle.portraitLayout,
                                )
                              : _landscapeSplitLabel(
                                  l10n,
                                  controller.currentStyle.landscapeLayout,
                                ),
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
                  const SizedBox(width: GlSpace.sm),
                  Flexible(
                    child: Text(
                      l10n.stageFooterFormat,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.numeric.copyWith(color: p.ink3),
                    ),
                  ),
                  const SizedBox(width: GlSpace.sm),
                  Flexible(
                    child: Text(
                      l10n.stageFooterWidth(controller.exportWidth),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.numeric.copyWith(color: p.ink3),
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
          style: GlType.numericSmall.copyWith(color: p.ink2),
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
  bool _draggingFilmCrop = false;
  Offset? _lastDoubleTapLocal;

  // Eyedropper sampling cache for 60fps drag picking on camera mode photo half.
  Uint8List? _sampleRgba;
  int? _samplePhotoId;
  int _sampleW = 0;
  int _sampleH = 0;
  bool _sampleLoading = false;
  Offset? _loupePos;
  Color? _loupeColor;
  Color? _eyedropperCommittedColor;
  Color? _eyedropperOriginColor;

  ui.Image? _blurredBackdrop;
  int? _blurredPhotoId;
  ({int photoId, int aspectKey, int blurKey})? _blurredKey;
  ({int photoId, int aspectKey, int blurKey})? _inFlightBlurKey;
  int _blurSeq = 0;

  ui.Image? _posterBlurredBackdrop;
  int? _posterBlurredPhotoId;
  ({int photoId, int aspectKey, int blurKey})? _posterBlurredKey;
  ({int photoId, int aspectKey, int blurKey})? _inFlightPosterBlurKey;
  int _posterBlurSeq = 0;

  void _clearSampleBytes({bool restoreOriginColor = false}) {
    final Color? origin = _eyedropperOriginColor;
    _sampleRgba = null;
    _samplePhotoId = null;
    _sampleW = 0;
    _sampleH = 0;
    _sampleLoading = false;
    _loupePos = null;
    _loupeColor = null;
    _eyedropperCommittedColor = null;
    _eyedropperOriginColor = null;
    if (restoreOriginColor && origin != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.controller.previewTopColor(origin);
      });
    }
  }

  @override
  void dispose() {
    _clearBlurredBackdrop();
    _clearPosterBlurredBackdrop();
    _clearSampleBytes();
    super.dispose();
  }

  ({ui.Image photo, WatermarkPlan plan, double bgBlur})? _pendingBlurRequest;
  ({ui.Image photo, PosterPlan plan, double bgBlur})? _pendingPosterBlurRequest;

  void _clearPosterBlurredBackdrop() {
    _posterBlurSeq++;
    _inFlightPosterBlurKey = null;
    _pendingPosterBlurRequest = null;
    _posterBlurredKey = null;
    _posterBlurredPhotoId = null;
    deferDisposeImage(_posterBlurredBackdrop);
    _posterBlurredBackdrop = null;
  }

  void _ensurePosterBlurredBackdrop({
    required ui.Image photo,
    required PosterPlan plan,
    required double bgBlur,
  }) {
    final ({int photoId, int aspectKey, int blurKey}) key = (
      photoId: identityHashCode(photo),
      aspectKey: (plan.cameraRect.width / math.max(1.0, plan.cameraRect.height) * 1000).round(),
      blurKey: (bgBlur * 100).round(),
    );
    if (_posterBlurredKey == key || _inFlightPosterBlurKey == key) return;
    if (_inFlightPosterBlurKey != null) {
      _pendingPosterBlurRequest = (photo: photo, plan: plan, bgBlur: bgBlur);
      return;
    }
    _inFlightPosterBlurKey = key;
    final int seq = ++_posterBlurSeq;
    buildBlurredPosterBackdrop(
      photo: photo,
      plan: plan,
      bgBlur: bgBlur,
    ).then((ui.Image rendered) {
      if (!mounted || seq != _posterBlurSeq) {
        rendered.dispose();
        return;
      }
      final ui.Image? previous = _posterBlurredBackdrop;
      _posterBlurredBackdrop = rendered;
      _posterBlurredPhotoId = key.photoId;
      _posterBlurredKey = key;
      _inFlightPosterBlurKey = null;
      deferDisposeImage(previous);
      setState(() {});
      final ({ui.Image photo, PosterPlan plan, double bgBlur})? next =
          _pendingPosterBlurRequest;
      _pendingPosterBlurRequest = null;
      if (next != null) {
        _ensurePosterBlurredBackdrop(
          photo: next.photo,
          plan: next.plan,
          bgBlur: next.bgBlur,
        );
      }
    }).catchError((Object _) {
      if (_inFlightPosterBlurKey == key) _inFlightPosterBlurKey = null;
      final ({ui.Image photo, PosterPlan plan, double bgBlur})? next =
          _pendingPosterBlurRequest;
      _pendingPosterBlurRequest = null;
      if (mounted && next != null) {
        _ensurePosterBlurredBackdrop(
          photo: next.photo,
          plan: next.plan,
          bgBlur: next.bgBlur,
        );
      }
    });
  }

  void _ensureSampleBytes(ui.Image photo) {
    final int pid = identityHashCode(photo);
    if (_samplePhotoId == pid && _sampleRgba != null) return;
    if (_sampleLoading && _samplePhotoId == pid) return;
    _samplePhotoId = pid;
    _sampleLoading = true;
    photo.toByteData(format: ui.ImageByteFormat.rawRgba).then((ByteData? data) {
      if (!mounted || _samplePhotoId != pid) return;
      _sampleLoading = false;
      if (data == null) return;
      _sampleRgba = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      _sampleW = photo.width;
      _sampleH = photo.height;
    }).catchError((Object _) {
      if (_samplePhotoId == pid) _sampleLoading = false;
    });
  }

  Color? _sampleColorAt(Offset localPos, Rect photoRect) {
    final Uint8List? rgba = _sampleRgba;
    if (rgba == null || _sampleW <= 0 || _sampleH <= 0) return null;
    if (!photoRect.contains(localPos)) return null;
    final double u = ((localPos.dx - photoRect.left) / photoRect.width).clamp(
      0.0,
      1.0,
    );
    final double v = ((localPos.dy - photoRect.top) / photoRect.height).clamp(
      0.0,
      1.0,
    );
    final int x = (u * (_sampleW - 1)).round().clamp(0, _sampleW - 1);
    final int y = (v * (_sampleH - 1)).round().clamp(0, _sampleH - 1);
    final int idx = (y * _sampleW + x) * 4;
    if (idx + 3 >= rgba.length) return null;
    return Color.fromARGB(255, rgba[idx], rgba[idx + 1], rgba[idx + 2]);
  }

  void _clearBlurredBackdrop() {
    _blurSeq++;
    _inFlightBlurKey = null;
    _pendingBlurRequest = null;
    _blurredKey = null;
    _blurredPhotoId = null;
    deferDisposeImage(_blurredBackdrop);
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
      deferDisposeImage(previous);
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
    final PhotoItem? photo = widget.controller.selectedPhoto;
    if (photo == null) {
      if (_blurredBackdrop != null || _inFlightBlurKey != null) {
        _clearBlurredBackdrop();
      }
      if (_posterBlurredBackdrop != null || _inFlightPosterBlurKey != null) {
        _clearPosterBlurredBackdrop();
      }
      if (_sampleRgba != null || _sampleLoading || _eyedropperOriginColor != null) {
        _clearSampleBytes(restoreOriginColor: true);
      }
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder<int>(
      valueListenable: widget.controller.stageRevision,
      builder: (BuildContext context, int _, Widget? _) {
        return _buildStageBody(context, photo);
      },
    );
  }

  Widget _buildStageBody(BuildContext context, PhotoItem photo) {
    final GlPalette p = context.gl;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StyleSettings style = widget.controller.currentStyle;
    final ComposeMode mode = style.mode;
    final double aspect = photo.aspect;
    final bool touch = context.density.touch;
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
    PosterPlan? posterProbe;
    switch (mode) {
      case ComposeMode.watermark:
        if (style.watermark.layout == WatermarkLayout.film) {
          final FilmEdgePlan filmProbe = FilmEdgePlan.compute(
            outputWidth: 1000.0,
            photoAspect: aspect,
            settings: style.watermark.filmEdge,
          );
          stageAspect = filmProbe.aspect;
        } else {
          final int effectiveLineCount = resolveWatermarkEffectiveLineCount(
            settings: style.watermark,
            exif: photo.exif,
          );
          watermarkProbe = WatermarkPlan.compute(
            outputWidth: 1000.0,
            photoAspect: aspect,
            settings: style.watermark,
            lineCount: effectiveLineCount,
          );
          stageAspect = watermarkProbe.aspect;
        }
      case ComposeMode.collage:
        final CollagePlan plan = CollagePlan.compute(
          outputWidth: 1000.0,
          photoAspects: collageAspects,
          settings: style.collage,
        );
        stageAspect = plan.aspect;
      case ComposeMode.camera:
        posterProbe = PosterPlan.forWidth(
          1000.0,
          aspect,
          landscapeLayout: style.landscapeLayout,
          portraitLayout: style.portraitLayout,
          portraitOrder: style.portraitOrder,
        );
        stageAspect = posterProbe.aspect;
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
    } else if (_blurredBackdrop != null || _inFlightBlurKey != null) {
      _clearBlurredBackdrop();
    }
    final ui.Image? activeBlurredBackdrop =
        wantsBlurBackdrop && _blurredPhotoId == identityHashCode(photo.image)
        ? _blurredBackdrop
        : null;

    final bool wantsPosterBlur =
        mode == ComposeMode.camera &&
        style.cameraBgStyle == CameraBgStyle.blur &&
        posterProbe != null;
    if (wantsPosterBlur) {
      _ensurePosterBlurredBackdrop(
        photo: photo.image,
        plan: posterProbe,
        bgBlur: style.cameraBgBlur,
      );
    } else if (_posterBlurredBackdrop != null || _inFlightPosterBlurKey != null) {
      _clearPosterBlurredBackdrop();
    }
    final ui.Image? activePosterBlurred =
        wantsPosterBlur && _posterBlurredPhotoId == identityHashCode(photo.image)
        ? _posterBlurredBackdrop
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
        final bool supportsFilmCropPan =
            mode == ComposeMode.watermark &&
            style.watermark.layout == WatermarkLayout.film &&
            style.watermark.filmEdge.format.forcedCropAspect != null &&
            (aspect - style.watermark.filmEdge.format.forcedCropAspect!).abs() >
                0.01;
        final FilmEdgePlan? filmStagePlan = supportsFilmCropPan
            ? FilmEdgePlan.compute(
                outputWidth: width,
                photoAspect: aspect,
                settings: style.watermark.filmEdge,
              )
            : null;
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
        ({PhotoItem target, Size cellSize})? resolvePanTarget(int idx) {
          if (interactivePlan == null) return null;
          if (isSlice) {
            return collageItems.isEmpty
                ? null
                : (target: collageItems.first, cellSize: interactivePlan.size);
          }
          if (idx < 0 || idx >= interactivePlan.cells.length) return null;
          final CollageCell cell = interactivePlan.cells[idx];
          if (cell.photoIndex < 0 || cell.photoIndex >= collageItems.length) {
            return null;
          }
          return (target: collageItems[cell.photoIndex], cellSize: cell.rect.size);
        }

        Widget canvasWidget = AnimatedBuilder(
          animation: CameraCatalog.revision,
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
                  photo: photo.image,
                  frameIndex: index,
                  filmCropDragging: _draggingFilmCrop,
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
                  exif: photo.exif,
                  preblurredBackdrop: activePosterBlurred,
                  bgImage: widget.controller.cameraBgImage,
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
                    child: _MotionPreviewTextureLayer(
                      plan: collageStagePlan,
                      settings: style.collage,
                      items: collageItems,
                      session: session,
                    ),
                  ),
                ],
              );
            },
          );
        }
        if (mode == ComposeMode.camera) {
          final PosterPlan stagePosterPlan = PosterPlan.forWidth(
            width,
            aspect,
            landscapeLayout: style.landscapeLayout,
            portraitLayout: style.portraitLayout,
            portraitOrder: style.portraitOrder,
          );
          final Widget baseCameraCanvas = canvasWidget;
          canvasWidget = ValueListenableBuilder<bool>(
            valueListenable: widget.controller.eyedropperActive,
            builder: (BuildContext context, bool picking, Widget? _) {
              if (!picking) {
                if (_sampleRgba != null ||
                    _sampleLoading ||
                    _eyedropperOriginColor != null) {
                  _clearSampleBytes(restoreOriginColor: true);
                }
                return baseCameraCanvas;
              }
              _ensureSampleBytes(photo.image);
              final double textScale = MediaQuery.textScalerOf(context).scale(1.0);

              void updateLoupe(Offset localPos, {required bool applyPreview}) {
                final Color? sampled = _sampleColorAt(
                  localPos,
                  stagePosterPlan.photoRect,
                );
                if (sampled != null) {
                  if (applyPreview) {
                    _eyedropperOriginColor ??=
                        widget.controller.currentStyle.topColor;
                    _eyedropperCommittedColor = sampled;
                    widget.controller.previewTopColor(sampled);
                  }
                  setState(() {
                    _loupePos = localPos;
                    _loupeColor = sampled;
                  });
                } else if (!applyPreview && _loupePos != null) {
                  setState(() {
                    _loupePos = null;
                    _loupeColor = null;
                  });
                }
              }

              void clearHoverLoupe() {
                if (_eyedropperCommittedColor != null) return;
                if (_loupePos != null || _loupeColor != null) {
                  setState(() {
                    _loupePos = null;
                    _loupeColor = null;
                  });
                }
              }

              void cancelGesture() {
                final Color? origin = _eyedropperOriginColor;
                _eyedropperOriginColor = null;
                _eyedropperCommittedColor = null;
                if (origin != null) {
                  widget.controller.previewTopColor(origin);
                }
                if (_loupePos != null || _loupeColor != null) {
                  setState(() {
                    _loupePos = null;
                    _loupeColor = null;
                  });
                }
              }

              void finishSample() {
                final Color? picked = _eyedropperCommittedColor;
                _eyedropperOriginColor = null;
                _eyedropperCommittedColor = null;
                setState(() {
                  _loupePos = null;
                  _loupeColor = null;
                });
                if (picked != null) {
                  widget.controller.setTopColor(picked);
                  widget.controller.setEyedropperActive(false);
                }
              }

              final double loupeW = 96.0 * textScale.clamp(1.0, 1.6);
              final double loupeH = 34.0 * textScale.clamp(1.0, 1.6);
              final double fingerOffset = touch ? 78.0 : 42.0;
              double? loupeLeft;
              double? loupeTop;
              if (_loupePos != null && _loupeColor != null) {
                loupeLeft = (_loupePos!.dx - loupeW / 2).clamp(
                  GlSpace.xs,
                  math.max(GlSpace.xs, width - loupeW - GlSpace.xs),
                );
                final bool flipBelow = _loupePos!.dy < fingerOffset + loupeH;
                final double rawTop = flipBelow
                    ? _loupePos!.dy + (touch ? 36.0 : 22.0)
                    : _loupePos!.dy - fingerOffset;
                loupeTop = rawTop.clamp(
                  GlSpace.xs,
                  math.max(GlSpace.xs, height - loupeH - GlSpace.xs),
                );
              }

              return Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  MouseRegion(
                    cursor: SystemMouseCursors.precise,
                    onHover: (PointerHoverEvent e) =>
                        updateLoupe(e.localPosition, applyPreview: false),
                    onExit: (_) => clearHoverLoupe(),
                    child: Semantics(
                      label: l10n.cameraEyedropperHint,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (TapDownDetails d) =>
                            updateLoupe(d.localPosition, applyPreview: true),
                        onTapUp: (_) => finishSample(),
                        onTapCancel: cancelGesture,
                        onPanStart: (DragStartDetails d) =>
                            updateLoupe(d.localPosition, applyPreview: true),
                        onPanUpdate: (DragUpdateDetails d) =>
                            updateLoupe(d.localPosition, applyPreview: true),
                        onPanEnd: (_) => finishSample(),
                        onPanCancel: cancelGesture,
                        child: baseCameraCanvas,
                      ),
                    ),
                  ),
                  if (loupeLeft != null &&
                      loupeTop != null &&
                      _loupeColor != null)
                    Positioned(
                      left: loupeLeft,
                      top: loupeTop,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: GlSpace.sm,
                            vertical: GlSpace.xs,
                          ),
                          decoration: BoxDecoration(
                            color: p.surface.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(GlRadius.pill),
                            border: Border.all(color: p.lineStrong),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: p.shadow,
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Container(
                                width: GlSpace.md,
                                height: GlSpace.md,
                                decoration: BoxDecoration(
                                  color: _loupeColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: p.lineStrong),
                                ),
                              ),
                              const SizedBox(width: GlSpace.xs),
                              Text(
                                GlColorFormat.hex(_loupeColor!),
                                style: GlType.numeric.copyWith(
                                  color: p.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        } else if (supportsFilmCropPan && filmStagePlan != null) {
          void clearFilmDrag() {
            if (_draggingFilmCrop) {
              setState(() => _draggingFilmCrop = false);
            }
          }

          canvasWidget = MouseRegion(
            cursor: _draggingFilmCrop
                ? SystemMouseCursors.grabbing
                : SystemMouseCursors.grab,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (DragStartDetails details) {
                if (filmStagePlan.photoRect.contains(details.localPosition) &&
                    !_draggingFilmCrop) {
                  setState(() => _draggingFilmCrop = true);
                }
              },
              onPanUpdate: (DragUpdateDetails details) {
                if (!_draggingFilmCrop) return;
                final Offset next = panCropAlignment(
                  current: style.watermark.filmEdge.cropAlign,
                  dragDelta: details.delta,
                  photoSize: Size(
                    photo.image.width.toDouble(),
                    photo.image.height.toDouble(),
                  ),
                  cellSize: filmStagePlan.photoRect.size,
                );
                widget.controller.setFilmCropAlign(next);
              },
              onPanEnd: (_) => clearFilmDrag(),
              onPanCancel: clearFilmDrag,
              onDoubleTapDown: (TapDownDetails d) =>
                  _lastDoubleTapLocal = d.localPosition,
              onDoubleTap: () {
                final Offset? pos = _lastDoubleTapLocal;
                if (pos == null || filmStagePlan.photoRect.contains(pos)) {
                  widget.controller.resetFilmCropAlign();
                }
              },
              child: canvasWidget,
            ),
          );
        } else if (supportsCellPan && interactivePlan != null) {
          int? hitCellIndex(Offset localPos) {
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

          void clearDrag() {
            if (_draggingCellIndex != null) {
              setState(() => _draggingCellIndex = null);
            }
          }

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
                final resolved = resolvePanTarget(idx);
                if (resolved == null) return;
                final Offset next = panCropAlignment(
                  current: style.collage.cropAlignFor(resolved.target.path),
                  dragDelta: details.delta,
                  photoSize: Size(
                    resolved.target.image.width.toDouble(),
                    resolved.target.image.height.toDouble(),
                  ),
                  cellSize: resolved.cellSize,
                );
                widget.controller.setCollageCellCropAlign(
                  resolved.target.path,
                  next,
                );
              },
              onPanEnd: (_) => clearDrag(),
              onPanCancel: clearDrag,
              onDoubleTapDown: (TapDownDetails d) =>
                  _lastDoubleTapLocal = d.localPosition,
              onDoubleTap: () {
                final Offset? pos = _lastDoubleTapLocal;
                final int? hit = pos == null ? null : hitCellIndex(pos);
                final resolved = hit == null ? null : resolvePanTarget(hit);
                if (resolved != null) {
                  widget.controller.setCollageCellCropAlign(
                    resolved.target.path,
                    Offset.zero,
                  );
                }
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
                  child: _StageMotionPreviewToggle(
                    controller: widget.controller,
                  ),
                ),
              ValueListenableBuilder<bool>(
                valueListenable: widget.controller.eyedropperActive,
                builder: (BuildContext context, bool picking, Widget? _) {
                  if (!picking) return const SizedBox.shrink();
                  return Positioned(
                    top: GlSpace.sm,
                    left: GlSpace.md,
                    right: GlSpace.md,
                    child: Semantics(
                      liveRegion: true,
                      child: Center(
                        child: Material(
                          color: p.surface.withValues(alpha: 0.95),
                          elevation: 2,
                          shadowColor: p.shadow,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(GlRadius.pill),
                            side: BorderSide(
                              color: p.accent.withValues(alpha: 0.55),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.only(
                              left: GlSpace.md,
                              right: GlSpace.xs,
                              top: GlSpace.xxs,
                              bottom: GlSpace.xxs,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(Icons.colorize, size: 15, color: p.accentText),
                                const SizedBox(width: GlSpace.xs),
                                Flexible(
                                  child: Text(
                                    l10n.cameraEyedropperHint,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GlType.caption.copyWith(
                                      color: p.ink,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: GlSpace.xs),
                                GlIconButton(
                                  icon: Icons.close,
                                  tooltip: l10n.cancel,
                                  size: 16,
                                  onPressed: () =>
                                      widget.controller.setEyedropperActive(false),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              if (showArrows)
                ValueListenableBuilder<bool>(
                  valueListenable: widget.controller.eyedropperActive,
                  builder: (BuildContext context, bool picking, Widget? child) =>
                      picking ? const SizedBox.shrink() : child!,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Positioned(
                        left: 6 + (widget.minimalChrome ? MediaQuery.paddingOf(context).left : 0),
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: _StageArrow(
                            icon: Icons.chevron_left,
                            tooltip: touch
                                ? l10n.previousPhoto
                                : '${l10n.previousPhoto} (←)',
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
                            tooltip: touch
                                ? l10n.nextPhoto
                                : '${l10n.nextPhoto} (→)',
                            enabled: index >= 0 && index < total - 1,
                            visible: _hover || touch,
                            onPressed: () => _step(1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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

  Widget? _buildItemTexture(PhotoItem item) {
    final String? vp = item.motionPhoto?.videoPath;
    final int? texId = vp == null ? null : session.textureIds[vp];
    if (texId == null) return null;
    final Size texSize =
        session.sizes[vp] ??
        Size(item.sourceWidth.toDouble(), item.sourceHeight.toDouble());
    final Offset align = settings.cropAlignFor(item.path);
    return FittedBox(
      fit: BoxFit.cover,
      alignment: Alignment(align.dx, align.dy),
      child: SizedBox(
        width: texSize.width,
        height: texSize.height,
        child: Texture(textureId: texId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (settings.template.isSlice) {
      final Widget? child = items.isEmpty ? null : _buildItemTexture(items.first);
      return child == null ? const SizedBox.shrink() : ClipRect(child: child);
    }
    return Stack(
      children: <Widget>[
        for (final CollageCell cell in plan.cells)
          if (cell.photoIndex >= 0 && cell.photoIndex < items.length)
            if (_buildItemTexture(items[cell.photoIndex]) case final Widget tex)
              Positioned.fromRect(
                rect: cell.rect,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(plan.cornerRadius),
                  child: tex,
                ),
              ),
      ],
    );
  }
}

class _StageMotionPreviewToggle extends StatelessWidget {
  const _StageMotionPreviewToggle({required this.controller});

  final GearLabController controller;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return ValueListenableBuilder<MotionPreviewSession>(
      valueListenable: controller.motionPreview,
      builder: (_, MotionPreviewSession session, _) {
        final bool playing = !session.isEmpty;
        return GlCompactPill(
          label: playing ? l10n.motionPreviewStop : l10n.motionPreviewPlay,
          selected: playing,
          toggled: true,
          outlined: true,
          solidAccent: true,
          icon: playing
              ? Icons.stop_circle_outlined
              : Icons.motion_photos_on_rounded,
          iconSize: 16,
          onTap: () => controller.toggleMotionPreview(),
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
    final bool touch = context.density.touch;
    final double size = touch ? 48 : 36;
    final bool shown = widget.visible && widget.enabled;
    return ExcludeSemantics(
      excluding: !shown,
      child: IgnorePointer(
        ignoring: !shown,
        child: AnimatedOpacity(
          opacity: shown ? 1 : 0,
          duration: context.glDuration(GlDuration.fast),
          child: Semantics(
            button: true,
            enabled: shown,
            onTap: shown ? widget.onPressed : null,
            excludeSemantics: true,
            label: widget.tooltip,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _hover = true),
              onExit: (_) => setState(() => _hover = false),
              child: Tooltip(
                message: widget.tooltip,
                excludeFromSemantics: true,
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
      ),
    );
  }
}
