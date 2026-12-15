part of 'editor_page.dart';

// ---------------------------------------------------------------------------
// Shell
// ---------------------------------------------------------------------------

String _exportActionLabel(GearLabController controller, AppLocalizations l10n) {
  if (controller.currentStyle.mode == ComposeMode.collage) {
    final CollageTemplate tpl = controller.currentStyle.collage.template;
    return tpl.isSlice
        ? l10n.collageSliceCount(tpl.sliceCount)
        : l10n.collageExport;
  }
  return l10n.exportWork;
}

IconData _exportActionIcon(GearLabController controller) {
  return controller.currentStyle.mode == ComposeMode.collage &&
          controller.currentStyle.collage.template.isSlice
      ? Icons.grid_on_outlined
      : Icons.download_outlined;
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.controller,
    required this.onPreferences,
    this.onShowShortcuts,
    required this.canUndo,
    required this.canRedo,
    required this.onUndo,
    required this.onRedo,
  });

  final GearLabController controller;
  final VoidCallback onPreferences;
  final VoidCallback? onShowShortcuts;
  final bool canUndo;
  final bool canRedo;
  final VoidCallback onUndo;
  final VoidCallback onRedo;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final String undoTip = controller.platform.isMacOS
        ? '${l10n.undo} (⌘Z)'
        : (controller.platform.isWindows ? '${l10n.undo} (Ctrl+Z)' : l10n.undo);
    final String redoTip = controller.platform.isMacOS
        ? '${l10n.redo} (⇧⌘Z)'
        : (controller.platform.isWindows ? '${l10n.redo} (Ctrl+Y)' : l10n.redo);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final bool largeText = context.isLargeTextScale;
        final bool compactMode =
            width < GlBreakpoint.desktopTopBarCompact || largeText;
        final bool iconOnlyBrand =
            compactMode && (touch || width < GlBreakpoint.desktopTopBarCompact);
        final Widget brand = _Brand(showLabel: !iconOnlyBrand);
        final Widget modeSwitcher = ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: compactMode
                ? GlSize.topBarModeCompactMax
                : GlSize.topBarModeMax,
          ),
          child: _ModeSwitcher(
            controller: controller,
            compact: compactMode,
          ),
        );
        final Widget trailing = Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: <Widget>[
            GlIconButton(
              icon: Icons.undo,
              tooltip: undoTip,
              size: GlIconSize.lg,
              onPressed: canUndo ? onUndo : null,
            ),
            GlIconButton(
              icon: Icons.redo,
              tooltip: redoTip,
              size: GlIconSize.lg,
              onPressed: canRedo ? onRedo : null,
            ),
            if (!compactMode) ...<Widget>[
              const SizedBox(width: GlSpace.xs),
              SizedBox(
                height: GlIconSize.md,
                child: VerticalDivider(width: 1, thickness: 1, color: p.line),
              ),
              const SizedBox(width: GlSpace.xs),
            ],
            _IconPopupMenu<GlThemePreference>(
              tooltip: l10n.theme,
              icon: Theme.of(context).brightness == Brightness.dark
                  ? Icons.dark_mode_outlined
                  : Icons.light_mode_outlined,
              selected: controller.preferences.value.theme,
              items: <(GlThemePreference, String)>[
                (GlThemePreference.system, l10n.themeSystem),
                (GlThemePreference.light, l10n.themeLight),
                (GlThemePreference.dark, l10n.themeDark),
              ],
              onSelected: controller.setThemePreference,
            ),
            if (!touch && onShowShortcuts != null) ...<Widget>[
              const SizedBox(width: GlSpace.xxs),
              GlIconButton(
                icon: Icons.keyboard_outlined,
                tooltip: '${l10n.shortcutsTitle} (?)',
                onPressed: onShowShortcuts,
              ),
            ],
            const SizedBox(width: GlSpace.xxs),
            GlIconButton(
              icon: Icons.tune_outlined,
              tooltip: l10n.preferences,
              onPressed: onPreferences,
            ),
          ],
        );
        return Material(
          color: p.surface,
          child: Container(
            constraints: const BoxConstraints(minHeight: GlSize.topBar),
            padding: EdgeInsets.symmetric(
              horizontal: compactMode ? GlSpace.md : GlSpace.lg,
              vertical: GlSpace.xs,
            ),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.line)),
            ),
            child: compactMode
                ? Row(
                    children: <Widget>[
                      brand,
                      const SizedBox(width: GlSpace.sm),
                      Expanded(child: Center(child: modeSwitcher)),
                      const SizedBox(width: GlSpace.sm),
                      trailing,
                    ],
                  )
                : Row(
                    children: <Widget>[
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: brand,
                        ),
                      ),
                      const SizedBox(width: GlSpace.md),
                      modeSwitcher,
                      const SizedBox(width: GlSpace.md),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: trailing,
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

