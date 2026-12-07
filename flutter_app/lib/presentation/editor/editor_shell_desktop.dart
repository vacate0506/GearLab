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
    required this.onImport,
    required this.onExport,
    required this.onPreferences,
  });

  final GearLabController controller;
  final VoidCallback onImport;
  final ValueChanged<ExportScope?> onExport;
  final VoidCallback onPreferences;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final bool showSubtitle = width >= 880 && textScale <= 1.25;
        final bool showNote =
            width >= GlBreakpoint.topBarBrandNote && textScale <= 1.25;
        final bool compactButtons = width < 820 || textScale > 1.25;
        return Container(
          constraints: const BoxConstraints(minHeight: GlSize.topBar),
          padding: EdgeInsets.symmetric(
            horizontal: compactButtons ? GlSpace.md : GlSpace.xl,
            vertical: GlSpace.xs,
          ),
          decoration: BoxDecoration(
            color: p.surface,
            border: Border(bottom: BorderSide(color: p.line)),
          ),
          child: Row(
            children: <Widget>[
              _Brand(showSubtitle: showSubtitle),
              if (showNote) ...<Widget>[
                const SizedBox(width: GlSpace.xl),
                Expanded(
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.lock_outline, size: 13, color: p.ink3),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            l10n.localOnlyNote,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GlType.caption.copyWith(color: p.ink3),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else
                const Spacer(),
              _ThemeMenu(controller: controller),
              const SizedBox(width: 2),
              _LanguageMenu(controller: controller),
              const SizedBox(width: 2),
              GlIconButton(
                icon: Icons.tune,
                tooltip: l10n.preferences,
                onPressed: onPreferences,
              ),
              const SizedBox(width: GlSpace.sm),
              if (compactButtons) ...<Widget>[
                GlIconButton(
                  icon: Icons.add_photo_alternate_outlined,
                  tooltip: l10n.importPhotos,
                  onPressed: onImport,
                ),
                const SizedBox(width: GlSpace.xs),
                GlIconButton(
                  icon: _exportActionIcon(controller),
                  tooltip: _exportActionLabel(controller, l10n),
                  onPressed: controller.photos.isEmpty
                      ? null
                      : () => onExport(null),
                ),
              ] else ...<Widget>[
                GlButton(
                  label: l10n.importPhotos,
                  icon: Icons.add_photo_alternate_outlined,
                  onPressed: onImport,
                ),
                const SizedBox(width: GlSpace.sm),
                GlButton(
                  label: _exportActionLabel(controller, l10n),
                  icon: _exportActionIcon(controller),
                  onPressed: controller.photos.isEmpty
                      ? null
                      : () => onExport(null),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.showSubtitle});

  final bool showSubtitle;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(GlRadius.sm),
          child: Image.asset(
            'assets/app_icon.png',
            width: 28,
            height: 28,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: GlSpace.sm),
        Text(
          'GEARLAB',
          style: GlType.wordmark.copyWith(color: p.ink),
        ),
        if (showSubtitle) ...<Widget>[
          const SizedBox(width: GlSpace.md),
          Container(width: 1, height: 13, color: p.line),
          const SizedBox(width: GlSpace.md),
          Text(
            l10n.brandSubtitle,
            style: GlType.caption.copyWith(color: p.ink3),
          ),
        ],
      ],
    );
  }
}

class _ThemeMenu extends StatelessWidget {
  const _ThemeMenu({required this.controller});

  final GearLabController controller;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return PopupMenuButton<GlThemePreference>(
      tooltip: l10n.theme,
      padding: EdgeInsets.zero,
      onSelected: controller.setThemePreference,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<GlThemePreference>>[
        CheckedPopupMenuItem<GlThemePreference>(
          value: GlThemePreference.system,
          checked: controller.preferences.value.theme == GlThemePreference.system,
          child: Text(l10n.themeSystem),
        ),
        CheckedPopupMenuItem<GlThemePreference>(
          value: GlThemePreference.light,
          checked: controller.preferences.value.theme == GlThemePreference.light,
          child: Text(l10n.themeLight),
        ),
        CheckedPopupMenuItem<GlThemePreference>(
          value: GlThemePreference.dark,
          checked: controller.preferences.value.theme == GlThemePreference.dark,
          child: Text(l10n.themeDark),
        ),
      ],
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: SizedBox(
          width: context.density.iconButtonSize,
          height: context.density.iconButtonSize,
          child: Icon(
            dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
            size: 18,
            color: p.ink2,
          ),
        ),
      ),
    );
  }
}

