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

  static const double _kTouchDragGain = 0.75;
  static const double _kTouchNudgeStep = 0.015;
  static const Duration _kTouchNudgeRepeatInterval = Duration(milliseconds: 65);
  static const double _kTouchLoupeDiameter = 68.0;
  static const double _kTouchReticleSize = 28.0;

  // Eyedropper sampling cache for 60fps drag picking on camera mode photo half.
  Uint8List? _sampleRgba;
  int? _samplePhotoId;
  int _sampleW = 0;
  int _sampleH = 0;
  bool _sampleLoading = false;
  bool _pendingInitialTouchSample = false;
  Offset? _loupePos;
  Color? _loupeColor;
  Color? _eyedropperCommittedColor;
  Offset _touchSampleNorm = const Offset(0.5, 0.5);
  bool _touchDragActive = false;
  Timer? _nudgeTimer;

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

  void _stopNudge() {
    _nudgeTimer?.cancel();
    _nudgeTimer = null;
  }

  void _clearSampleBytes() {
    _stopNudge();
    _sampleRgba = null;
    _samplePhotoId = null;
    _sampleW = 0;
    _sampleH = 0;
    _sampleLoading = false;
    _pendingInitialTouchSample = false;
    _loupePos = null;
    _loupeColor = null;
    _eyedropperCommittedColor = null;
    _touchSampleNorm = const Offset(0.5, 0.5);
    _touchDragActive = false;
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

  void _ensureSampleBytes(ui.Image photo, {required bool autoSampleTouch}) {
    final int pid = identityHashCode(photo);
    if (_samplePhotoId == pid && _sampleRgba != null) {
      if (autoSampleTouch &&
          _loupeColor == null &&
          !_pendingInitialTouchSample) {
        _pendingInitialTouchSample = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _pendingInitialTouchSample = false;
          if (!mounted ||
              _samplePhotoId != pid ||
              !widget.controller.eyedropperActive.value ||
              widget.controller.currentStyle.cameraOnly) {
            return;
          }
          _applyTouchSample(_touchSampleNorm, recordPreview: true);
        });
      }
      return;
    }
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
      if (autoSampleTouch &&
          widget.controller.eyedropperActive.value &&
          !widget.controller.currentStyle.cameraOnly) {
        _applyTouchSample(_touchSampleNorm, recordPreview: true);
      } else {
        setState(() {});
      }
    }).catchError((Object _) {
      if (_samplePhotoId == pid) _sampleLoading = false;
    });
  }

  Color? _sampleColorAtNorm(Offset norm) {
    final Uint8List? rgba = _sampleRgba;
    if (rgba == null || _sampleW <= 0 || _sampleH <= 0) return null;
    final int x = (norm.dx.clamp(0.0, 1.0) * (_sampleW - 1))
        .round()
        .clamp(0, _sampleW - 1);
    final int y = (norm.dy.clamp(0.0, 1.0) * (_sampleH - 1))
        .round()
        .clamp(0, _sampleH - 1);
    final int idx = (y * _sampleW + x) * 4;
    if (idx + 3 >= rgba.length) return null;
    return Color.fromARGB(255, rgba[idx], rgba[idx + 1], rgba[idx + 2]);
  }

  Color? _sampleColorAt(Offset localPos, Rect photoRect) {
    if (!photoRect.contains(localPos)) return null;
    final double u = ((localPos.dx - photoRect.left) / photoRect.width).clamp(
      0.0,
      1.0,
    );
    final double v = ((localPos.dy - photoRect.top) / photoRect.height).clamp(
      0.0,
      1.0,
    );
    return _sampleColorAtNorm(Offset(u, v));
  }

  void _applyTouchSample(Offset norm, {required bool recordPreview}) {
    final Offset clamped = Offset(
      norm.dx.clamp(0.0, 1.0),
      norm.dy.clamp(0.0, 1.0),
    );
    final Color? sampled = _sampleColorAtNorm(clamped);
    if (sampled != null && recordPreview) {
      _eyedropperCommittedColor = sampled;
      widget.controller.previewTopColor(sampled);
    }
    setState(() {
      _touchSampleNorm = clamped;
      if (sampled != null) {
        _loupeColor = sampled;
      }
    });
  }

  void _nudgeTouchSample(double dx, double dy, {bool haptic = false}) {
    if (!mounted || !widget.controller.eyedropperActive.value) {
      _stopNudge();
      return;
    }
    final Offset next = Offset(
      (_touchSampleNorm.dx + dx * _kTouchNudgeStep).clamp(0.0, 1.0),
      (_touchSampleNorm.dy + dy * _kTouchNudgeStep).clamp(0.0, 1.0),
    );
    if (haptic) {
      HapticFeedback.selectionClick();
    }
    _applyTouchSample(next, recordPreview: true);
  }

  void _startNudgeRepeat(double dx, double dy) {
    _stopNudge();
    _nudgeTouchSample(dx, dy, haptic: true);
    _nudgeTimer = Timer.periodic(_kTouchNudgeRepeatInterval, (_) {
      _nudgeTouchSample(dx, dy);
    });
  }

  void _commitTouchSample() {
    _stopNudge();
    final Color? picked =
        _eyedropperCommittedColor ??
        _loupeColor ??
        _sampleColorAtNorm(_touchSampleNorm);
    _eyedropperCommittedColor = null;
    if (picked != null) {
      widget.controller.setTopColor(picked);
    }
    widget.controller.setEyedropperActive(false);
  }

  void _cancelTouchSample() {
    _stopNudge();
    widget.controller.setEyedropperActive(false);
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
      if (_sampleRgba != null ||
          _sampleLoading ||
          _loupePos != null ||
          _loupeColor != null ||
          _eyedropperCommittedColor != null ||
          _touchDragActive ||
          _touchSampleNorm != const Offset(0.5, 0.5) ||
          _nudgeTimer != null) {
        _clearSampleBytes();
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

    return ValueListenableBuilder<bool>(
      valueListenable: widget.controller.eyedropperActive,
      builder: (BuildContext context, bool picking, Widget? _) {
        final bool effectivePicking =
            mode == ComposeMode.camera &&
            picking &&
            !style.cameraOnly &&
            style.cameraBgStyle == CameraBgStyle.solid;
        final bool touchPicking = touch && effectivePicking;
        if (!effectivePicking) {
          if (_sampleRgba != null ||
              _sampleLoading ||
              _loupePos != null ||
              _loupeColor != null ||
              _eyedropperCommittedColor != null ||
              _touchDragActive ||
              _touchSampleNorm != const Offset(0.5, 0.5) ||
              _nudgeTimer != null) {
            _clearSampleBytes();
          }
        } else {
          _ensureSampleBytes(
            photo.previewThumbnail,
            autoSampleTouch: touchPicking,
          );
        }

        final Widget stageArea = LayoutBuilder(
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
                (aspect - style.watermark.filmEdge.format.forcedCropAspect!)
                        .abs() >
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
              return (
                target: collageItems[cell.photoIndex],
                cellSize: cell.rect.size,
              );
            }

            final PosterPlan? stagePosterPlan = mode == ComposeMode.camera
                ? PosterPlan.forWidth(
                    width,
                    aspect,
                    landscapeLayout: style.landscapeLayout,
                    portraitLayout: style.portraitLayout,
                    portraitOrder: style.portraitOrder,
                    cameraOnly: style.cameraOnly,
                    soloCameraAspect: style.soloCameraAspect,
                  )
                : null;

            Widget canvasWidget = AnimatedBuilder(
              animation: CameraCatalog.revision,
              builder: (BuildContext context, Widget? child) {
                final TextStyle defaultText = DefaultTextStyle.of(context).style;
                final List<Offset> liveCollageAlignments =
                    mode == ComposeMode.collage
                    ? collageItems
                          .map(
                            (PhotoItem item) =>
                                style.collage.cropAlignFor(item.path),
                          )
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
                      activeCellIndex:
                          supportsCellPan ? _draggingCellIndex : null,
                      fontFamily: defaultText.fontFamily,
                      fontFamilyFallback: defaultText.fontFamilyFallback,
                    ),
                    ComposeMode.camera => PosterPainter(
                      style: style,
                      template: widget.controller.template,
                      photo: photo.image,
                      camera:
                          CameraCatalog.images[widget.controller.template.id],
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
            if (effectivePicking && !touch && stagePosterPlan != null) {
              final Widget baseCameraCanvas = canvasWidget;
              final double textScale =
                  MediaQuery.textScalerOf(context).scale(1.0);

              void updateLoupe(Offset localPos, {required bool applyPreview}) {
                final Color? sampled = _sampleColorAt(
                  localPos,
                  stagePosterPlan.photoRect,
                );
                if (sampled != null) {
                  if (applyPreview) {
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
                _eyedropperCommittedColor = null;
                widget.controller.cancelTopColorPreview();
                if (_loupePos != null || _loupeColor != null) {
                  setState(() {
                    _loupePos = null;
                    _loupeColor = null;
                  });
                }
              }

              void finishSample() {
                final Color? picked = _eyedropperCommittedColor;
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
              const double pointerOffset = 42.0;
              double? loupeLeft;
              double? loupeTop;
              if (_loupePos != null && _loupeColor != null) {
                loupeLeft = (_loupePos!.dx - loupeW / 2).clamp(
                  GlSpace.xs,
                  math.max(GlSpace.xs, width - loupeW - GlSpace.xs),
                );
                final bool flipBelow = _loupePos!.dy < pointerOffset + loupeH;
                final double rawTop = flipBelow
                    ? _loupePos!.dy + 22.0
                    : _loupePos!.dy - pointerOffset;
                loupeTop = rawTop.clamp(
                  GlSpace.xs,
                  math.max(GlSpace.xs, height - loupeH - GlSpace.xs),
                );
              }

              canvasWidget = Stack(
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
                    if (filmStagePlan.photoRect.contains(
                          details.localPosition,
                        ) &&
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
                    CustomSemanticsAction(label: l10n.nextPhoto): () =>
                        _step(1),
                };

            Rect? touchStagePhotoRect;
            Offset? touchReticlePos;
            double? touchLoupeLeft;
            double? touchLoupeTop;
            _LoupePipSide touchLoupePipSide = _LoupePipSide.bottom;
            int touchSampleX = 0;
            int touchSampleY = 0;
            if (touchPicking && stagePosterPlan != null) {
              final double artLeft = (constraints.maxWidth - width) / 2;
              final double artTop = (constraints.maxHeight - height) / 2;
              final Rect photoRect = stagePosterPlan.photoRect.shift(
                Offset(artLeft, artTop),
              );
              touchStagePhotoRect = photoRect;
              final Offset reticle = Offset(
                photoRect.left + _touchSampleNorm.dx * photoRect.width,
                photoRect.top + _touchSampleNorm.dy * photoRect.height,
              );
              touchReticlePos = reticle;
              final double minLoupeLeft = safe.left + GlSpace.sm;
              final double maxLoupeLeft = math.max(
                minLoupeLeft,
                constraints.maxWidth -
                    _kTouchLoupeDiameter -
                    safe.right -
                    GlSpace.sm,
              );
              final double maxLoupeTop = math.max(
                GlSpace.sm,
                constraints.maxHeight - _kTouchLoupeDiameter - GlSpace.sm,
              );
              final double aboveTop =
                  reticle.dy -
                  _kTouchReticleSize / 2 -
                  GlSpace.md -
                  _kTouchLoupeDiameter;
              final double belowTop =
                  reticle.dy + _kTouchReticleSize / 2 + GlSpace.md;
              if (aboveTop >= GlSpace.sm) {
                touchLoupeLeft = (reticle.dx - _kTouchLoupeDiameter / 2).clamp(
                  minLoupeLeft,
                  maxLoupeLeft,
                );
                touchLoupeTop = aboveTop;
                touchLoupePipSide = _LoupePipSide.bottom;
              } else if (belowTop + _kTouchLoupeDiameter <=
                  constraints.maxHeight - GlSpace.sm) {
                touchLoupeLeft = (reticle.dx - _kTouchLoupeDiameter / 2).clamp(
                  minLoupeLeft,
                  maxLoupeLeft,
                );
                touchLoupeTop = belowTop;
                touchLoupePipSide = _LoupePipSide.top;
              } else {
                // Short landscape viewport: place loupe cleanly to the left or
                // right of the reticle so it never overlaps the target pixel.
                final double leftSide =
                    reticle.dx -
                    _kTouchReticleSize / 2 -
                    GlSpace.md -
                    _kTouchLoupeDiameter;
                final double rightSide =
                    reticle.dx + _kTouchReticleSize / 2 + GlSpace.md;
                if (leftSide >= minLoupeLeft) {
                  touchLoupeLeft = leftSide;
                  touchLoupePipSide = _LoupePipSide.right;
                } else {
                  touchLoupeLeft = rightSide.clamp(minLoupeLeft, maxLoupeLeft);
                  touchLoupePipSide = _LoupePipSide.left;
                }
                touchLoupeTop = (reticle.dy - _kTouchLoupeDiameter / 2).clamp(
                  GlSpace.sm,
                  maxLoupeTop,
                );
              }
              if (_sampleW > 0 && _sampleH > 0) {
                touchSampleX = (_touchSampleNorm.dx * (_sampleW - 1))
                    .round()
                    .clamp(0, _sampleW - 1);
                touchSampleY = (_touchSampleNorm.dy * (_sampleH - 1))
                    .round()
                    .clamp(0, _sampleH - 1);
              }
            }

            return MouseRegion(
              onEnter: (_) => setState(() => _hover = true),
              onExit: (_) => setState(() => _hover = false),
              child: Semantics(
                customSemanticsActions:
                    effectivePicking || stageActions.isEmpty
                    ? null
                    : stageActions,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: effectivePicking ? null : widget.onBackdropTap,
                  onHorizontalDragEnd: !effectivePicking && allowMobileSwipe
                      ? (DragEndDetails d) {
                          final double v = d.primaryVelocity ?? 0;
                          if (v > 240) {
                            _step(-1);
                          } else if (v < -240) {
                            _step(1);
                          }
                        }
                      : null,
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
                            key: ValueKey<CollageTemplate>(
                              style.collage.template,
                            ),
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
                      if (effectivePicking && !touch)
                        Positioned(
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
                                  borderRadius: BorderRadius.circular(
                                    GlRadius.pill,
                                  ),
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
                        ),
                      if (touchPicking &&
                          touchStagePhotoRect != null &&
                          touchReticlePos != null) ...<Widget>[
                        Positioned.fill(
                          child: Semantics(
                            label: l10n.cameraEyedropperTouchHint,
                            child: GestureDetector(
                              key: const ValueKey<String>(
                                'touch_eyedropper_trackpad',
                              ),
                              behavior: HitTestBehavior.opaque,
                              onTapUp: (TapUpDetails d) {
                                final Rect rect = touchStagePhotoRect!;
                                if (!rect.contains(d.localPosition)) return;
                                _stopNudge();
                                final double u =
                                    ((d.localPosition.dx - rect.left) /
                                            math.max(1.0, rect.width))
                                        .clamp(0.0, 1.0);
                                final double v =
                                    ((d.localPosition.dy - rect.top) /
                                            math.max(1.0, rect.height))
                                        .clamp(0.0, 1.0);
                                _applyTouchSample(
                                  Offset(u, v),
                                  recordPreview: true,
                                );
                              },
                              onPanStart: (_) {
                                _stopNudge();
                                if (!_touchDragActive) {
                                  setState(() => _touchDragActive = true);
                                }
                              },
                              onPanUpdate: (DragUpdateDetails d) {
                                final Rect rect = touchStagePhotoRect!;
                                final double denomW = math.max(1.0, rect.width);
                                final double denomH = math.max(
                                  1.0,
                                  rect.height,
                                );
                                final Offset next = Offset(
                                  (_touchSampleNorm.dx +
                                          d.delta.dx * _kTouchDragGain / denomW)
                                      .clamp(0.0, 1.0),
                                  (_touchSampleNorm.dy +
                                          d.delta.dy * _kTouchDragGain / denomH)
                                      .clamp(0.0, 1.0),
                                );
                                _applyTouchSample(next, recordPreview: true);
                              },
                              onPanEnd: (_) {
                                if (_touchDragActive) {
                                  setState(() => _touchDragActive = false);
                                }
                              },
                              onPanCancel: () {
                                if (_touchDragActive) {
                                  setState(() => _touchDragActive = false);
                                }
                              },
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ),
                        Positioned(
                          left: touchReticlePos.dx - _kTouchReticleSize / 2,
                          top: touchReticlePos.dy - _kTouchReticleSize / 2,
                          width: _kTouchReticleSize,
                          height: _kTouchReticleSize,
                          child: IgnorePointer(
                            child: AnimatedScale(
                              scale: _touchDragActive ? 1.12 : 1.0,
                              duration: context.glDuration(GlDuration.fast),
                              curve: GlCurve.standard,
                              child: CustomPaint(
                                key: const ValueKey<String>(
                                  'touch_eyedropper_reticle',
                                ),
                                painter: _EyedropperReticlePainter(
                                  sampleColor: _loupeColor ?? style.topColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (_sampleRgba != null &&
                            _sampleW > 0 &&
                            _sampleH > 0 &&
                            touchLoupeLeft != null &&
                            touchLoupeTop != null)
                          Positioned(
                            left: touchLoupeLeft,
                            top: touchLoupeTop,
                            width: _kTouchLoupeDiameter,
                            height: _kTouchLoupeDiameter,
                            child: IgnorePointer(
                              child: CustomPaint(
                                key: const ValueKey<String>(
                                  'touch_eyedropper_loupe',
                                ),
                                painter: _EyedropperLoupePainter(
                                  rgba: _sampleRgba!,
                                  sampleW: _sampleW,
                                  sampleH: _sampleH,
                                  centerX: touchSampleX,
                                  centerY: touchSampleY,
                                  sampledColor: _loupeColor ?? style.topColor,
                                  borderColor: p.lineStrong,
                                  shadowColor: p.shadow,
                                  pipSide: touchLoupePipSide,
                                ),
                              ),
                            ),
                          ),
                      ],
                      if (!effectivePicking &&
                          showArrows &&
                          constraints.maxHeight >=
                              context.density.tapTarget + GlSpace.md)
                        Stack(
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
                    ],
                  ),
                ),
              ),
            );
          },
        );

        if (!touchPicking) return stageArea;
        return Column(
          children: <Widget>[
            Expanded(child: stageArea),
            _TouchEyedropperBar(
              sampledColor: _loupeColor ?? style.topColor,
              applySafeBottom: widget.minimalChrome,
              isDragging: _touchDragActive,
              onNudgeStep: (double dx, double dy) =>
                  _nudgeTouchSample(dx, dy, haptic: true),
              onNudgeRepeatStart: _startNudgeRepeat,
              onNudgeRepeatEnd: _stopNudge,
              onCancel: _cancelTouchSample,
              onApply: _commitTouchSample,
            ),
          ],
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

/// High-contrast open-aperture crosshair painted over the photo sample point on
/// touch devices so the target pixel stays visible inside the reticle.
class _EyedropperReticlePainter extends CustomPainter {
  const _EyedropperReticlePainter({required this.sampleColor});

  final Color sampleColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double ringR = size.shortestSide * 0.30;
    final double tickInner = ringR + 2.5;
    final double tickOuter = size.shortestSide * 0.48;

    void drawCross(Paint paint) {
      canvas.drawLine(Offset(c.dx - tickOuter, c.dy), Offset(c.dx - tickInner, c.dy), paint);
      canvas.drawLine(Offset(c.dx + tickInner, c.dy), Offset(c.dx + tickOuter, c.dy), paint);
      canvas.drawLine(Offset(c.dx, c.dy - tickOuter), Offset(c.dx, c.dy - tickInner), paint);
      canvas.drawLine(Offset(c.dx, c.dy + tickInner), Offset(c.dx, c.dy + tickOuter), paint);
    }

    final Paint darkHalo = Paint()
      ..color = Colors.black.withValues(alpha: 0.74)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    final Paint whiteCore = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    drawCross(darkHalo);
    drawCross(whiteCore);

    // Outer dark halo + sampled-color ring + inner white aperture hairline.
    canvas.drawCircle(
      c,
      ringR,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.6,
    );
    canvas.drawCircle(
      c,
      ringR,
      Paint()
        ..color = sampleColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    canvas.drawCircle(
      c,
      ringR - 1.5,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _EyedropperReticlePainter oldDelegate) =>
      oldDelegate.sampleColor != sampleColor;
}

enum _LoupePipSide { bottom, top, left, right }

/// Crisp 7×7 optical pixel magnifier loupe rendered directly from the already
/// cached RGBA sample buffer with zero extra image allocations.
class _EyedropperLoupePainter extends CustomPainter {
  const _EyedropperLoupePainter({
    required this.rgba,
    required this.sampleW,
    required this.sampleH,
    required this.centerX,
    required this.centerY,
    required this.sampledColor,
    required this.borderColor,
    required this.shadowColor,
    required this.pipSide,
  });

  static const int _kGridCount = 7;
  static const int _kGridHalf = 3;

  final Uint8List rgba;
  final int sampleW;
  final int sampleH;
  final int centerX;
  final int centerY;
  final Color sampledColor;
  final Color borderColor;
  final Color shadowColor;
  final _LoupePipSide pipSide;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double outerR = size.shortestSide / 2 - 4.5;
    const double bezelW = 4.5;
    final double innerR = math.max(4.0, outerR - bezelW);

    // Soft darkroom lens elevation shadow.
    canvas.drawCircle(
      center.translate(0, 2.5),
      outerR,
      Paint()
        ..color = shadowColor
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0),
    );

    // Clipped 7x7 crisp pixel matrix.
    final Path lensClip = Path()
      ..addOval(Rect.fromCircle(center: center, radius: innerR));
    canvas.save();
    canvas.clipPath(lensClip);

    final double gridSpan = innerR * 2.0;
    final double cell = gridSpan / _kGridCount;
    final double originX = center.dx - innerR;
    final double originY = center.dy - innerR;
    final Paint cellPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (int gy = -_kGridHalf; gy <= _kGridHalf; gy++) {
      final int py = (centerY + gy).clamp(0, sampleH - 1);
      final double top = originY + (gy + _kGridHalf) * cell;
      for (int gx = -_kGridHalf; gx <= _kGridHalf; gx++) {
        final int px = (centerX + gx).clamp(0, sampleW - 1);
        final int idx = (py * sampleW + px) * 4;
        if (idx + 3 < rgba.length) {
          cellPaint.color = Color.fromARGB(
            255,
            rgba[idx],
            rgba[idx + 1],
            rgba[idx + 2],
          );
          canvas.drawRect(
            Rect.fromLTWH(
              originX + (gx + _kGridHalf) * cell,
              top,
              cell + 0.35,
              cell + 0.35,
            ),
            cellPaint,
          );
        }
      }
    }

    // Subtle hairline grid lines between magnified pixels.
    final Paint gridPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;
    for (int i = 1; i < _kGridCount; i++) {
      final double x = originX + i * cell;
      final double y = originY + i * cell;
      canvas.drawLine(Offset(x, originY), Offset(x, originY + gridSpan), gridPaint);
      canvas.drawLine(Offset(originX, y), Offset(originX + gridSpan, y), gridPaint);
    }

    // Highlight the exact target center pixel with dual high-contrast strokes.
    final Rect targetRect = Rect.fromLTWH(
      originX + _kGridHalf * cell,
      originY + _kGridHalf * cell,
      cell,
      cell,
    );
    canvas.drawRect(
      targetRect,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.80)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawRect(
      targetRect.deflate(0.9),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    canvas.restore();

    // Sampled-color optical bezel ring with crisp outer & inner hairlines.
    canvas.drawCircle(
      center,
      innerR + bezelW / 2,
      Paint()
        ..color = sampledColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = bezelW,
    );
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // Subtle alignment pip pointing toward the reticle on whichever side faces it.
    final Path pip = Path();
    switch (pipSide) {
      case _LoupePipSide.bottom:
        final double y = center.dy + outerR;
        pip
          ..moveTo(center.dx - 4.0, y - 0.5)
          ..lineTo(center.dx + 4.0, y - 0.5)
          ..lineTo(center.dx, y + 4.0);
      case _LoupePipSide.top:
        final double y = center.dy - outerR;
        pip
          ..moveTo(center.dx - 4.0, y + 0.5)
          ..lineTo(center.dx + 4.0, y + 0.5)
          ..lineTo(center.dx, y - 4.0);
      case _LoupePipSide.right:
        final double x = center.dx + outerR;
        pip
          ..moveTo(x - 0.5, center.dy - 4.0)
          ..lineTo(x - 0.5, center.dy + 4.0)
          ..lineTo(x + 4.0, center.dy);
      case _LoupePipSide.left:
        final double x = center.dx - outerR;
        pip
          ..moveTo(x + 0.5, center.dy - 4.0)
          ..lineTo(x + 0.5, center.dy + 4.0)
          ..lineTo(x - 4.0, center.dy);
    }
    pip.close();
    canvas.drawPath(pip, Paint()..color = borderColor);
  }

  @override
  bool shouldRepaint(covariant _EyedropperLoupePainter oldDelegate) =>
      !identical(oldDelegate.rgba, rgba) ||
      oldDelegate.sampleW != sampleW ||
      oldDelegate.sampleH != sampleH ||
      oldDelegate.centerX != centerX ||
      oldDelegate.centerY != centerY ||
      oldDelegate.sampledColor != sampledColor ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.shadowColor != shadowColor ||
      oldDelegate.pipSide != pipSide;
}

/// Bottom single-hand control bar for touch-mode camera backdrop eyedropper.
/// Replaces the mobile bottom dock while picking so the poster preview stays
/// unoccluded and users can nudge the reticle pixel-by-pixel before applying.
class _TouchEyedropperBar extends StatelessWidget {
  const _TouchEyedropperBar({
    required this.sampledColor,
    required this.applySafeBottom,
    required this.isDragging,
    required this.onNudgeStep,
    required this.onNudgeRepeatStart,
    required this.onNudgeRepeatEnd,
    required this.onCancel,
    required this.onApply,
  });

  final Color sampledColor;
  final bool applySafeBottom;
  final bool isDragging;
  final void Function(double dx, double dy) onNudgeStep;
  final void Function(double dx, double dy) onNudgeRepeatStart;
  final VoidCallback onNudgeRepeatEnd;
  final VoidCallback onCancel;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final EdgeInsets safe = applySafeBottom
        ? MediaQuery.paddingOf(context)
        : EdgeInsets.zero;
    final String hex = GlColorFormat.hex(sampledColor);
    final bool tallViewport =
        MediaQuery.sizeOf(context).height >= GlBreakpoint.compactHeight;

    Widget buildColorTelemetry() {
      return Semantics(
        liveRegion: !isDragging,
        excludeSemantics: true,
        label: '${l10n.cameraEyedropper}: $hex',
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: GlSpace.sm,
            vertical: GlSpace.xs,
          ),
          decoration: BoxDecoration(
            color: p.sunken,
            borderRadius: BorderRadius.circular(GlRadius.pill),
            border: Border.all(color: p.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: GlIconSize.md,
                height: GlIconSize.md,
                decoration: BoxDecoration(
                  color: sampledColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: p.lineStrong),
                ),
              ),
              const SizedBox(width: GlSpace.xs),
              Flexible(
                child: Text(
                  hex,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GlType.numeric.copyWith(
                    color: p.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget buildNudgeKeys() {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _EyedropperNudgeKey(
            icon: Icons.keyboard_arrow_left,
            tooltip: l10n.cameraEyedropperNudgeLeft,
            onStep: () => onNudgeStep(-1, 0),
            onRepeatStart: () => onNudgeRepeatStart(-1, 0),
            onRepeatEnd: onNudgeRepeatEnd,
          ),
          const SizedBox(width: GlSpace.sm),
          _EyedropperNudgeKey(
            icon: Icons.keyboard_arrow_up,
            tooltip: l10n.cameraEyedropperNudgeUp,
            onStep: () => onNudgeStep(0, -1),
            onRepeatStart: () => onNudgeRepeatStart(0, -1),
            onRepeatEnd: onNudgeRepeatEnd,
          ),
          const SizedBox(width: GlSpace.sm),
          _EyedropperNudgeKey(
            icon: Icons.keyboard_arrow_down,
            tooltip: l10n.cameraEyedropperNudgeDown,
            onStep: () => onNudgeStep(0, 1),
            onRepeatStart: () => onNudgeRepeatStart(0, 1),
            onRepeatEnd: onNudgeRepeatEnd,
          ),
          const SizedBox(width: GlSpace.sm),
          _EyedropperNudgeKey(
            icon: Icons.keyboard_arrow_right,
            tooltip: l10n.cameraEyedropperNudgeRight,
            onStep: () => onNudgeStep(1, 0),
            onRepeatStart: () => onNudgeRepeatStart(1, 0),
            onRepeatEnd: onNudgeRepeatEnd,
          ),
        ],
      );
    }

    return Material(
      color: p.surface,
      child: Container(
        key: const ValueKey<String>('touch_eyedropper_bar'),
        padding: EdgeInsets.fromLTRB(
          GlSpace.md + safe.left,
          GlSpace.xs,
          GlSpace.md + safe.right,
          GlSpace.sm + safe.bottom,
        ),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.line)),
        ),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool singleRow =
                constraints.maxWidth >= GlBreakpoint.eyedropperSingleRow &&
                !context.isLargeTextScale;
            if (singleRow) {
              return Row(
                children: <Widget>[
                  Flexible(
                    flex: 0,
                    child: GlButton(
                      label: l10n.cancel,
                      variant: GlButtonVariant.ghost,
                      onPressed: onCancel,
                    ),
                  ),
                  const SizedBox(width: GlSpace.sm),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: buildColorTelemetry(),
                    ),
                  ),
                  const SizedBox(width: GlSpace.sm),
                  buildNudgeKeys(),
                  const SizedBox(width: GlSpace.md),
                  Flexible(
                    flex: 0,
                    child: GlButton(
                      label: l10n.cameraEyedropperApply,
                      variant: GlButtonVariant.primary,
                      onPressed: onApply,
                    ),
                  ),
                ],
              );
            }
            final bool stackTelemetryAbove =
                context.isLargeTextScale ||
                constraints.maxWidth < GlBreakpoint.eyedropperStackTelemetry;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (tallViewport) ...<Widget>[
                  Text(
                    l10n.cameraEyedropperTouchHint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GlType.captionSmall.copyWith(color: p.ink3),
                  ),
                  const SizedBox(height: GlSpace.xs),
                ],
                if (stackTelemetryAbove) ...<Widget>[
                  Center(child: buildColorTelemetry()),
                  const SizedBox(height: GlSpace.xs),
                ],
                Center(child: buildNudgeKeys()),
                const SizedBox(height: GlSpace.sm),
                if (stackTelemetryAbove)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Flexible(
                        child: GlButton(
                          label: l10n.cancel,
                          variant: GlButtonVariant.ghost,
                          onPressed: onCancel,
                        ),
                      ),
                      const SizedBox(width: GlSpace.sm),
                      Flexible(
                        child: GlButton(
                          label: l10n.cameraEyedropperApply,
                          variant: GlButtonVariant.primary,
                          onPressed: onApply,
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: <Widget>[
                      Flexible(
                        flex: 0,
                        child: GlButton(
                          label: l10n.cancel,
                          variant: GlButtonVariant.ghost,
                          onPressed: onCancel,
                        ),
                      ),
                      const SizedBox(width: GlSpace.xs),
                      Expanded(child: Center(child: buildColorTelemetry())),
                      const SizedBox(width: GlSpace.xs),
                      Flexible(
                        flex: 0,
                        child: GlButton(
                          label: l10n.cameraEyedropperApply,
                          variant: GlButtonVariant.primary,
                          onPressed: onApply,
                        ),
                      ),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EyedropperNudgeKey extends StatefulWidget {
  const _EyedropperNudgeKey({
    required this.icon,
    required this.tooltip,
    required this.onStep,
    required this.onRepeatStart,
    required this.onRepeatEnd,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onStep;
  final VoidCallback onRepeatStart;
  final VoidCallback onRepeatEnd;

  @override
  State<_EyedropperNudgeKey> createState() => _EyedropperNudgeKeyState();
}

class _EyedropperNudgeKeyState extends State<_EyedropperNudgeKey> {
  bool _holding = false;
  bool _focused = false;
  int? _activePointer;

  void _endHold() {
    if (_holding) {
      if (mounted) {
        setState(() => _holding = false);
      } else {
        _holding = false;
      }
      widget.onRepeatEnd();
    }
  }

  @override
  void dispose() {
    _activePointer = null;
    if (_holding) {
      _holding = false;
      widget.onRepeatEnd();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final double target = context.density.tapTarget;
    return Semantics(
      button: true,
      label: widget.tooltip,
      onTap: widget.onStep,
      excludeSemantics: true,
      child: Tooltip(
        message: widget.tooltip,
        triggerMode: TooltipTriggerMode.manual,
        child: Listener(
          onPointerDown: (PointerDownEvent e) => _activePointer ??= e.pointer,
          onPointerUp: (PointerUpEvent e) {
            if (e.pointer == _activePointer) {
              _activePointer = null;
              _endHold();
            }
          },
          onPointerCancel: (PointerCancelEvent e) {
            if (e.pointer == _activePointer) {
              _activePointer = null;
              _endHold();
            }
          },
          child: GestureDetector(
            onLongPressStart: (_) {
              setState(() => _holding = true);
              widget.onRepeatStart();
            },
            onLongPressEnd: (_) {
              _activePointer = null;
              _endHold();
            },
            onLongPressCancel: () {
              _activePointer = null;
              _endHold();
            },
            child: Material(
              color: _holding ? p.accentSoft : p.sunken,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(GlRadius.md),
                side: BorderSide(
                  color: _focused
                      ? p.focus
                      : (_holding ? p.accent : p.line),
                  width: _focused ? 1.5 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onStep,
                onFocusChange: (bool f) {
                  if (_focused != f) setState(() => _focused = f);
                },
                child: SizedBox(
                  width: target,
                  height: target,
                  child: Icon(
                    widget.icon,
                    size: GlIconSize.touch,
                    color: _holding ? p.accent : p.ink,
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