class _Brand extends StatelessWidget {
  const _Brand({this.showLabel = true});

  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(GlRadius.sm),
          child: Image.asset(
            'assets/app_icon.png',
            width: 24,
            height: 24,
            fit: BoxFit.cover,
          ),
        ),
        if (showLabel) ...<Widget>[
          const SizedBox(width: GlSpace.sm),
          Flexible(
            child: Text(
              'GearLab',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GlType.wordmark.copyWith(color: p.ink),
            ),
          ),
        ],
      ],
    );
  }
}

class _IconPopupMenu<T> extends StatelessWidget {
  const _IconPopupMenu({
    required this.tooltip,
    required this.icon,
    required this.selected,
    required this.items,
    required this.onSelected,
  });

  final String tooltip;
  final IconData icon;
  final T selected;
  final List<(T, String)> items;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final double box = context.density.iconButtonSize;
    return SizedBox.square(
      dimension: box,
      child: PopupMenuButton<T>(
        tooltip: tooltip,
        icon: Icon(icon, color: p.ink2),
        iconSize: GlIconSize.lg,
        padding: EdgeInsets.zero,
        position: PopupMenuPosition.under,
        offset: const Offset(0, GlSpace.xs),
        onSelected: onSelected,
        itemBuilder: (_) => <PopupMenuEntry<T>>[
          for (final (T value, String label) in items)
            PopupMenuItem<T>(
              value: value,
              height: context.density.touch ? context.density.tapTarget : 36,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      label,
                      style: GlType.label.copyWith(
                        color: value == selected ? p.accentText : p.ink,
                        fontWeight: value == selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (value == selected) ...<Widget>[
                    const SizedBox(width: GlSpace.sm),
                    Icon(Icons.check, size: GlIconSize.md, color: p.accent),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DesktopLayout extends StatelessWidget {
  const _DesktopLayout({
    required this.controller,
    required this.wmCustomController,
    required this.wmCustomFocus,
    required this.collageHeaderController,
    required this.collageHeaderFocus,
    required this.medium,
    required this.windowPadding,
    required this.onImport,
    required this.onExport,
    required this.onToggleSyncAll,
    required this.onReset,
    required this.onClear,
    required this.onRemovePhoto,
  });

  final GearLabController controller;
  final TextEditingController wmCustomController;
  final TextEditingController collageHeaderController;
  final FocusNode wmCustomFocus;
  final FocusNode collageHeaderFocus;
  final bool medium;
  final EdgeInsets windowPadding;
  final VoidCallback onImport;
  final ValueChanged<ExportScope?> onExport;
  final VoidCallback onToggleSyncAll;
  final VoidCallback onReset;
  final VoidCallback onClear;
  final ValueChanged<int> onRemovePhoto;

  @override
  Widget build(BuildContext context) {
    final List<ui.DisplayFeature> features =
        MediaQuery.displayFeaturesOf(context);
    final double localOriginLeft = windowPadding.left;
    final double localOriginTop = windowPadding.top + GlSize.topBar;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final double height = constraints.maxHeight;
        final double libraryWidth = width >= GlBreakpoint.wide
            ? GlSize.libraryLarge
            : GlSize.library;
        double inspectorWidth = width >= GlBreakpoint.wide
            ? GlSize.inspectorLarge
            : (medium ? GlSize.inspectorMedium : GlSize.inspector);
        // On foldable/dual-screen hardware with a vertical hinge, align the
        // inspector split to the hinge (mapped from window coords into this
        // body pane below _TopBar and inside outer SafeArea) so the preview
        // stage avoids the crease. On half-opened horizontal folds (tabletop),
        // split stage above the crease and controls below.
        double hingeGap = 0;
        double? tabletopStageHeight;
        double tabletopGap = 0;
        for (final ui.DisplayFeature feature in features) {
          final bool isCrease =
              feature.type == ui.DisplayFeatureType.hinge ||
              feature.type == ui.DisplayFeatureType.fold;
          if (!isCrease) continue;
          final bool isHalfOpened =
              feature.state == ui.DisplayFeatureState.postureHalfOpened;
          if (medium &&
              feature.bounds.height > feature.bounds.width &&
              (feature.type == ui.DisplayFeatureType.hinge || isHalfOpened)) {
            final double localLeft = feature.bounds.left - localOriginLeft;
            final double localRight = feature.bounds.right - localOriginLeft;
            if (localLeft > 240 && localRight < width - 260) {
              hingeGap = feature.bounds.width;
              inspectorWidth = (width - localRight).clamp(
                GlSize.inspectorMedium,
                width * 0.5,
              );
              break;
            }
          } else if (feature.bounds.width > feature.bounds.height &&
              isHalfOpened) {
            final double localTop = feature.bounds.top - localOriginTop;
            final double localBottom = feature.bounds.bottom - localOriginTop;
            if (localTop > 180 && localBottom < height - 180) {
              tabletopStageHeight = localTop;
              tabletopGap = feature.bounds.height;
              break;
            }
          }
        }
        Widget inspector() => _InspectorPane(
          controller: controller,
          wmCustomController: wmCustomController,
          wmCustomFocus: wmCustomFocus,
          collageHeaderController: collageHeaderController,
          collageHeaderFocus: collageHeaderFocus,
          onToggleSyncAll: onToggleSyncAll,
          onReset: onReset,
          onExport: onExport,
        );
        if (tabletopStageHeight != null) {
          return Column(
            children: <Widget>[
              SizedBox(
                height: tabletopStageHeight,
                child: _StagePane(
                  controller: controller,
                  onImport: onImport,
                ),
              ),
              if (tabletopGap > 0) SizedBox(height: tabletopGap),
              Expanded(
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: math.min(libraryWidth, width * 0.44),
                      child: _LibraryPane(
                        controller: controller,
                        onImport: onImport,
                        onClear: onClear,
                        onRemovePhoto: onRemovePhoto,
                      ),
                    ),
                    Expanded(child: inspector()),
                  ],
                ),
              ),
            ],
          );
        }
        if (medium) {
          return Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  children: <Widget>[
                    _PhotoStripHeader(
                      controller: controller,
                      onImport: onImport,
                      onClear: onClear,
                      onRemovePhoto: onRemovePhoto,
                    ),
                    _PhotoStrip(controller: controller),
                    Expanded(
                      child: _StagePane(
                        controller: controller,
                        onImport: onImport,
                      ),
                    ),
                  ],
                ),
              ),
              if (hingeGap > 0) SizedBox(width: hingeGap),
              SizedBox(width: inspectorWidth, child: inspector()),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: libraryWidth,
              child: _LibraryPane(
                controller: controller,
                onImport: onImport,
                onClear: onClear,
                onRemovePhoto: onRemovePhoto,
              ),
            ),
            Expanded(
              child: _StagePane(controller: controller, onImport: onImport),
            ),
            SizedBox(width: inspectorWidth, child: inspector()),
          ],
        );
      },
    );
  }
}

class _ModeSwitcher extends StatelessWidget {
  const _ModeSwitcher({required this.controller, this.compact = false});

  final GearLabController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return GlSegmentedControl<ComposeMode>(
      value: controller.currentStyle.mode,
      onChanged: controller.setComposeMode,
      options: <GlSegmentedOption<ComposeMode>>[
        GlSegmentedOption<ComposeMode>(
          value: ComposeMode.camera,
          label: l10n.modeCameraShort,
          icon: compact ? null : Icons.photo_camera_outlined,
        ),
        GlSegmentedOption<ComposeMode>(
          value: ComposeMode.watermark,
          label: l10n.modeWatermarkShort,
          icon: compact ? null : Icons.branding_watermark_outlined,
        ),
        GlSegmentedOption<ComposeMode>(
          value: ComposeMode.film,
          label: l10n.modeFilmShort,
          icon: compact ? null : Icons.camera_roll_outlined,
        ),
        GlSegmentedOption<ComposeMode>(
          value: ComposeMode.collage,
          label: l10n.modeCollage,
          icon: compact ? null : Icons.grid_view_outlined,
        ),
      ],
    );
  }
}