class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu({required this.controller});

  final GearLabController controller;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final String? code = controller.preferences.value.localeCode;
    return PopupMenuButton<String>(
      tooltip: l10n.language,
      padding: EdgeInsets.zero,
      onSelected: (String value) {
        controller.setLocaleCode(value == 'system' ? null : value);
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        CheckedPopupMenuItem<String>(
          value: 'system',
          checked: code == null,
          child: Text(l10n.languageSystem),
        ),
        CheckedPopupMenuItem<String>(
          value: 'zh',
          checked: code == 'zh',
          child: Text(l10n.languageZh),
        ),
        CheckedPopupMenuItem<String>(
          value: 'en',
          checked: code == 'en',
          child: Text(l10n.languageEn),
        ),
      ],
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: SizedBox(
          width: context.density.iconButtonSize,
          height: context.density.iconButtonSize,
          child: Icon(Icons.translate, size: 18, color: p.ink2),
        ),
      ),
    );
  }
}

class _DesktopLayout extends StatelessWidget {
  const _DesktopLayout({
    required this.controller,
    required this.titleController,
    required this.subtitleController,
    required this.titleFocus,
    required this.subtitleFocus,
    required this.wmCustomController,
    required this.wmCustomFocus,
    required this.collageHeaderController,
    required this.collageHeaderFocus,
    required this.medium,
    required this.onImport,
    required this.onExport,
    required this.onReset,
    required this.onClear,
    required this.onRemovePhoto,
  });

  final GearLabController controller;
  final TextEditingController titleController;
  final TextEditingController subtitleController;
  final FocusNode titleFocus;
  final FocusNode subtitleFocus;
  final TextEditingController wmCustomController;
  final FocusNode wmCustomFocus;
  final TextEditingController collageHeaderController;
  final FocusNode collageHeaderFocus;
  final bool medium;
  final VoidCallback onImport;
  final ValueChanged<ExportScope?> onExport;
  final VoidCallback onReset;
  final VoidCallback onClear;
  final ValueChanged<int> onRemovePhoto;

  @override
  Widget build(BuildContext context) {
    final List<ui.DisplayFeature> features =
        MediaQuery.displayFeaturesOf(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final double libraryWidth = width >= GlBreakpoint.wide
            ? GlSize.libraryLarge
            : GlSize.library;
        double inspectorWidth = width >= GlBreakpoint.wide
            ? GlSize.inspectorLarge
            : (medium ? GlSize.inspectorMedium : GlSize.inspector);
        // On foldable/dual-screen hardware with a vertical hinge, align the
        // inspector split to the hinge so the preview stage avoids the crease.
        double hingeGap = 0;
        if (medium) {
          for (final ui.DisplayFeature feature in features) {
            final bool isVerticalHinge =
                (feature.type == ui.DisplayFeatureType.hinge ||
                    feature.type == ui.DisplayFeatureType.fold) &&
                feature.bounds.height > feature.bounds.width &&
                feature.bounds.left > 240 &&
                feature.bounds.right < width - 260;
            if (isVerticalHinge) {
              hingeGap = feature.bounds.width;
              inspectorWidth = (width - feature.bounds.right).clamp(
                GlSize.inspectorMedium,
                width * 0.5,
              );
              break;
            }
          }
        }
        Widget inspector() => _InspectorPane(
          controller: controller,
          titleController: titleController,
          subtitleController: subtitleController,
          titleFocus: titleFocus,
          subtitleFocus: subtitleFocus,
          wmCustomController: wmCustomController,
          wmCustomFocus: wmCustomFocus,
          collageHeaderController: collageHeaderController,
          collageHeaderFocus: collageHeaderFocus,
          onReset: onReset,
          onExport: onExport,
        );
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
          value: ComposeMode.collage,
          label: l10n.modeCollage,
          icon: compact ? null : Icons.grid_view_outlined,
        ),
      ],
    );
  }
}
