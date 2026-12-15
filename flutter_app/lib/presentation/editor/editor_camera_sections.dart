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

String _cameraLayoutLabel(
  AppLocalizations l10n,
  StyleSettings style, {
  required bool isPortrait,
}) {
  if (style.cameraOnly) {
    return l10n.cameraSoloFooterValue(style.soloCameraAspect.label);
  }
  return isPortrait
      ? _portraitSplitLabel(l10n, style.portraitLayout)
      : _landscapeSplitLabel(l10n, style.landscapeLayout);
}

// ---------------------------------------------------------------------------
// Inspector sections
// ---------------------------------------------------------------------------

class _SectionContent extends StatelessWidget {
  const _SectionContent({
    required this.index,
    required this.controller,
    this.compact = false,
  });

  final int index;
  final GearLabController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final EdgeInsets padding = compact
        ? const EdgeInsets.fromLTRB(GlSpace.md, GlSpace.md, GlSpace.md, GlSpace.md)
        : const EdgeInsets.fromLTRB(
            GlSpace.lg,
            GlSpace.lg,
            GlSpace.lg,
            GlSpace.lg,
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
              Padding(
                padding: EdgeInsets.fromLTRB(
                  padding.left,
                  0,
                  padding.right,
                  padding.bottom,
                ),
                child: _ScreenSection(
                  controller: controller,
                  padding: EdgeInsets.zero,
                  showHeader: false,
                ),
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
      showTopBorder: false,
      trailing: TextButton(
        onPressed: () => showCameraPanel(context, controller),
        style: TextButton.styleFrom(
          minimumSize: Size(
            0,
            context.density.touch ? context.density.tapTarget : GlSize.dragHandle,
          ),
          padding: const EdgeInsets.symmetric(horizontal: GlSpace.sm),
          tapTargetSize: context.density.touch
              ? MaterialTapTargetSize.padded
              : MaterialTapTargetSize.shrinkWrap,
          visualDensity: context.density.touch
              ? VisualDensity.standard
              : VisualDensity.compact,
          foregroundColor: context.gl.ink2,
        ),
        child: ValueListenableBuilder<List<CustomCameraTemplate>>(
          valueListenable: controller.customCameras,
          builder: (
            BuildContext context,
            List<CustomCameraTemplate> _,
            Widget? _,
          ) => Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.browseAllCameras(CameraCatalog.available.length),
                style: GlType.caption.copyWith(
                  color: context.gl.ink2,
                  fontFeatures: const <FontFeature>[GlType.tabular],
                ),
              ),
              const SizedBox(width: GlSpace.xxs),
              Icon(
                Icons.chevron_right,
                size: GlIconSize.sm,
                color: context.gl.ink3,
              ),
            ],
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _CameraStrip(
            controller: controller,
            onBrowseAll: !showHeader
                ? () => showCameraPanel(context, controller)
                : null,
          ),
          if (controller.suggestedExifCamera != null) ...<Widget>[
            const SizedBox(height: GlSpace.sm),
            _ExifCameraSuggestionBar(
              template: controller.suggestedExifCamera!,
              onApply: controller.applySuggestedExifCamera,
              onDismiss: controller.dismissSuggestedExifCamera,
            ),
          ],
        ],
      ),
    );
  }
}

class _ExifCameraSuggestionBar extends StatelessWidget {
  const _ExifCameraSuggestionBar({
    required this.template,
    required this.onApply,
    required this.onDismiss,
  });

