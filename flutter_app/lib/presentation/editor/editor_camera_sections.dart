part of 'editor_page.dart';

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
          minimumSize: const Size(0, 26),
          padding: const EdgeInsets.symmetric(horizontal: GlSpace.sm),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
          foregroundColor: context.gl.ink2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.browseAllCameras(CameraCatalog.all.length),
              style: GlType.caption.copyWith(color: context.gl.ink2),
            ),
            const SizedBox(width: 2),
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
      if (!_scroll.hasClients) return;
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
    _scroll.animateTo(
      target,
      duration: GlDuration.normal,
      curve: Curves.easeOutCubic,
    );
  }

  void _scrollToSelected() {
    if (!_scroll.hasClients) return;
    final int index = _visibleTemplates.indexWhere(
      (CameraTemplate template) =>
          template.id == widget.controller.currentStyle.cameraId,
    );
    if (index < 0) return;
    const double itemStride = GlSize.cameraCard + GlSpace.sm;
    final double target = (index * itemStride - itemStride).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    _scroll.jumpTo(target);
  }

  void _select(String id) {
    widget.controller.setCamera(id);
    _cameraId = widget.controller.currentStyle.cameraId;
    final int index = _visibleTemplates.indexWhere(
      (CameraTemplate template) => template.id == id,
    );
    if (index < 0 || !_scroll.hasClients) return;
    const double itemStride = GlSize.cameraCard + GlSpace.sm;
    final double target = (index * itemStride - itemStride).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    _scroll.animateTo(
      target,
      duration: GlDuration.normal,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String selected = widget.controller.currentStyle.cameraId;
    final List<CameraTemplate> templates = _visibleTemplates;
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
        SizedBox(
          height: GlSize.cameraStrip + 24,
          child: Column(
            children: <Widget>[
              SizedBox(
                height: GlSize.cameraStrip,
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
                  child: ValueListenableBuilder<int>(
                    valueListenable: CameraCatalog.revision,
                    builder: (BuildContext context, int _, Widget? child) {
                      return ListView.separated(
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
                            null => null,
                          };
                          return GlCameraCard(
                            image: CameraCatalog.images[template.id],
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
                                    silver:
                                        template.finish == CameraFinish.silver,
                                    compact: true,
                                  ),
                            onTap: () => _select(template.id),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
              SizedBox(
                height: 24,
                child: Row(
                  children: <Widget>[
                    _StripArrow(
                      icon: Icons.chevron_left,
                      enabled: _canBack,
                      onPressed: () => _page(-1),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          l10n.cameraHint,
                          style: GlType.caption.copyWith(color: context.gl.ink3),
                        ),
                      ),
                    ),
                    _StripArrow(
                      icon: Icons.chevron_right,
                      enabled: _canForward,
                      onPressed: () => _page(1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StripArrow extends StatelessWidget {
  const _StripArrow({
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return SizedBox(
      width: 24,
      height: 24,
      child: IconButton(
        onPressed: enabled ? onPressed : null,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
        icon: Icon(
          icon,
          size: 16,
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
    return GlSection(
      title: l10n.sectionText,
      padding: padding,
      showHeader: showHeader,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(l10n.showTitle, style: GlType.label.copyWith(color: p.ink3)),
          Transform.scale(
            scale: 0.74,
            child: Switch(
              value: style.showTitle,
              onChanged: controller.setShowTitle,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlField(
            label: l10n.titleLabel,
            child: GlTextField(
              controller: titleController,
              focusNode: titleFocus,
              hint: l10n.titleHint,
              enabled: style.showTitle,
              maxLength: 80,
              textInputAction: TextInputAction.next,
              onChanged: controller.setTitle,
            ),
          ),
          const SizedBox(height: GlSpace.md),
          GlField(
            label: l10n.subtitleLabel,
            child: GlTextField(
              controller: subtitleController,
              focusNode: subtitleFocus,
              hint: l10n.subtitleHint,
              maxLength: 120,
              onChanged: controller.setSubtitle,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.titleHelper,
            style: GlType.caption.copyWith(color: p.ink3),
          ),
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
    return GlSection(
      title: l10n.sectionLayout,
      padding: padding,
      showHeader: showHeader,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlInfoRow(label: l10n.photoRatio, value: l10n.photoRatioValue),
          GlInfoRow(label: l10n.split, value: l10n.splitValue),
          const SizedBox(height: GlSpace.sm),
          GlSliderRow(
            label: l10n.cameraSize,
            value: style.cameraScale,
            min: 0.34,
            max: 0.72,
            divisions: 38,
            valueLabel: '${(style.cameraScale * 100).round()}%',
            supporting: l10n.layoutNote,
            onChanged: controller.setCameraScale,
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
    final Color color = controller.currentStyle.topColor;
    return GlSection(
      title: l10n.sectionBackground,
      padding: padding,
      showHeader: showHeader,
      trailing: InkWell(
        onTap: () => _pickColor(context),
        borderRadius: BorderRadius.circular(GlRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(GlRadius.sm),
            border: Border.all(color: p.line),
          ),
          child: Text(
            _hex(color),
            style: GlType.numeric.copyWith(color: _labelOn(color)),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlColorSwatches(
            colors: GlBackdrops.all,
            value: color,
            size: 24,
            onChanged: controller.setTopColor,
          ),
          const SizedBox(height: GlSpace.md),
          Row(
            children: <Widget>[
              GlIconButton(
                icon: Icons.colorize_outlined,
                tooltip: l10n.backgroundLabel,
                size: 16,
                onPressed: () => _pickColor(context),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  l10n.backgroundNote,
                  style: GlType.caption.copyWith(color: p.ink3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickColor(BuildContext context) async {
    final Color? color = await showDialog<Color>(
      context: context,
      builder: (BuildContext context) => GlColorPickerDialog(
        initial: controller.currentStyle.topColor,
      ),
    );
    if (color != null) controller.setTopColor(color);
  }

  static String _hex(Color color) {
    return '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
  }

  /// The swatch IS the selected band colour, so the label has to stay readable
  /// on it. That colour comes from the photo, not from the theme, which is why
  /// the absolute ink/paper pair is used instead of the active palette.
  static Color _labelOn(Color background) {
    return background.computeLuminance() > 0.5
        ? GlPalette.light.ink
        : GlPalette.light.raised;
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
