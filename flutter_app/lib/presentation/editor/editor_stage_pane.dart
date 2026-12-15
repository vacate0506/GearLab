part of 'editor_page.dart';

class _StagePane extends StatelessWidget {
  const _StagePane({
    required this.controller,
    required this.onImport,
    this.minimalChrome = false,
    this.onBackdropTap,
  });

  final GearLabController controller;
  final VoidCallback onImport;
  final bool minimalChrome;
  final VoidCallback? onBackdropTap;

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
    final (IconData emptyIcon, String emptyTitle, String emptyBody) =
        switch (mode) {
          ComposeMode.camera => (
            Icons.camera_outlined,
            l10n.emptyStageTitle,
            l10n.emptyStageBody,
          ),
          ComposeMode.watermark => (
            Icons.branding_watermark_outlined,
            l10n.emptyStageWatermarkTitle,
            l10n.emptyStageWatermarkBody,
          ),
          ComposeMode.film => (
            Icons.camera_roll_outlined,
            l10n.emptyStageFilmTitle,
            l10n.emptyStageFilmBody,
          ),
          ComposeMode.collage => (
            Icons.grid_view_outlined,
            l10n.emptyStageCollageTitle,
            l10n.emptyStageCollageBody,
          ),
        };
    final Widget stageBody = photo == null
        ? Stack(
            children: <Widget>[
              Positioned.fill(
                child: GlCropMarks(
                  color: p.lineStrong.withValues(
                    alpha: minimalChrome ? 0.35 : 0.45,
                  ),
                  inset: minimalChrome ? GlSpace.md : GlSpace.lg,
                ),
              ),
              GlEmptyState(
                icon: emptyIcon,
                title: emptyTitle,
                message: emptyBody,
                action: GlButton(
                  label: l10n.importPhotos,
                  icon: Icons.add_photo_alternate_outlined,
                  variant: GlButtonVariant.primary,
                  onPressed: onImport,
                ),
              ),
            ],
          )
        : _PosterStage(
            controller: controller,
            minimalChrome: minimalChrome,
            onBackdropTap: onBackdropTap,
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
            '${controller.collagePhotos.length} / ${controller.photos.length}';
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
        color: p.stage,
        child: Column(
          children: <Widget>[
            if (photo != null)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  GlSpace.lg + safe.left,
                  GlSpace.xs,
                  GlSpace.lg + safe.right,
                  0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        leftLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GlType.numericSmall.copyWith(color: p.ink2),
                      ),
                    ),
                    if (showMotionPill || !isCollage || isSlice) ...<Widget>[
                      const SizedBox(width: GlSpace.sm),
                      if (showMotionPill)
                        Flexible(
                          child: _StageMotionPreviewToggle(
                            controller: controller,
                          ),
                        )
                      else
                        Flexible(
                          child: Text(
                            dimensions,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GlType.numericSmall.copyWith(color: p.ink2),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            Expanded(child: stageBody),
          ],
        ),
      );
    }

