part of 'editor_page.dart';

String _landscapeSplitLabel(
  AppLocalizations l10n,
  LandscapePosterLayout layout,
) => switch (layout) {
  LandscapePosterLayout.stackBalanced => l10n.splitValue,
  LandscapePosterLayout.stackCompact => l10n.splitStackCompactValue,
  LandscapePosterLayout.stackSquare => l10n.cameraLandscapeLayoutSquare,
  LandscapePosterLayout.stackPortrait45 => l10n.cameraLandscapeLayoutPortrait45,
};

String _portraitSplitLabel(
  AppLocalizations l10n,
  PortraitPosterLayout layout,
) => switch (layout) {
  PortraitPosterLayout.sideBalanced => l10n.splitSideBySideValue,
  PortraitPosterLayout.sideCompact => l10n.splitSideCompactValue,
  PortraitPosterLayout.sideSquare => l10n.cameraPortraitLayoutSquare,
  PortraitPosterLayout.sideWide169 => l10n.cameraPortraitLayoutWide169,
};

// ---------------------------------------------------------------------------
// Inspector sections
// ---------------------------------------------------------------------------

class _SectionContent extends StatelessWidget {
  const _SectionContent({
    required this.index,
    required this.controller,
    required this.titleController,
    required this.subtitleController,
    required this.titleFocus,
    required this.subtitleFocus,
    this.compact = false,
  });

  final int index;
  final GearLabController controller;
  final TextEditingController titleController;
  final TextEditingController subtitleController;
  final FocusNode titleFocus;
  final FocusNode subtitleFocus;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final EdgeInsets padding = compact
        ? const EdgeInsets.fromLTRB(GlSpace.md, GlSpace.md, GlSpace.md, GlSpace.md)
        : const EdgeInsets.fromLTRB(
            GlSpace.lg,
            GlSpace.md,
            GlSpace.lg,
            GlSpace.md,
          );
    switch (index) {
      case 0:
        return _CameraSection(
          controller: controller,
          padding: padding,
          showHeader: !compact,
        );
      case 1:
        return _TextSection(
          controller: controller,
          titleController: titleController,
          subtitleController: subtitleController,
          titleFocus: titleFocus,
          subtitleFocus: subtitleFocus,
          padding: padding,
          showHeader: !compact,
        );
      case 2:
        if (compact && controller.template.hasScreen) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _LayoutSection(
                controller: controller,
                padding: padding,
                showHeader: false,
              ),
              _ScreenSection(
                controller: controller,
                padding: padding,
                showHeader: true,
              ),
            ],
          );
        }
        return _LayoutSection(
          controller: controller,
          padding: padding,
          showHeader: !compact,
        );
      case 3:
        return _BackgroundSection(
          controller: controller,
          padding: padding,
          showHeader: !compact,
        );
      default:
        return _ScreenSection(
          controller: controller,
          padding: padding,
          showHeader: !compact,
        );
    }
  }
}

class _CameraSection extends StatelessWidget {
  const _CameraSection({
    required this.controller,
    required this.padding,
    required this.showHeader,
  });

  final GearLabController controller;
  final EdgeInsets padding;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return GlSection(
      title: l10n.sectionCamera,
      padding: padding,
      showHeader: showHeader,
      trailing: TextButton(
        onPressed: () => showCameraPanel(context, controller),
        style: TextButton.styleFrom(
          minimumSize: Size(0, context.density.touch ? 48 : 28),
          padding: const EdgeInsets.symmetric(horizontal: GlSpace.sm),
          tapTargetSize: context.density.touch
              ? MaterialTapTargetSize.padded
              : MaterialTapTargetSize.shrinkWrap,
          visualDensity: context.density.touch
              ? VisualDensity.standard
              : VisualDensity.compact,
          foregroundColor: context.gl.ink2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.browseAllCameras(CameraCatalog.all.length),
              style: GlType.caption.copyWith(color: context.gl.ink2),
            ),
            const SizedBox(width: GlSpace.xxs),
            Icon(
              Icons.chevron_right,
              size: 14,
              color: context.gl.ink3,
            ),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _CameraStrip(controller: controller),
          if (!showHeader) ...<Widget>[
            const SizedBox(height: GlSpace.md),
            GlButton(
              label: l10n.browseAllCameras(CameraCatalog.all.length),
              icon: Icons.grid_view_outlined,
              expand: true,
              onPressed: () => showCameraPanel(context, controller),
            ),
          ],
        ],
      ),
    );
  }
}