  final CameraTemplate template;
  final VoidCallback onApply;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        GlSpace.md,
        GlSpace.xs,
        GlSpace.xs,
        GlSpace.xs,
      ),
      decoration: BoxDecoration(
        color: p.accentSoft,
        borderRadius: BorderRadius.circular(GlRadius.md),
        border: Border.all(color: p.accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.photo_camera_outlined,
            size: GlIconSize.md,
            color: p.accentText,
          ),
          const SizedBox(width: GlSpace.xs),
          Expanded(
            child: Text(
              l10n.exifCameraSuggestionLabel(template.displayName),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GlType.caption.copyWith(
                color: p.ink,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: GlSpace.xs),
          GlCompactPill(
            label: l10n.exifCameraSuggestionApply,
            selected: true,
            onTap: onApply,
          ),
          GlIconButton(
            icon: Icons.close,
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            size: GlIconSize.md,
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

class _CameraStrip extends StatefulWidget {
  const _CameraStrip({required this.controller, this.onBrowseAll});

  final GearLabController controller;
  final VoidCallback? onBrowseAll;

  @override
  State<_CameraStrip> createState() => _CameraStripState();
}

class _CameraStripState extends State<_CameraStrip> {
  final ScrollController _scroll = ScrollController();
  bool _canBack = false;
  bool _canForward = true;
  bool _hovered = false;
  bool _arrowFocused = false;
  String _cameraId = '';
  CameraCategory _category = CameraCategory.digital;

  List<CameraTemplate> get _visibleTemplates => _category == CameraCategory.custom
      ? CameraCatalog.custom
      : CameraCatalog.all
            .where((CameraTemplate t) => t.category == _category)
            .toList(growable: false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _cameraId = widget.controller.currentStyle.cameraId;
    _category = widget.controller.template.category;
    widget.controller.addListener(_onControllerChanged);
    widget.controller.customCameras.addListener(_onCustomCamerasChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _onScroll();
      _scrollToSelected();
    });
  }

  @override
  void didUpdateWidget(covariant _CameraStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      oldWidget.controller.customCameras.removeListener(_onCustomCamerasChanged);
      widget.controller.addListener(_onControllerChanged);
      widget.controller.customCameras.addListener(_onCustomCamerasChanged);
      _cameraId = widget.controller.currentStyle.cameraId;
      _category = widget.controller.template.category;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _scrollToSelected();
        _onScroll();
      });
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    widget.controller.customCameras.removeListener(_onCustomCamerasChanged);
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onCustomCamerasChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onScroll();
    });
  }

  void _onControllerChanged() {
    final String id = widget.controller.currentStyle.cameraId;
    if (id == _cameraId) return;
    _cameraId = id;
    final CameraCategory nextCat = widget.controller.template.category;
    if (nextCat != _category) {
      setState(() => _category = nextCat);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToSelected();
      _onScroll();
    });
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
    final bool touch = context.density.touch;
    final double stripHeight =
        GlSize.cameraStrip +
        (touch ? GlSpace.sm : 0.0) +
        math.max(0.0, textScale - 1.0) * 44.0;
    final Widget categoryControl = GlSegmentedControl<CameraCategory>(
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
        if (CameraCatalog.hasDrones)
          GlSegmentedOption<CameraCategory>(
            value: CameraCategory.drone,
            label: l10n.cameraCategoryDrone,
          ),
        GlSegmentedOption<CameraCategory>(
          value: CameraCategory.custom,
          label: l10n.cameraCategoryCustom,
        ),
      ],
    );
    final bool isCustomTab = _category == CameraCategory.custom;
    return ValueListenableBuilder<List<CustomCameraTemplate>>(
      valueListenable: widget.controller.customCameras,
      builder: (
        BuildContext context,
        List<CustomCameraTemplate> customList,
        Widget? _,
      ) {
        final Widget? browseAllPill = widget.onBrowseAll == null
            ? null
            : GlCompactPill(
                label: l10n.browseAllCameras(CameraCatalog.available.length),
                icon: Icons.grid_view_outlined,
                outlined: true,
                onTap: widget.onBrowseAll!,
              );
        final List<CameraTemplate> currentTemplates = isCustomTab
            ? CameraCatalog.custom
            : templates;
        final int itemCount = currentTemplates.length + (isCustomTab ? 1 : 0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (browseAllPill != null && textScale <= 1.25)
              Row(
                children: <Widget>[
                  Expanded(child: categoryControl),
                  const SizedBox(width: GlSpace.sm),
                  browseAllPill,
                ],
              )
            else ...<Widget>[
              categoryControl,
              if (browseAllPill != null) ...<Widget>[
                const SizedBox(height: GlSpace.xs),
                Align(alignment: Alignment.centerRight, child: browseAllPill),
              ],
            ],
            const SizedBox(height: GlSpace.sm),
            MouseRegion(
              onEnter: (_) {
                if (!touch && !_hovered) setState(() => _hovered = true);
              },
              onExit: (_) {
                if (_hovered) setState(() => _hovered = false);
              },
              child: SizedBox(
                height: stripHeight,
                child: Stack(
                  children: <Widget>[
                    Listener(
                      onPointerSignal: (PointerSignalEvent event) {
                        if (event is PointerScrollEvent &&
                            _scroll.hasClients &&
                            event.scrollDelta.dx == 0 &&
                            event.scrollDelta.dy != 0) {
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
                        scrollCacheExtent: const ScrollCacheExtent.pixels(120),
                        addAutomaticKeepAlives: false,
                        padding: const EdgeInsets.symmetric(
                          vertical: GlSpace.xxs,
                        ),
                        itemCount: itemCount,
                        separatorBuilder: (BuildContext context, int index) =>
                            const SizedBox(width: GlSpace.sm),
                        itemBuilder: (BuildContext context, int index) {
                          if (isCustomTab && index == 0) {
                            return _AddCustomCameraCard(
                              label: l10n.customCameraAddShort,
                              onTap: () => showCustomCameraDialog(
                                context,
                                widget.controller,
                              ),
                            );
                          }
                          final CameraTemplate template =
                              currentTemplates[index - (isCustomTab ? 1 : 0)];
                          final CustomCameraTemplate? customEntry =
                              template.isCustom
                              ? widget.controller.findCustomCamera(template.id)
                              : null;
                          return SerializedCameraCard(
                            template: template,
                            selected: template.id == selected,
                            width: GlSize.cameraCard,
                            stageHeight: touch ? 56 : 48,
                            showBrand: true,
                            finishBadge: buildCameraFinishBadge(
                              template.finish,
                              l10n,
                              compact: true,
                            ),
                            trailingOverlay: customEntry != null
                                ? GlCardOverlayButton(
                                    icon: Icons.edit_outlined,
                                    tooltip: l10n.customCameraEditTooltip,
                                    alignment: Alignment.topRight,
                                    onTap: () => showCustomCameraDialog(
                                      context,
                                      widget.controller,
                                      existing: customEntry,
                                    ),
                                  )
                                : null,
                            onLongPress: customEntry == null
                                ? null
                                : () => showCustomCameraDialog(
                                    context,
                                    widget.controller,
                                    existing: customEntry,
                                  ),
                            onTap: () => _select(template.id),
                          );
                        },
                      ),
                    ),
                    if (!touch && _canBack)
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: GlSpace.lg,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: <Color>[
                                  context.gl.surface,
                                  context.gl.surface.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (!touch && _canForward)
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        width: GlSpace.xl,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerRight,
                                end: Alignment.centerLeft,
                                colors: <Color>[
                                  context.gl.surface,
                                  context.gl.surface.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (!touch && _canBack)
                      Positioned(
                        left: GlSpace.xs,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: _StripHoverArrow(
                            visible: _hovered || _arrowFocused,
                            icon: Icons.chevron_left,
                            tooltip: l10n.previousCamera,
                            onFocusChange: (bool focused) {
                              if (_arrowFocused != focused) {
                                setState(() => _arrowFocused = focused);
                              }
                            },
                            onPressed: () => _page(-1),
                          ),
                        ),
                      ),
                    if (!touch && _canForward)
                      Positioned(
                        right: GlSpace.xs,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: _StripHoverArrow(
                            visible: _hovered || _arrowFocused,
                            icon: Icons.chevron_right,
                            tooltip: l10n.nextCamera,
                            onFocusChange: (bool focused) {
                              if (_arrowFocused != focused) {
                                setState(() => _arrowFocused = focused);
                              }
                            },
                            onPressed: () => _page(1),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StripHoverArrow extends StatelessWidget {
  const _StripHoverArrow({
    required this.visible,
    required this.icon,
    required this.tooltip,
    required this.onFocusChange,
    required this.onPressed,
  });

  final bool visible;
  final IconData icon;
  final String tooltip;
  final ValueChanged<bool> onFocusChange;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: context.glDuration(GlDuration.fast),
        curve: GlCurve.standard,
        child: Semantics(
          button: true,
          onTap: onPressed,
          excludeSemantics: true,
          label: tooltip,
          child: Tooltip(
            message: tooltip,
            child: Material(
              color: p.raised,
              elevation: 2,
              shadowColor: p.shadow,
              shape: CircleBorder(side: BorderSide(color: p.line)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                mouseCursor: SystemMouseCursors.click,
                customBorder: const CircleBorder(),
                onFocusChange: onFocusChange,
                onTap: onPressed,
                child: SizedBox(
                  width: GlSize.dragHandle,
                  height: GlSize.dragHandle,
                  child: Icon(icon, size: GlIconSize.md, color: p.ink2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TextSection extends StatefulWidget {
  const _TextSection({
    required this.controller,
    required this.padding,
    required this.showHeader,
  });

  final GearLabController controller;
  final EdgeInsets padding;
  final bool showHeader;

  @override
  State<_TextSection> createState() => _TextSectionState();
}

class _TextSectionState extends State<_TextSection> {
  CameraTextField? _editingField;
  final TextEditingController _editController = TextEditingController();
  final FocusNode _editFocus = FocusNode();
  String? _lastPhotoPath;

  @override
  void dispose() {
    _editController.dispose();
    _editFocus.dispose();
    super.dispose();
  }

  String _fieldLabel(AppLocalizations l10n, CameraTextField field) {
    return switch (field) {
      CameraTextField.title => l10n.titleLabel,
      CameraTextField.params => l10n.watermarkFieldParams,
      CameraTextField.lens => l10n.watermarkFieldLens,
      CameraTextField.date => l10n.cameraFieldDate,
      CameraTextField.location => l10n.cameraFieldLocation,
    };
  }

  String _fieldHint(AppLocalizations l10n, CameraTextField field) {
    return switch (field) {
      CameraTextField.title => l10n.titleHint,
      CameraTextField.params => l10n.watermarkParamsHint,
      CameraTextField.lens => l10n.watermarkLensHint,
      CameraTextField.date => l10n.watermarkDateHint,
      CameraTextField.location => l10n.cameraLocationHint,
    };
  }

  int _maxLengthFor(CameraTextField field) => switch (field) {
    CameraTextField.title || CameraTextField.location => 80,
    CameraTextField.params ||
    CameraTextField.lens ||
    CameraTextField.date => 120,
  };

  bool _canEdit(CameraTextField field, PhotoItem? photo) => switch (field) {
    CameraTextField.title ||
    CameraTextField.params ||
    CameraTextField.location => true,
    CameraTextField.lens || CameraTextField.date => photo != null,
  };

  bool _isExifField(CameraTextField field) => switch (field) {
    CameraTextField.params ||
    CameraTextField.lens ||
    CameraTextField.date => true,
    CameraTextField.title || CameraTextField.location => false,
  };

  bool _isOverridden(
    CameraTextField field,
    StyleSettings style,
    PhotoItem? photo,
  ) {
    final PhotoExif exif = photo?.exif ?? PhotoExif.empty;
    return switch (field) {
      CameraTextField.title => style.title.trim().isNotEmpty,
      CameraTextField.params =>
        style.subtitle.trim().isNotEmpty ||
            (photo != null && exif.hasCustomParams),
      CameraTextField.lens => photo != null && exif.hasCustomLens,
      CameraTextField.date => photo != null && exif.hasCustomDate,
      CameraTextField.location => false,
    };
  }

  String _originalExifValue(
    CameraTextField field,
    StyleSettings style,
    PhotoExif exif,
  ) {
    return switch (field) {
      CameraTextField.params => exif
          .copyWith(clearCustomParams: true)
          .formatExposureSummary(use35mmFocal: style.watermark.use35mmFocal),
      CameraTextField.lens => exif.lensModel.trim(),
      CameraTextField.date => exif.formattedDate,
      CameraTextField.title || CameraTextField.location => '',
    };
  }

  String _editorInitialValue(
    CameraTextField field,
    StyleSettings style,
    PhotoItem? photo,
  ) {
    final PhotoExif exif = photo?.exif ?? PhotoExif.empty;
    return switch (field) {
      CameraTextField.title => style.title,
      CameraTextField.params =>
        photo == null ? style.subtitle : style.resolvedSubtitle(exif),
      CameraTextField.lens => style.resolvedCameraLens(exif),
      CameraTextField.date => style.resolvedCameraDate(exif),
      CameraTextField.location => style.cameraLocation,
    };
  }

  void _scheduleSyncEditController(String nextVal) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _editingField == null) return;
      if (_editController.text == nextVal) return;
      _editController.value = TextEditingValue(
        text: nextVal,
        selection: TextSelection.collapsed(offset: nextVal.length),
      );
    });
  }

  void _scheduleCloseEditor() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _editingField == null) return;
      setState(() => _editingField = null);
    });
  }

  void _applyFieldValue(CameraTextField field, String value) {
    final GearLabController controller = widget.controller;
    final PhotoItem? photo = controller.selectedPhoto;
    switch (field) {
      case CameraTextField.title:
        controller.setTitle(value);
      case CameraTextField.params:
        if (photo != null) {
          if (controller.currentStyle.subtitle.isNotEmpty) {
            controller.setSubtitle('');
          }
          controller.setSelectedPhotoExifOverride(WatermarkField.params, value);
        } else {
          controller.setSubtitle(value);
        }
      case CameraTextField.lens:
        controller.setSelectedPhotoExifOverride(WatermarkField.lens, value);
      case CameraTextField.date:
        controller.setSelectedPhotoExifOverride(WatermarkField.date, value);
      case CameraTextField.location:
        controller.setCameraLocation(value);
    }
  }

  String _restoreFieldValue(CameraTextField field) {
    final GearLabController controller = widget.controller;
    switch (field) {
      case CameraTextField.title:
        controller.setTitle('');
        return '';
      case CameraTextField.params:
        if (controller.currentStyle.subtitle.isNotEmpty) {
          controller.setSubtitle('');
        }
        if (controller.selectedPhoto != null) {
          controller.clearSelectedPhotoExifOverride(WatermarkField.params);
        }
        return controller.currentStyle.resolvedSubtitle(
          controller.selectedPhoto?.exif,
        );
      case CameraTextField.lens:
        controller.clearSelectedPhotoExifOverride(WatermarkField.lens);
        return controller.currentStyle.resolvedCameraLens(
          controller.selectedPhoto?.exif,
        );
      case CameraTextField.date:
        controller.clearSelectedPhotoExifOverride(WatermarkField.date);
        return controller.currentStyle.resolvedCameraDate(
          controller.selectedPhoto?.exif,
        );
      case CameraTextField.location:
        controller.setCameraLocation('');
        return '';
    }
  }

  void _openDesktopInlineEditor(CameraTextField field) {
    final GearLabController controller = widget.controller;
    final String current = _editorInitialValue(
      field,
      controller.currentStyle,
      controller.selectedPhoto,
    );
    _editController.value = TextEditingValue(
      text: current,
      selection: TextSelection.collapsed(offset: current.length),
    );
    setState(() => _editingField = field);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _editFocus.requestFocus();
    });
  }

  void _activateFieldEdit(BuildContext context, CameraTextField field) {
    final GearLabController controller = widget.controller;
    if (!controller.currentStyle.isCameraFieldEnabled(field)) {
      controller.setCameraFieldEnabled(field, true);
    }
    if (context.useTouchSheet) {
      _showQuickEditSheet(context, field);
      return;
    }
    if (_editingField == field) {
      setState(() => _editingField = null);
      return;
    }
    _openDesktopInlineEditor(field);
  }

  Future<void> _showQuickEditSheet(
    BuildContext context,
    CameraTextField field,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GearLabController controller = widget.controller;
    final bool isExif = _isExifField(field);
    await FieldQuickEditSheet.show(
      context,
      listenable: controller,
      fieldLabel: _fieldLabel(l10n, field),
      fieldHint: _fieldHint(l10n, field),
      initialValue: _editorInitialValue(
        field,
        controller.currentStyle,
        controller.selectedPhoto,
      ),
      maxLength: _maxLengthFor(field),
      showReorderControls: true,
      canMoveUp: () =>
          controller.currentStyle.cameraFieldOrder.indexOf(field) > 0,
      canMoveDown: () {
        final List<CameraTextField> order =
            controller.currentStyle.cameraFieldOrder;
        final int idx = order.indexOf(field);
        return idx >= 0 && idx < order.length - 1;
      },
      onMoveUp: () => controller.moveCameraField(field, -1),
      onMoveDown: () => controller.moveCameraField(field, 1),
      onChanged: (String value) {
        if (!controller.currentStyle.isCameraFieldEnabled(field) &&
            value.trim().isNotEmpty) {
          controller.setCameraFieldEnabled(field, true);
        }
        _applyFieldValue(field, value);
      },
      isOverridden: () =>
          isExif &&
          _isOverridden(
            field,
            controller.currentStyle,
            controller.selectedPhoto,
          ),
      onRestoreExif: isExif ? () => _restoreFieldValue(field) : null,
      noteBuilder: (AppLocalizations sheetL10n) {
        if (field == CameraTextField.title) {
          return sheetL10n.cameraTitleSyncNote;
        }
        if (field == CameraTextField.location) {
          return sheetL10n.cameraLocationSyncNote;
        }
        final PhotoExif currentExif =
            controller.selectedPhoto?.exif ?? PhotoExif.empty;
        final String original = _originalExifValue(
          field,
          controller.currentStyle,
          currentExif,
        );
        return original.isNotEmpty
            ? sheetL10n.watermarkExifOriginalNote(original)
            : sheetL10n.watermarkExifManualNote;
      },
    );
  }

  Widget _buildFieldRow({
    required BuildContext context,
    required CameraTextField field,
    required int rank,
    required bool showDividerTop,
    required FieldDragCallbacks drag,
  }) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GearLabController controller = widget.controller;
    final StyleSettings style = controller.currentStyle;
    final PhotoItem? photo = controller.selectedPhoto;
    final bool enabled = style.isCameraFieldEnabled(field);
    final bool canEdit = _canEdit(field, photo);
    final bool isEditing =
        !context.useTouchSheet && _editingField == field && enabled && canEdit;
    final bool isExif = _isExifField(field);
    final bool isOverridden = _isOverridden(field, style, photo);
    final String rawValue = style.resolvedCameraFieldValue(
      field,
      template: controller.template,
      exif: photo?.exif,
    );
    final String previewText = rawValue.isNotEmpty
        ? rawValue
        : (field == CameraTextField.location
              ? l10n.cameraLocationHint
              : (photo == null && isExif
                    ? l10n.exifPendingImport
                    : (canEdit
                          ? l10n.watermarkTapToEditHint
                          : l10n.watermarkFieldEmpty)));

    return ReorderableFieldRow(
      key: ValueKey<CameraTextField>(field),
      label: _fieldLabel(l10n, field),
      previewText: previewText,
      hasValue: rawValue.isNotEmpty,
      enabled: enabled,
      rank: rank,
      editedBadge: photo != null && isExif && isOverridden
          ? l10n.watermarkExifEdited
          : null,
      showDividerTop: showDividerTop,
      drag: drag,
      dragHandleTooltip: l10n.watermarkDragHandle,
      editable: canEdit,
      editing: isEditing,
      editTooltip: l10n.watermarkEditField,
      onActivateEdit: canEdit ? () => _activateFieldEdit(context, field) : null,
      onToggleEnabled: (bool value) {
        if (!value && _editingField == field) {
          setState(() => _editingField = null);
        }
        controller.setCameraFieldEnabled(field, value);
        if (value && canEdit && rawValue.isEmpty) {
          _activateFieldEdit(context, field);
        }
      },
      editor: isEditing
          ? CallbackShortcuts(
              bindings: <ShortcutActivator, VoidCallback>{
                const SingleActivator(LogicalKeyboardKey.escape): () =>
                    setState(() => _editingField = null),
              },
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: GlTextField(
                      controller: _editController,
                      focusNode: _editFocus,
                      hint: field == CameraTextField.title
                          ? controller.template.displayName
                          : _fieldHint(l10n, field),
                      semanticLabel: _fieldLabel(l10n, field),
                      maxLength: _maxLengthFor(field),
                      onChanged: (String text) => _applyFieldValue(field, text),
                      onSubmitted: (_) => setState(() => _editingField = null),
                    ),
                  ),
                  if (isOverridden) ...<Widget>[
                    const SizedBox(width: GlSpace.xs),
                    FieldMiniIconButton(
                      icon: Icons.restart_alt,
                      tooltip: isExif
                          ? l10n.watermarkResetExif
                          : l10n.reset,
                      onPressed: () {
                        final String restored = _restoreFieldValue(field);
                        _editController.value = TextEditingValue(
                          text: restored,
                          selection: TextSelection.collapsed(
                            offset: restored.length,
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GearLabController controller = widget.controller;
    final StyleSettings style = controller.currentStyle;
    final PhotoItem? photo = controller.selectedPhoto;

    final String? photoPath = photo?.path;
    final bool photoChanged = photoPath != _lastPhotoPath;
    _lastPhotoPath = photoPath;
    if (_editingField != null) {
      final CameraTextField active = _editingField!;
      if (!style.isCameraFieldEnabled(active) || !_canEdit(active, photo)) {
        _scheduleCloseEditor();
      } else if (photoChanged || !_editFocus.hasFocus) {
        final String synced = _editorInitialValue(active, style, photo);
        if (_editController.text != synced) {
          _scheduleSyncEditController(synced);
        }
      }
    }

    final List<CameraTextField> fields = style.cameraFieldOrder;
    final int enabledCount = fields.where(style.isCameraFieldEnabled).length;
    final List<int> ranks = List<int>.filled(fields.length, 0);
    int activeRank = 0;
    for (int i = 0; i < fields.length; i++) {
      if (style.isCameraFieldEnabled(fields[i])) {
        ranks[i] = ++activeRank;
      }
    }

    final bool largeText = context.isLargeTextScale;
    final Widget fontPicker = FontPickerField(
      controller: controller,
      selectedFont: style.cameraFont,
      selectedCustomFontFamily: style.cameraCustomFontFamily,
      onSelectFont: controller.setCameraFont,
      onSelectCustomFont: controller.setCameraCustomFont,
      applyMode: ComposeMode.camera,
      showLabel: false,
    );
    final Widget boldToggle = GlIconToggle(
      icon: Icons.format_bold,
      tooltip: l10n.watermarkBold,
      selected: style.cameraBold,
      onTap: () => controller.setCameraBold(!style.cameraBold),
    );
    final Widget italicToggle = GlIconToggle(
      icon: Icons.format_italic,
      tooltip: l10n.watermarkItalic,
      selected: style.cameraItalic,
      onTap: () => controller.setCameraItalic(!style.cameraItalic),
    );

    return GlSection(
      title: l10n.sectionText,
      padding: widget.padding,
      showHeader: widget.showHeader,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlGroupedCard(
            label: l10n.watermarkGroupOrder,
            trailingMeta: '$enabledCount/${fields.length}',
            child: ReorderableFieldList(
              itemCount: fields.length,
              onReorder: controller.reorderCameraField,
              onDragStarted: () {
                if (_editingField != null) {
                  setState(() => _editingField = null);
                }
              },
              itemBuilder:
                  (
                    BuildContext context,
                    int i, {
                    required FieldDragCallbacks drag,
                    required bool isDragging,
                  }) {
                    return _buildFieldRow(
                      context: context,
                      field: fields[i],
                      rank: ranks[i],
                      showDividerTop: i > 0 && !isDragging,
                      drag: drag,
                    );
                  },
            ),
          ),
          if (style.hasAnyCameraTextEnabled) ...<Widget>[
            const SizedBox(height: GlSpace.md),
            GlGroupedCard(
              label: l10n.watermarkGroupStyle,
              child: Padding(
                padding: const EdgeInsets.all(GlSpace.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (largeText) ...<Widget>[
                      fontPicker,
                      const SizedBox(height: GlSpace.sm),
                      Row(
                        children: <Widget>[
                          boldToggle,
                          const SizedBox(width: GlSpace.sm),
                          italicToggle,
                        ],
                      ),
                    ] else
                      Row(
                        children: <Widget>[
                          Expanded(child: fontPicker),
                          const SizedBox(width: GlSpace.sm),
                          boldToggle,
                          const SizedBox(width: GlSpace.xs),
                          italicToggle,
                        ],
                      ),
                    if (style.showTitle) ...<Widget>[
                      const SizedBox(height: GlSpace.md),
                      GlSliderRow(
                        label: l10n.cameraTitleScale,
                        value: style.titleScale,
                        min: StyleSettings.kMinTitleScale,
                        max: StyleSettings.kMaxTitleScale,
                        divisions: 20,
                        valueLabelBuilder: (double v) =>
                            '${(v * 100).round()}%',
                        onChanged: (double v) =>
                            controller.previewStyleTransient(
                              (StyleSettings s) => s.titleScale = v,
                            ),
                        onChangeEnd: controller.setTitleScale,
                      ),
                    ],
                    if (style.hasAnyCameraMetadataEnabled) ...<Widget>[
                      SizedBox(
                        height: style.showTitle ? GlSpace.xs : GlSpace.md,
                      ),
                      GlSliderRow(
                        label: l10n.cameraSubtitleScale,
                        value: style.subtitleScale,
                        min: StyleSettings.kMinSubtitleScale,
                        max: StyleSettings.kMaxSubtitleScale,
                        divisions: 24,
                        valueLabelBuilder: (double v) =>
                            '${(v * 100).round()}%',
                        onChanged: (double v) =>
                            controller.previewStyleTransient(
                              (StyleSettings s) => s.subtitleScale = v,
                            ),
                        onChangeEnd: controller.setSubtitleScale,
                      ),
                      const SizedBox(height: GlSpace.xs),
                      Divider(height: 1, color: context.gl.lineSoft),
                      const SizedBox(height: GlSpace.xs),
                      GlSwitchRow(
                        label: l10n.watermarkUse35mm,
                        value: style.watermark.use35mmFocal,
                        onChanged: controller.setWatermarkUse35mmFocal,
                      ),
                    ],
                  ],
                ),
              ),
            ),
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
    final String splitDisplay = _cameraLayoutLabel(
      l10n,
      style,
      isPortrait: isPortrait,
    );

    return GlSection(
      title: l10n.sectionLayout,
      padding: padding,
      showHeader: showHeader,
      trailing: Text(
        splitDisplay,
        style: GlType.caption.copyWith(
          color: context.gl.ink3,
          fontFeatures: const <FontFeature>[GlType.tabular],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlSegmentedControl<bool>(
            value: style.cameraOnly,
            onChanged: controller.setCameraOnly,
            options: <GlSegmentedOption<bool>>[
              GlSegmentedOption<bool>(
                value: false,
                label: l10n.cameraLayoutPhotoAndBody,
              ),
              GlSegmentedOption<bool>(
                value: true,
                label: l10n.cameraLayoutBodyOnly,
              ),
            ],
          ),
          const SizedBox(height: GlSpace.md),
          GlGroupedCard(
            child: Padding(
              padding: const EdgeInsets.all(GlSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (style.cameraOnly) ...<Widget>[
                    GlField(
                      label: l10n.watermarkAspect,
                      child: GlChoicePillStrip(
                        children: <Widget>[
                          for (final SoloCameraAspect aspect
                              in SoloCameraAspect.values)
                            GlChoicePill(
                              label: aspect.label,
                              selected: style.soloCameraAspect == aspect,
                              onTap: () =>
                                  controller.setSoloCameraAspect(aspect),
                            ),
                        ],
                      ),
                    ),
                    if (!controller.template.isTallBody) ...<Widget>[
                      const SizedBox(height: GlSpace.md),
                      GlField(
                        label: l10n.cameraPortraitOrientation,
                        child: GlSegmentedControl<PortraitCameraOrientation>(
                          value: style.soloCameraOrientation,
                          onChanged: controller.setSoloCameraOrientation,
                          options: <GlSegmentedOption<PortraitCameraOrientation>>[
                            GlSegmentedOption<PortraitCameraOrientation>(
                              value: PortraitCameraOrientation.horizontal,
                              label: l10n.cameraPortraitHorizontal,
                            ),
                            GlSegmentedOption<PortraitCameraOrientation>(
                              value: PortraitCameraOrientation.cw90,
                              label: l10n.cameraPortraitCw90,
                            ),
                            GlSegmentedOption<PortraitCameraOrientation>(
                              value: PortraitCameraOrientation.ccw90,
                              label: l10n.cameraPortraitCcw90,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ] else if (!isPortrait) ...<Widget>[
                    GlField(
                      label: l10n.cameraLandscapeLayout,
                      child: GlChoicePillStrip(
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
                  ] else ...<Widget>[
                    GlField(
                      label: l10n.cameraPortraitLayout,
                      child: GlChoicePillStrip(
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
                                style.portraitLayout ==
                                PortraitPosterLayout.sideSquare,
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
                    if (!controller.template.isTallBody) ...<Widget>[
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
                  ],
                  const SizedBox(height: GlSpace.md),
                  GlSliderRow(
                    label: l10n.cameraSize,
                    value: style.cameraScale,
                    min: 0.34,
                    max: 0.72,
                    divisions: 38,
                    valueLabelBuilder: (double v) => '${(v * 100).round()}%',
                    supporting: style.cameraOnly
                        ? (controller.template.hasScreen
                              ? l10n.cameraSoloLayoutNote
                              : l10n.cameraSoloFilmLayoutNote)
                        : l10n.layoutNote,
                    onChanged: (double v) => controller.previewStyleTransient(
                      (StyleSettings s) => s.cameraScale = v,
                    ),
                    onChangeEnd: controller.setCameraScale,
                  ),
                ],
              ),
            ),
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
                ),
              )
            else
              GlColorSwatches(
                colors: GlBackdrops.all,
                value: color,
                size: 24,
                onChanged: controller.setTopColor,
              ),
            if (!style.cameraOnly) ...<Widget>[
              const SizedBox(height: GlSpace.md),
              ValueListenableBuilder<bool>(
                valueListenable: controller.eyedropperActive,
                builder: (BuildContext context, bool picking, Widget? _) {
                  return Row(
                    children: <Widget>[
                      GlChoicePill(
                        icon: Icons.colorize_outlined,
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
                          picking
                              ? (context.density.touch
                                    ? l10n.cameraEyedropperTouchHint
                                    : l10n.cameraEyedropperHint)
                              : '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GlType.caption.copyWith(color: p.accentText),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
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
                onPressed: () => _pickBgImage(context, l10n),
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
                        onTap: () => _pickBgImage(context, l10n),
                      ),
                      const SizedBox(width: GlSpace.xs),
                      GlIconButton(
                        icon: Icons.close,
                        tooltip: l10n.cameraBgClearImage,
                        size: GlIconSize.md,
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

  Future<void> _pickBgImage(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final CameraBgPickResult result = await controller.pickCameraBgImage(
      dialogTitle: l10n.cameraBgPickImage,
    );
    if (result == CameraBgPickResult.invalidImage && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(l10n.cameraBgInvalidImage)),
        );
    }
  }

  Future<void> _pickColor(BuildContext context) async {
    final Color? color = await GlColorPickerDialog.pick(
      context,
      initial: controller.currentStyle.topColor,
      title: AppLocalizations.of(context).backgroundLabel,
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
    final Widget body = Column(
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
        const SizedBox(height: GlSpace.xs),
        Text(
          l10n.screenNote,
          style: GlType.caption.copyWith(color: context.gl.ink3),
        ),
      ],
    );
    if (!showHeader) {
      return GlGroupedCard(
        label: l10n.sectionScreen,
        child: Padding(padding: const EdgeInsets.all(GlSpace.md), child: body),
      );
    }
    return GlSection(
      title: l10n.sectionScreen,
      padding: padding,
      showHeader: showHeader,
      child: GlGroupedCard(
        child: Padding(padding: const EdgeInsets.all(GlSpace.md), child: body),
      ),
    );
  }
}

class _AddCustomCameraCard extends StatefulWidget {
  const _AddCustomCameraCard({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_AddCustomCameraCard> createState() => _AddCustomCameraCardState();
}

class _AddCustomCameraCardState extends State<_AddCustomCameraCard> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: widget.label,
      onTap: widget.onTap,
      child: Material(
        color: p.sunken,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GlRadius.md),
          side: BorderSide(
            color: _focused ? p.focus : p.lineStrong,
            width: _focused ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onFocusChange: (bool value) {
            if (_focused != value) setState(() => _focused = value);
          },
          onTap: widget.onTap,
          child: SizedBox(
            width: GlSize.cameraCard,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  Icons.add_circle_outline,
                  size: GlIconSize.touch,
                  color: p.ink2,
                ),
                const SizedBox(height: GlSpace.xs),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: GlSpace.xs),
                  child: Text(
                    widget.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GlType.caption.copyWith(
                      color: p.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