    return Container(
      color: p.stage,
      child: Column(
        children: <Widget>[
          Expanded(child: stageBody),
          if (photo != null)
            Container(
              constraints: const BoxConstraints(minHeight: GlSize.action),
              padding: const EdgeInsets.symmetric(
                horizontal: GlSpace.lg,
                vertical: GlSpace.xs,
              ),
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(top: BorderSide(color: p.lineSoft)),
              ),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final String modeLabel = switch (mode) {
                    ComposeMode.camera => _cameraLayoutLabel(
                      l10n,
                      controller.currentStyle,
                      isPortrait: photo.aspect < 0.99,
                    ),
                    ComposeMode.watermark => l10n.stageFooterWatermark,
                    ComposeMode.film => l10n.filmSectionEdge,
                    ComposeMode.collage =>
                      isSlice
                          ? l10n.stageFooterSlice
                          : l10n.stageFooterCollage,
                  };
                  final String? dimLabel = (!isCollage || isSlice)
                      ? (isSlice
                            ? '$dimensions · ${l10n.collageSliceBadge(sliceCount)}'
                            : dimensions)
                      : null;
                  final TextSpan dotSpan = TextSpan(
                    text: ' · ',
                    style: GlType.caption.copyWith(color: p.lineStrong),
                  );
                  final List<InlineSpan> metaSpans = <InlineSpan>[
                    if (dimLabel != null) ...<InlineSpan>[
                      TextSpan(
                        text: dimLabel,
                        style: GlType.numeric.copyWith(color: p.ink3),
                      ),
                      dotSpan,
                    ],
                    TextSpan(
                      text: modeLabel,
                      style: GlType.caption.copyWith(color: p.ink3),
                    ),
                    dotSpan,
                    TextSpan(
                      text: l10n.stageFooterFormat,
                      style: GlType.caption.copyWith(color: p.ink3),
                    ),
                  ];
                  final bool showName = !isCollage || isSlice;
                  final double maxMetaW = math.max(
                    120.0,
                    constraints.maxWidth * (showName ? 0.62 : 0.72),
                  );
                  return Row(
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
                        child: showName
                            ? Text(
                                photo.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GlType.caption.copyWith(color: p.ink3),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const SizedBox(width: GlSpace.md),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxMetaW),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Flexible(
                              child: Text.rich(
                                TextSpan(children: metaSpans),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: GlSpace.xs,
                              ),
                              child: Text(
                                '·',
                                style: GlType.caption.copyWith(
                                  color: p.lineStrong,
                                ),
                              ),
                            ),
                            Text(
                              l10n.stageFooterWidth(controller.exportWidth),
                              maxLines: 1,
                              style: GlType.numeric.copyWith(color: p.ink3),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _PosterStage extends StatefulWidget {
  const _PosterStage({
    required this.controller,
    this.minimalChrome = false,
    this.onBackdropTap,
  });

  final GearLabController controller;
  final bool minimalChrome;
  final VoidCallback? onBackdropTap;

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
      setState(() {});
      deferDisposeImage(previous);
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
      setState(() {});
      deferDisposeImage(previous);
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
      case ComposeMode.film:
        final FilmEdgePlan filmProbe = FilmEdgePlan.compute(
          outputWidth: 1000.0,
          photoAspect: aspect,
          settings: style.watermark.filmEdge,
        );
        stageAspect = filmProbe.aspect;
      case ComposeMode.watermark:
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
          cameraOnly: style.cameraOnly,
          soloCameraAspect: style.soloCameraAspect,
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
        final EdgeInsets safe = widget.minimalChrome
            ? MediaQuery.paddingOf(context)
            : EdgeInsets.zero;
        final double horizontalMargin =
            (wideStrip
                ? (widget.minimalChrome ? 16 : 48)
                : (widget.minimalChrome ? 24 : 120)) +
            safe.horizontal;
        final double verticalMargin = widget.minimalChrome ? 12 : 56;
        final double maxWidth = math.max(
          1.0,
          constraints.maxWidth - horizontalMargin,
        );
        final double maxHeight = math.max(
          1.0,
          constraints.maxHeight - verticalMargin,
        );
        final double width = math.min(maxWidth, maxHeight * stageAspect);
        final double height = width / stageAspect;
        final bool supportsFilmCropPan =
            mode == ComposeMode.film &&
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
                ComposeMode.film => FilmEdgePainter(
                  film: style.watermark.filmEdge,
                  dateBack: style.watermark.dateBack,
                  exif: photo.exif,
                  photo: photo.image,
                  frameIndex: index,
                  use35mmFocal: style.watermark.use35mmFocal,
                  filmCropDragging: _draggingFilmCrop,
                  fontFamily: defaultText.fontFamily,
                  fontFamilyFallback: defaultText.fontFamilyFallback,
                ),
                ComposeMode.watermark => WatermarkPainter(
                  settings: style.watermark,
                  exif: photo.exif,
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
            cameraOnly: style.cameraOnly,
            soloCameraAspect: style.soloCameraAspect,
          );
          final Widget baseCameraCanvas = canvasWidget;
          canvasWidget = ValueListenableBuilder<bool>(
            valueListenable: widget.controller.eyedropperActive,
            builder: (BuildContext context, bool picking, Widget? _) {
              final bool effectivePicking = picking && !style.cameraOnly;
              if (!effectivePicking) {
                if (_sampleRgba != null ||
                    _sampleLoading ||
                    _eyedropperOriginColor != null) {
                  _clearSampleBytes(
                    restoreOriginColor:
                        _samplePhotoId ==
                        identityHashCode(photo.previewThumbnail),
                  );
                }
                return baseCameraCanvas;
              }
              _ensureSampleBytes(photo.previewThumbnail);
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
                  widget.controller.cancelTopColorPreview(origin);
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
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              foregroundDecoration: p.isLight
                  ? null
                  : BoxDecoration(border: Border.all(color: p.line)),
              child: canvasWidget,
            ),
          ),
        );
        final bool allowMobileSwipe =
            widget.minimalChrome &&
            showArrows &&
            !supportsFilmCropPan &&
            !supportsCellPan &&
            !isLongStrip;
        final Map<CustomSemanticsAction, VoidCallback> stageActions =
            <CustomSemanticsAction, VoidCallback>{
              if (allowMobileSwipe && index > 0)
                CustomSemanticsAction(label: l10n.previousPhoto): () =>
                    _step(-1),
              if (allowMobileSwipe && index >= 0 && index < total - 1)
                CustomSemanticsAction(label: l10n.nextPhoto): () => _step(1),
            };
        return MouseRegion(
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: ValueListenableBuilder<bool>(
            valueListenable: widget.controller.eyedropperActive,
            builder: (BuildContext context, bool picking, Widget? child) {
              return Semantics(
                customSemanticsActions: picking || stageActions.isEmpty
                    ? null
                    : stageActions,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: picking ? null : widget.onBackdropTap,
                  onHorizontalDragEnd: !picking && allowMobileSwipe
                      ? (DragEndDetails d) {
                          final double v = d.primaryVelocity ?? 0;
                          if (v > 240) {
                            _step(-1);
                          } else if (v < -240) {
                            _step(1);
                          }
                        }
                      : null,
                  child: child,
                ),
              );
            },
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: GlCropMarks(
                    color: p.lineStrong.withValues(
                      alpha: widget.minimalChrome ? 0.35 : 0.45,
                    ),
                    inset: widget.minimalChrome ? GlSpace.md : GlSpace.lg,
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
                    bottom: GlSpace.md,
                    right: GlSpace.md,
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
                                  Icon(
                                    Icons.colorize_outlined,
                                    size: GlIconSize.md,
                                    color: p.accentText,
                                  ),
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
                                    size: GlIconSize.md,
                                    onPressed: () => widget.controller
                                        .setEyedropperActive(false),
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
                if (showArrows &&
                    constraints.maxHeight >=
                        context.density.tapTarget + GlSpace.md)
                  ValueListenableBuilder<bool>(
                    valueListenable: widget.controller.eyedropperActive,
                    builder: (BuildContext context, bool picking, Widget? child) =>
                        picking ? const SizedBox.shrink() : child!,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        Positioned(
                          left: GlSpace.sm + safe.left,
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: _StageArrow(
                              icon: Icons.chevron_left,
                              tooltip: touch
                                  ? l10n.previousPhoto
                                  : '${l10n.previousPhoto} (←)',
                              enabled: index > 0,
                              visible:
                                  !_draggingFilmCrop &&
                                  _draggingCellIndex == null &&
                                  (_hover || touch || widget.minimalChrome),
                              translucent: widget.minimalChrome,
                              onPressed: () => _step(-1),
                            ),
                          ),
                        ),
                        Positioned(
                          right: GlSpace.sm + safe.right,
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: _StageArrow(
                              icon: Icons.chevron_right,
                              tooltip: touch
                                  ? l10n.nextPhoto
                                  : '${l10n.nextPhoto} (→)',
                              enabled: index >= 0 && index < total - 1,
                              visible:
                                  !_draggingFilmCrop &&
                                  _draggingCellIndex == null &&
                                  (_hover || touch || widget.minimalChrome),
                              translucent: widget.minimalChrome,
                              onPressed: () => _step(1),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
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
              : Icons.motion_photos_on_outlined,
          iconSize: GlIconSize.md,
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
    this.translucent = false,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final bool visible;
  final VoidCallback onPressed;
  final bool translucent;

  @override
  State<_StageArrow> createState() => _StageArrowState();
}

class _StageArrowState extends State<_StageArrow> {
  bool _hover = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final double size = context.density.tapTarget;
    final bool shown = (widget.visible || _focused) && widget.enabled;
    final bool active = _hover || _focused;
    return ExcludeSemantics(
      excluding: !shown,
      child: IgnorePointer(
        ignoring: !shown,
        child: AnimatedOpacity(
          opacity: shown ? 1 : 0,
          duration: context.glDuration(GlDuration.fast),
          curve: GlCurve.standard,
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
                  color: widget.translucent
                      ? p.raised.withValues(alpha: 0.90)
                      : p.raised,
                  elevation: 4,
                  shadowColor: p.shadow,
                  shape: CircleBorder(
                    side: BorderSide(color: active ? p.lineStrong : p.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    mouseCursor: SystemMouseCursors.click,
                    canRequestFocus: widget.enabled,
                    onFocusChange: (bool v) {
                      if (_focused != v) setState(() => _focused = v);
                    },
                    onTap: widget.onPressed,
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: size,
                      height: size,
                      child: Icon(
                        widget.icon,
                        size: GlIconSize.lg,
                        color: active ? p.ink : p.ink2,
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