class _CameraStrip extends StatefulWidget {
  const _CameraStrip({required this.controller});

  final GearLabController controller;

  @override
  State<_CameraStrip> createState() => _CameraStripState();
}

class _CameraStripState extends State<_CameraStrip> {
  final ScrollController _scroll = ScrollController();
  bool _canBack = false;
  bool _canForward = true;
  String _cameraId = '';
  CameraCategory _category = CameraCategory.digital;

  List<CameraTemplate> get _visibleTemplates => CameraCatalog.all
      .where((CameraTemplate t) => t.category == _category)
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _cameraId = widget.controller.currentStyle.cameraId;
    _category = widget.controller.template.category;
    widget.controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _onScroll();
      _scrollToSelected();
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    final String id = widget.controller.currentStyle.cameraId;
    if (id == _cameraId) return;
    _cameraId = id;
    final CameraCategory nextCat = widget.controller.template.category;
    if (nextCat != _category) {
      setState(() => _category = nextCat);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _scrollToSelected();
        _onScroll();
      });
    } else {
      _scrollToSelected();
    }
  }

  void _switchCategory(CameraCategory next) {
    if (next == _category) return;
    setState(() => _category = next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final int idx = _visibleTemplates.indexWhere(
        (CameraTemplate t) => t.id == widget.controller.currentStyle.cameraId,
      );
      if (idx >= 0) {
        _scrollToSelected();
      } else {
        _scroll.jumpTo(0);
      }
      _onScroll();
    });
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final bool back = _scroll.offset > 2;
    final bool forward =
        _scroll.offset < _scroll.position.maxScrollExtent - 2;
    if (back != _canBack || forward != _canForward) {
      setState(() {
        _canBack = back;
        _canForward = forward;
      });
    }
  }

  void _page(double direction) {
    if (!_scroll.hasClients) return;
    final double target = (_scroll.offset + direction * 240).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    final Duration duration = context.glDuration(GlDuration.normal);
    if (duration == Duration.zero) {
      _scroll.jumpTo(target);
      return;
    }
    _scroll.animateTo(
      target,
      duration: duration,
      curve: GlCurve.standard,
    );
  }

  void _scrollToCamera(String id, {bool animate = false}) {
    if (!_scroll.hasClients) return;
    final int index = _visibleTemplates.indexWhere(
      (CameraTemplate template) => template.id == id,
    );
    if (index < 0) return;
    const double itemStride = GlSize.cameraCard + GlSpace.sm;
    final double target = (index * itemStride - itemStride).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    final Duration duration = animate
        ? context.glDuration(GlDuration.normal)
        : Duration.zero;
    if (duration == Duration.zero) {
      _scroll.jumpTo(target);
    } else {
      _scroll.animateTo(target, duration: duration, curve: GlCurve.standard);
    }
  }

  void _scrollToSelected() =>
      _scrollToCamera(widget.controller.currentStyle.cameraId);

  void _select(String id) {
    widget.controller.setCamera(id);
    _cameraId = widget.controller.currentStyle.cameraId;
    _scrollToCamera(id, animate: true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String selected = widget.controller.currentStyle.cameraId;
    final List<CameraTemplate> templates = _visibleTemplates;
    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final double stripHeight =
        GlSize.cameraStrip + math.max(0.0, textScale - 1.0) * 44.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GlSegmentedControl<CameraCategory>(
          value: _category,
          onChanged: _switchCategory,
          options: <GlSegmentedOption<CameraCategory>>[
            GlSegmentedOption<CameraCategory>(
              value: CameraCategory.digital,
              label: l10n.cameraCategoryDigital,
            ),
            GlSegmentedOption<CameraCategory>(
              value: CameraCategory.film,
              label: l10n.cameraCategoryFilm,
            ),
          ],
        ),
        const SizedBox(height: GlSpace.sm),
        Column(
          children: <Widget>[
            SizedBox(
              height: stripHeight,
              child: Listener(
                onPointerSignal: (PointerSignalEvent event) {
                  if (event is PointerScrollEvent && _scroll.hasClients) {
                    _scroll.jumpTo(
                      (_scroll.offset + event.scrollDelta.dy).clamp(
                        0.0,
                        _scroll.position.maxScrollExtent,
                      ),
                    );
                  }
                },
                child: ListView.separated(
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  itemCount: templates.length,
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(width: GlSpace.sm),
                  itemBuilder: (BuildContext context, int index) {
                    final CameraTemplate template = templates[index];
                    final String? finishLabel = switch (template.finish) {
                      CameraFinish.black => l10n.cameraFinishBlack,
                      CameraFinish.silver => l10n.cameraFinishSilver,
                      CameraFinish.green => l10n.cameraFinishGreen,
                      CameraFinish.white => l10n.cameraFinishWhite,
                      CameraFinish.orange => l10n.cameraFinishOrange,
                      null => null,
                    };
                    return GlCameraCard(
                      assetPath: template.asset,
                      brand: template.brand,
                      model: template.model,
                      selected: template.id == selected,
                      width: GlSize.cameraCard,
                      stageHeight: 48,
                      showBrand: true,
                      finishBadge: finishLabel == null
                          ? null
                          : GlCameraFinishBadge(
                              label: finishLabel,
                              silver: template.finish == CameraFinish.silver,
                              swatchColor: switch (template.finish) {
                                CameraFinish.green => GlBackdrops.finishGreen,
                                CameraFinish.white => GlBackdrops.finishWhite,
                                CameraFinish.orange => GlBackdrops.finishOrange,
                                _ => null,
                              },
                              compact: true,
                            ),
                      onTap: () => _select(template.id),
                    );
                  },
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: context.density.touch ? 48 : 24,
              ),
              child: Row(
                children: <Widget>[
                  _StripArrow(
                    icon: Icons.chevron_left,
                    tooltip: l10n.previousCamera,
                    enabled: _canBack,
                    onPressed: () => _page(-1),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        l10n.cameraHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GlType.caption.copyWith(color: context.gl.ink3),
                      ),
                    ),
                  ),
                  _StripArrow(
                    icon: Icons.chevron_right,
                    tooltip: l10n.nextCamera,
                    enabled: _canForward,
                    onPressed: () => _page(1),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StripArrow extends StatelessWidget {
  const _StripArrow({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final double box = context.density.touch ? 48 : 24;
    return SizedBox(
      width: box,
      height: box,
      child: IconButton(
        onPressed: enabled ? onPressed : null,
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: BoxConstraints(minWidth: box, minHeight: box),
        icon: Icon(
          icon,
          size: context.density.touch ? 20 : 16,
          color: enabled ? p.ink2 : p.lineStrong,
        ),
      ),
    );
  }
}

class _TextSection extends StatelessWidget {
  const _TextSection({
    required this.controller,
    required this.titleController,
    required this.subtitleController,
    required this.titleFocus,
    required this.subtitleFocus,
    required this.padding,
    required this.showHeader,
  });

  final GearLabController controller;
  final TextEditingController titleController;
  final TextEditingController subtitleController;
  final FocusNode titleFocus;
  final FocusNode subtitleFocus;
  final EdgeInsets padding;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final StyleSettings style = controller.currentStyle;
    final bool hasAnyText = style.showTitle || style.showSubtitle;
    return GlSection(
      title: l10n.sectionText,
      padding: padding,
      showHeader: showHeader,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlField(
            label: l10n.titleLabel,
            trailing: GlInlineSwitch(
              semanticLabel: l10n.showTitle,
              value: style.showTitle,
              onChanged: controller.setShowTitle,
            ),
            child: GlTextField(
              controller: titleController,
              focusNode: titleFocus,
              hint: l10n.titleHint,
              semanticLabel: l10n.titleLabel,
              enabled: style.showTitle,
              maxLength: 80,
              textInputAction: TextInputAction.next,
              onChanged: controller.setTitle,
            ),
          ),
          const SizedBox(height: GlSpace.md),
          GlField(
            label: l10n.subtitleLabel,
            trailing: GlInlineSwitch(
              semanticLabel: l10n.showSubtitle,
              value: style.showSubtitle,
              onChanged: controller.setShowSubtitle,
            ),
            child: GlTextField(
              controller: subtitleController,
              focusNode: subtitleFocus,
              hint: l10n.subtitleHint,
              semanticLabel: l10n.subtitleLabel,
              enabled: style.showSubtitle,
              maxLength: 120,
              onChanged: controller.setSubtitle,
            ),
          ),
          if (hasAnyText) ...<Widget>[
            const SizedBox(height: GlSpace.md),
            Divider(height: 1, color: p.lineSoft),
            const SizedBox(height: GlSpace.md),
            FontPickerField(
              controller: controller,
              selectedFont: style.cameraFont,
              selectedCustomFontFamily: style.cameraCustomFontFamily,
              onSelectFont: controller.setCameraFont,
              onSelectCustomFont: controller.setCameraCustomFont,
              applyMode: ComposeMode.camera,
            ),
            if (style.showTitle) ...<Widget>[
              const SizedBox(height: GlSpace.md),
              GlSliderRow(
                label: l10n.cameraTitleScale,
                value: style.titleScale,
                min: StyleSettings.kMinTitleScale,
                max: StyleSettings.kMaxTitleScale,
                divisions: 20,
                valueLabelBuilder: (double v) => '${(v * 100).round()}%',
                onChanged: (double v) => controller.previewStyleTransient(
                  (StyleSettings s) => s.titleScale = v,
                ),
                onChangeEnd: controller.setTitleScale,
              ),
            ],
            if (style.showSubtitle) ...<Widget>[
              SizedBox(height: style.showTitle ? GlSpace.sm : GlSpace.md),
              GlSliderRow(
                label: l10n.cameraSubtitleScale,
                value: style.subtitleScale,
                min: StyleSettings.kMinSubtitleScale,
                max: StyleSettings.kMaxSubtitleScale,
                divisions: 24,
                valueLabelBuilder: (double v) => '${(v * 100).round()}%',
                onChanged: (double v) => controller.previewStyleTransient(
                  (StyleSettings s) => s.subtitleScale = v,
                ),
                onChangeEnd: controller.setSubtitleScale,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _LayoutSection extends StatelessWidget {
  const _LayoutSection({
    required this.controller,
    required this.padding,
    required this.showHeader,
  });

  final GearLabController controller;
  final EdgeInsets padding;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StyleSettings style = controller.currentStyle;
    final PhotoItem? photo = controller.selectedPhoto;
    final bool isPortrait = photo != null && photo.aspect < 0.99;
    final String splitDisplay = !isPortrait
        ? _landscapeSplitLabel(l10n, style.landscapeLayout)
        : _portraitSplitLabel(l10n, style.portraitLayout);

    return GlSection(
      title: l10n.sectionLayout,
      padding: padding,
      showHeader: showHeader,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlInfoRow(label: l10n.photoRatio, value: l10n.photoRatioValue),
          GlInfoRow(label: l10n.split, value: splitDisplay),
          if (!isPortrait) ...<Widget>[
            const SizedBox(height: GlSpace.md),
            GlField(
              label: l10n.cameraLandscapeLayout,
              child: Wrap(
                spacing: GlSpace.xs,
                runSpacing: GlSpace.xs,
                children: <Widget>[
                  GlChoicePill(
                    label: l10n.cameraLandscapeLayoutBalanced,
                    selected:
                        style.landscapeLayout ==
                        LandscapePosterLayout.stackBalanced,
                    onTap: () => controller.setLandscapeLayout(
                      LandscapePosterLayout.stackBalanced,
                    ),
                  ),
                  GlChoicePill(
                    label: l10n.cameraLandscapeLayoutCompact,
                    selected:
                        style.landscapeLayout ==
                        LandscapePosterLayout.stackCompact,
                    onTap: () => controller.setLandscapeLayout(
                      LandscapePosterLayout.stackCompact,
                    ),
                  ),
                  GlChoicePill(
                    label: l10n.cameraLandscapeLayoutSquare,
                    selected:
                        style.landscapeLayout ==
                        LandscapePosterLayout.stackSquare,
                    onTap: () => controller.setLandscapeLayout(
                      LandscapePosterLayout.stackSquare,
                    ),
                  ),
                  GlChoicePill(
                    label: l10n.cameraLandscapeLayoutPortrait45,
                    selected:
                        style.landscapeLayout ==
                        LandscapePosterLayout.stackPortrait45,
                    onTap: () => controller.setLandscapeLayout(
                      LandscapePosterLayout.stackPortrait45,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (isPortrait) ...<Widget>[
            const SizedBox(height: GlSpace.md),
            GlField(
              label: l10n.cameraPortraitLayout,
              child: Wrap(
                spacing: GlSpace.xs,
                runSpacing: GlSpace.xs,
                children: <Widget>[
                  GlChoicePill(
                    label: l10n.cameraPortraitLayoutBalanced,
                    selected:
                        style.portraitLayout ==
                        PortraitPosterLayout.sideBalanced,
                    onTap: () => controller.setPortraitLayout(
                      PortraitPosterLayout.sideBalanced,
                    ),
                  ),
                  GlChoicePill(
                    label: l10n.cameraPortraitLayoutCompact,
                    selected:
                        style.portraitLayout ==
                        PortraitPosterLayout.sideCompact,
                    onTap: () => controller.setPortraitLayout(
                      PortraitPosterLayout.sideCompact,
                    ),
                  ),
                  GlChoicePill(
                    label: l10n.cameraPortraitLayoutSquare,
                    selected:
                        style.portraitLayout == PortraitPosterLayout.sideSquare,
                    onTap: () => controller.setPortraitLayout(
                      PortraitPosterLayout.sideSquare,
                    ),
                  ),
                  GlChoicePill(
                    label: l10n.cameraPortraitLayoutWide169,
                    selected:
                        style.portraitLayout ==
                        PortraitPosterLayout.sideWide169,
                    onTap: () => controller.setPortraitLayout(
                      PortraitPosterLayout.sideWide169,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: GlSpace.md),
            GlField(
              label: l10n.cameraPortraitOrder,
              child: GlSegmentedControl<PortraitSplitOrder>(
                value: style.portraitOrder,
                onChanged: controller.setPortraitOrder,
                options: <GlSegmentedOption<PortraitSplitOrder>>[
                  GlSegmentedOption<PortraitSplitOrder>(
                    value: PortraitSplitOrder.photoLeft,
                    label: l10n.cameraPortraitPhotoLeft,
                  ),
                  GlSegmentedOption<PortraitSplitOrder>(
                    value: PortraitSplitOrder.cameraLeft,
                    label: l10n.cameraPortraitCameraLeft,
                  ),
                ],
              ),
            ),
            const SizedBox(height: GlSpace.md),
            GlField(
              label: l10n.cameraPortraitOrientation,
              child: GlSegmentedControl<PortraitCameraOrientation>(
                value: style.portraitCameraOrientation,
                onChanged: controller.setPortraitCameraOrientation,
                options: <GlSegmentedOption<PortraitCameraOrientation>>[
                  GlSegmentedOption<PortraitCameraOrientation>(
                    value: PortraitCameraOrientation.cw90,
                    label: l10n.cameraPortraitCw90,
                  ),
                  GlSegmentedOption<PortraitCameraOrientation>(
                    value: PortraitCameraOrientation.ccw90,
                    label: l10n.cameraPortraitCcw90,
                  ),
                  GlSegmentedOption<PortraitCameraOrientation>(
                    value: PortraitCameraOrientation.horizontal,
                    label: l10n.cameraPortraitHorizontal,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: GlSpace.sm),
          GlSliderRow(
            label: l10n.cameraSize,
            value: style.cameraScale,
            min: 0.34,
            max: 0.72,
            divisions: 38,
            valueLabelBuilder: (double v) => '${(v * 100).round()}%',
            supporting: l10n.layoutNote,
            onChanged: (double v) => controller.previewStyleTransient(
              (StyleSettings s) => s.cameraScale = v,
            ),
            onChangeEnd: controller.setCameraScale,
          ),
        ],
      ),
    );
  }
}

class _BackgroundSection extends StatelessWidget {
  const _BackgroundSection({
    required this.controller,
    required this.padding,
    required this.showHeader,
  });

  final GearLabController controller;
  final EdgeInsets padding;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final StyleSettings style = controller.currentStyle;
    final CameraBgStyle bgStyle = style.cameraBgStyle;
    final Color color = style.topColor;
    final bool hasPhoto = controller.selectedPhoto != null;
    final bool hasBgImage = style.cameraBgImagePath.isNotEmpty;

    return GlSection(
      title: l10n.sectionBackground,
      padding: padding,
      showHeader: showHeader,
      trailing: bgStyle == CameraBgStyle.solid
          ? GlColorHexBadge(
              color: color,
              semanticLabel: l10n.backgroundLabel,
              onTap: () => _pickColor(context),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlSegmentedControl<CameraBgStyle>(
            value: bgStyle,
            onChanged: controller.setCameraBgStyle,
            options: <GlSegmentedOption<CameraBgStyle>>[
              GlSegmentedOption<CameraBgStyle>(
                value: CameraBgStyle.solid,
                label: l10n.cameraBgSolid,
              ),
              GlSegmentedOption<CameraBgStyle>(
                value: CameraBgStyle.blur,
                label: l10n.cameraBgBlur,
              ),
              GlSegmentedOption<CameraBgStyle>(
                value: CameraBgStyle.image,
                label: l10n.cameraBgImage,
              ),
            ],
          ),
          const SizedBox(height: GlSpace.md),
          if (bgStyle == CameraBgStyle.solid) ...<Widget>[
            if (!showHeader)
              GlField(
                label: l10n.backgroundLabel,
                trailing: GlColorHexBadge(
                  color: color,
                  semanticLabel: l10n.backgroundLabel,
                  onTap: () => _pickColor(context),
                ),
                child: GlColorSwatches(
                  colors: GlBackdrops.all,
                  value: color,
                  size: 24,
                  onChanged: controller.setTopColor,
                  trailing: GlIconButton(
                    icon: Icons.palette_outlined,
                    tooltip: l10n.backgroundLabel,
                    size: 16,
                    onPressed: () => _pickColor(context),
                  ),
                ),
              )
            else
              GlColorSwatches(
                colors: GlBackdrops.all,
                value: color,
                size: 24,
                onChanged: controller.setTopColor,
                trailing: GlIconButton(
                  icon: Icons.palette_outlined,
                  tooltip: l10n.backgroundLabel,
                  size: 16,
                  onPressed: () => _pickColor(context),
                ),
              ),
            const SizedBox(height: GlSpace.md),
            ValueListenableBuilder<bool>(
              valueListenable: controller.eyedropperActive,
              builder: (BuildContext context, bool picking, Widget? _) {
                return Row(
                  children: <Widget>[
                    GlChoicePill(
                      icon: Icons.colorize,
                      label: l10n.cameraEyedropper,
                      selected: picking,
                      toggled: true,
                      onTap: hasPhoto
                          ? () => controller.setEyedropperActive(!picking)
                          : null,
                    ),
                    const SizedBox(width: GlSpace.sm),
                    Expanded(
                      child: Text(
                        picking ? l10n.cameraEyedropperHint : '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GlType.caption.copyWith(color: p.accentText),
                      ),
                    ),
                  ],
                );
              },
            ),
          ] else if (bgStyle == CameraBgStyle.blur) ...<Widget>[
            GlSliderRow(
              label: l10n.cameraBgBlurAmount,
              value: style.cameraBgBlur,
              min: 0.15,
              max: 1.00,
              divisions: 17,
              valueLabelBuilder: (double v) => '${(v * 100).round()}%',
              onChanged: (double v) => controller.previewStyleTransient(
                (StyleSettings s) => s.cameraBgBlur = v,
              ),
              onChangeEnd: controller.setCameraBgBlur,
            ),
          ] else ...<Widget>[
            if (!hasBgImage)
              GlButton(
                label: l10n.cameraBgPickImage,
                icon: Icons.add_photo_alternate_outlined,
                onPressed: () => controller.pickCameraBgImage(
                  dialogTitle: l10n.cameraBgPickImage,
                ),
              )
            else ...<Widget>[
              Material(
                color: p.raised,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(GlRadius.sm),
                  side: BorderSide(color: p.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(GlSpace.sm),
                  child: Row(
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(GlRadius.xs),
                        child: SizedBox(
                          width: GlSpace.xl + GlSpace.lg,
                          height: GlSpace.xl + GlSpace.xs,
                          child: controller.cameraBgImage != null
                              ? RawImage(
                                  image: controller.cameraBgImage,
                                  fit: BoxFit.cover,
                                )
                              : ColoredBox(color: p.sunken),
                        ),
                      ),
                      const SizedBox(width: GlSpace.sm),
                      Expanded(
                        child: Text(
                          path_util.basename(style.cameraBgImagePath),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GlType.caption.copyWith(color: p.ink),
                        ),
                      ),
                      const SizedBox(width: GlSpace.xs),
                      GlCompactPill(
                        label: l10n.cameraBgChangeImage,
                        onTap: () => controller.pickCameraBgImage(
                          dialogTitle: l10n.cameraBgPickImage,
                        ),
                      ),
                      const SizedBox(width: GlSpace.xs),
                      GlIconButton(
                        icon: Icons.close,
                        tooltip: l10n.cameraBgClearImage,
                        size: 16,
                        onPressed: controller.clearCameraBgImage,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: GlSpace.xs),
            Text(
              l10n.cameraBgImageHint,
              style: GlType.caption.copyWith(color: p.ink3),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickColor(BuildContext context) async {
    final Color? color = await GlColorPickerDialog.pick(
      context,
      initial: controller.currentStyle.topColor,
    );
    if (color != null) controller.setTopColor(color);
  }
}

class _ScreenSection extends StatelessWidget {
  const _ScreenSection({
    required this.controller,
    required this.padding,
    required this.showHeader,
  });

  final GearLabController controller;
  final EdgeInsets padding;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StyleSettings style = controller.currentStyle;
    return GlSection(
      title: l10n.sectionScreen,
      padding: padding,
      showHeader: showHeader,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlSegmentedControl<ScreenFitMode>(
            value: style.screenFit,
            onChanged: controller.setScreenFit,
            options: <GlSegmentedOption<ScreenFitMode>>[
              GlSegmentedOption<ScreenFitMode>(
                value: ScreenFitMode.fill,
                label: l10n.fill,
              ),
              GlSegmentedOption<ScreenFitMode>(
                value: ScreenFitMode.fit,
                label: l10n.fit,
              ),
            ],
          ),
          const SizedBox(height: GlSpace.sm),
          GlSwitchRow(
            label: l10n.glare,
            value: style.screenGlare,
            onChanged: controller.setScreenGlare,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.screenNote,
            style: GlType.caption.copyWith(color: context.gl.ink3),
          ),
        ],
      ),
    );
  }
}
