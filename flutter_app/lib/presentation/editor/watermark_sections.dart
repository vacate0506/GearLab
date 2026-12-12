import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/exif_metadata.dart';
import '../../domain/models.dart';
import '../../domain/watermark_renderer.dart';
import '../../l10n/generated/app_localizations.dart';
import 'color_picker_dialog.dart';
import 'editor_controller.dart';
import 'film_stock_picker.dart';
import 'font_picker_field.dart';

class WatermarkSectionContent extends StatelessWidget {
  const WatermarkSectionContent({
    super.key,
    required this.index,
    required this.controller,
    required this.customController,
    required this.customFocus,
    this.compact = false,
  });

  final int index;
  final GearLabController controller;
  final TextEditingController customController;
  final FocusNode customFocus;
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
    final bool isFilm =
        controller.currentStyle.watermark.layout == WatermarkLayout.film;
    if (isFilm) {
      switch (index) {
        case 0:
          return _FilmEdgeSection(
            controller: controller,
            padding: padding,
            showHeader: !compact,
          );
        case 1:
          return _FilmDateBackSection(
            controller: controller,
            padding: padding,
            showHeader: !compact,
          );
        default:
          return _FilmCraftSection(
            controller: controller,
            padding: padding,
            showHeader: !compact,
          );
      }
    }
    switch (index) {
      case 0:
        return _WatermarkTextSection(
          controller: controller,
          customController: customController,
          customFocus: customFocus,
          padding: padding,
          showHeader: !compact,
        );
      case 1:
        return _WatermarkBackdropSection(
          controller: controller,
          padding: padding,
          showHeader: !compact,
        );
      default:
        return _WatermarkFrameSection(
          controller: controller,
          padding: padding,
          showHeader: !compact,
        );
    }
  }
}

class _WatermarkTextSection extends StatefulWidget {
  const _WatermarkTextSection({
    required this.controller,
    required this.customController,
    required this.customFocus,
    required this.padding,
    required this.showHeader,
  });

  final GearLabController controller;
  final TextEditingController customController;
  final FocusNode customFocus;
  final EdgeInsets padding;
  final bool showHeader;

  @override
  State<_WatermarkTextSection> createState() => _WatermarkTextSectionState();
}

class _WatermarkTextSectionState extends State<_WatermarkTextSection> {
  WatermarkField? _editingField;
  final TextEditingController _exifEditController = TextEditingController();
  final FocusNode _exifEditFocus = FocusNode();
  String? _lastPhotoPath;

  @override
  void dispose() {
    _exifEditController.dispose();
    _exifEditFocus.dispose();
    super.dispose();
  }

  String _fieldLabel(AppLocalizations l10n, WatermarkField field) {
    return switch (field) {
      WatermarkField.model => l10n.watermarkFieldModel,
      WatermarkField.params => l10n.watermarkFieldParams,
      WatermarkField.lens => l10n.watermarkFieldLens,
      WatermarkField.date => l10n.watermarkFieldDate,
      WatermarkField.custom => l10n.watermarkFieldCustom,
    };
  }

  String _fieldHint(AppLocalizations l10n, WatermarkField field) {
    return switch (field) {
      WatermarkField.model => l10n.watermarkModelHint,
      WatermarkField.params => l10n.watermarkParamsHint,
      WatermarkField.lens => l10n.watermarkLensHint,
      WatermarkField.date => l10n.watermarkDateHint,
      WatermarkField.custom => l10n.watermarkCustomHint,
    };
  }

  Future<void> _pickTextColor(BuildContext context, Color initial) async {
    final Color? picked = await GlColorPickerDialog.pick(
      context,
      initial: initial,
      title: AppLocalizations.of(context).watermarkTextColor,
    );
    if (picked != null) widget.controller.setWatermarkTextColor(picked);
  }

  void _openFieldEditor(WatermarkField field, String currentValue) {
    final bool isCustom = field == WatermarkField.custom;
    if (!isCustom) {
      _exifEditController.text = currentValue;
      _exifEditController.selection = TextSelection.collapsed(
        offset: currentValue.length,
      );
    }
    setState(() => _editingField = field);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (isCustom) {
        widget.customFocus.requestFocus();
      } else {
        _exifEditFocus.requestFocus();
      }
    });
  }

  void _toggleFieldEdit(WatermarkField field, String currentValue) {
    if (_editingField == field) {
      setState(() => _editingField = null);
      return;
    }
    _openFieldEditor(field, currentValue);
  }

  void _restoreExifField(WatermarkField field) {
    final GearLabController controller = widget.controller;
    controller.clearSelectedPhotoExifOverride(field);
    final PhotoItem? photo = controller.selectedPhoto;
    final String restored = resolveWatermarkFieldValue(
      field: field,
      settings: controller.currentStyle.watermark,
      exif: photo?.exif ?? PhotoExif.empty,
    );
    _exifEditController.text = restored;
    _exifEditController.selection = TextSelection.collapsed(
      offset: restored.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final GearLabController controller = widget.controller;
    final WatermarkSettings wm = controller.currentStyle.watermark;
    final PhotoItem? photo = controller.selectedPhoto;
    final PhotoExif exif = photo?.exif ?? PhotoExif.empty;

    final String? photoPath = photo?.path;
    if (photoPath != _lastPhotoPath) {
      _lastPhotoPath = photoPath;
      if (_editingField != null && _editingField != WatermarkField.custom) {
        if (photo == null) {
          _editingField = null;
        } else {
          final String nextVal = resolveWatermarkFieldValue(
            field: _editingField!,
            settings: wm,
            exif: exif,
          );
          _exifEditController.text = nextVal;
          _exifEditController.selection = TextSelection.collapsed(
            offset: nextVal.length,
          );
        }
      }
    }

    final Color effectiveInk = effectiveWatermarkInk(wm);
    final bool isAutoColor = wm.textColor == null;
    final String hexCode = GlColorFormat.hex(effectiveInk);
    final bool isSplit = wm.layout == WatermarkLayout.splitBar;

    int activeRank = 0;

    return GlSection(
      title: l10n.watermarkSectionText,
      padding: widget.padding,
      showHeader: widget.showHeader,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _WatermarkLayoutSwitcher(controller: controller),
          if (isSplit) ...<Widget>[
            const SizedBox(height: GlSpace.xs),
            Text(
              l10n.watermarkSplitHint,
              style: GlType.caption.copyWith(color: p.ink3),
            ),
          ],
          const SizedBox(height: GlSpace.md),
          for (int i = 0; i < wm.fieldOrder.length; i++) ...<Widget>[
            Builder(
              builder: (BuildContext context) {
                final WatermarkField field = wm.fieldOrder[i];
                final bool enabled = wm.enabledFields.contains(field);
                final int rank = enabled ? ++activeRank : 0;
                final bool isCustom = field == WatermarkField.custom;
                final bool canEdit = isCustom || photo != null;
                final bool isEditing = _editingField == field && canEdit;
                final bool isOverridden =
                    !isCustom && hasWatermarkFieldOverride(field, exif);
                final String rawValue = resolveWatermarkFieldValue(
                  field: field,
                  settings: wm,
                  exif: exif,
                );
                final String previewText = rawValue.isNotEmpty
                    ? rawValue
                    : (isCustom
                          ? l10n.watermarkCustomHint
                          : l10n.watermarkFieldEmpty);
                final String? slotLabel = isSplit && enabled
                    ? switch (field) {
                        WatermarkField.model ||
                        WatermarkField.date ||
                        WatermarkField.custom => l10n.watermarkSlotLeft,
                        WatermarkField.params ||
                        WatermarkField.lens => l10n.watermarkSlotRight,
                      }
                    : null;
                return _WatermarkFieldRow(
                  label: _fieldLabel(l10n, field),
                  previewText: previewText,
                  hasValue: rawValue.isNotEmpty,
                  enabled: enabled,
                  rank: isSplit ? 0 : rank,
                  slotBadge: slotLabel,
                  editedBadge: isOverridden ? l10n.watermarkExifEdited : null,
                  showReorder: !isSplit,
                  canMoveUp: i > 0,
                  canMoveDown: i < wm.fieldOrder.length - 1,
                  moveUpTooltip: l10n.watermarkMoveUp,
                  moveDownTooltip: l10n.watermarkMoveDown,
                  editable: canEdit,
                  editing: isEditing,
                  editTooltip: isCustom
                      ? l10n.watermarkEditCustom
                      : l10n.watermarkEditField,
                  onToggleEdit: canEdit
                      ? () => _toggleFieldEdit(field, rawValue)
                      : null,
                  onMoveUp: () => controller.moveWatermarkField(field, -1),
                  onMoveDown: () => controller.moveWatermarkField(field, 1),
                  onToggleEnabled: (bool value) {
                    controller.setWatermarkFieldEnabled(field, value);
                    if (value && canEdit && rawValue.isEmpty) {
                      _openFieldEditor(field, rawValue);
                    }
                  },
                  editor: isEditing
                      ? (isCustom
                            ? GlTextField(
                                controller: widget.customController,
                                focusNode: widget.customFocus,
                                hint: _fieldHint(l10n, field),
                                semanticLabel: _fieldLabel(l10n, field),
                                maxLength: 120,
                                onChanged: controller.setWatermarkCustomText,
                              )
                            : Row(
                                children: <Widget>[
                                  Expanded(
                                    child: GlTextField(
                                      controller: _exifEditController,
                                      focusNode: _exifEditFocus,
                                      hint: _fieldHint(l10n, field),
                                      semanticLabel: _fieldLabel(l10n, field),
                                      maxLength: 120,
                                      onChanged: (String text) =>
                                          controller.setSelectedPhotoExifOverride(
                                            field,
                                            text,
                                          ),
                                    ),
                                  ),
                                  if (isOverridden) ...<Widget>[
                                    const SizedBox(width: 4),
                                    _MiniIconButton(
                                      icon: Icons.restart_alt,
                                      tooltip: l10n.watermarkResetExif,
                                      onPressed: () => _restoreExifField(field),
                                    ),
                                  ],
                                ],
                              ))
                      : null,
                );
              },
            ),
            if (i < wm.fieldOrder.length - 1) const SizedBox(height: 6),
          ],
          const SizedBox(height: GlSpace.md),
          Divider(height: 1, color: p.lineSoft),
          const SizedBox(height: GlSpace.md),
          FontPickerField(
            controller: controller,
            selectedFont: wm.font,
            selectedCustomFontFamily: wm.customFontFamily,
            onSelectFont: controller.setWatermarkFont,
            onSelectCustomFont: controller.setWatermarkCustomFont,
            applyMode: ComposeMode.watermark,
          ),
          const SizedBox(height: GlSpace.md),
          GlSwitchRow(
            label: l10n.watermarkUse35mm,
            value: wm.use35mmFocal,
            onChanged: controller.setWatermarkUse35mmFocal,
          ),
          const SizedBox(height: GlSpace.sm),
          GlSliderRow(
            label: l10n.watermarkTextScale,
            value: wm.textScale,
            min: 0.70,
            max: 1.40,
            divisions: 14,
            valueLabelBuilder: (double v) => '${(v * 100).round()}%',
            onChanged: (double v) => controller.previewStyleTransient(
              (StyleSettings s) => s.watermark.textScale = v,
            ),
            onChangeEnd: controller.setWatermarkTextScale,
          ),
          const SizedBox(height: GlSpace.xs),
          Row(
            children: <Widget>[
              Expanded(
                child: GlChoicePill(
                  icon: Icons.format_bold,
                  label: l10n.watermarkBold,
                  selected: wm.bold,
                  expand: true,
                  toggled: true,
                  onTap: () => controller.setWatermarkBold(!wm.bold),
                ),
              ),
              const SizedBox(width: GlSpace.sm),
              Expanded(
                child: GlChoicePill(
                  icon: Icons.format_italic,
                  label: l10n.watermarkItalic,
                  selected: wm.italic,
                  expand: true,
                  toggled: true,
                  onTap: () => controller.setWatermarkItalic(!wm.italic),
                ),
              ),
            ],
          ),
          const SizedBox(height: GlSpace.md),
          Divider(height: 1, color: p.line),
          const SizedBox(height: GlSpace.md),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.watermarkTextColor,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GlType.label.copyWith(color: p.ink2),
                ),
              ),
              const SizedBox(width: GlSpace.sm),
              GlColorHexBadge(
                color: effectiveInk,
                semanticLabel: l10n.watermarkTextColor,
                displayText: isAutoColor
                    ? '${l10n.watermarkTextColorAuto} · $hexCode'
                    : hexCode,
                onTap: () => _pickTextColor(context, effectiveInk),
              ),
            ],
          ),
          const SizedBox(height: GlSpace.sm),
          GlColorSwatches(
            colors: GlBackdrops.watermarkText,
            value: wm.textColor,
            size: 24,
            autoSelected: isAutoColor,
            autoTooltip: l10n.watermarkTextColorAuto,
            onAutoSelected: () => controller.setWatermarkTextColor(null),
            onChanged: controller.setWatermarkTextColor,
            trailing: GlIconButton(
              icon: Icons.palette_outlined,
              tooltip: l10n.watermarkTextColor,
              size: 16,
              onPressed: () => _pickTextColor(context, effectiveInk),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.watermarkTextColorNote,
            style: GlType.caption.copyWith(color: p.ink3),
          ),
        ],
      ),
    );
  }
}

class _WatermarkFieldRow extends StatelessWidget {
  const _WatermarkFieldRow({
    required this.label,
    required this.previewText,
    required this.hasValue,
    required this.enabled,
    required this.rank,
    this.slotBadge,
    this.editedBadge,
    this.showReorder = true,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.moveUpTooltip,
    required this.moveDownTooltip,
    required this.editable,
    required this.editing,
    required this.editTooltip,
    required this.onToggleEdit,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onToggleEnabled,
    this.editor,
  });

  final String label;
  final String previewText;
  final bool hasValue;
  final bool enabled;
  final int rank;
  final String? slotBadge;
  final String? editedBadge;
  final bool showReorder;
  final bool canMoveUp;
  final bool canMoveDown;
  final String moveUpTooltip;
  final String moveDownTooltip;
  final bool editable;
  final bool editing;
  final String editTooltip;
  final VoidCallback? onToggleEdit;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final ValueChanged<bool> onToggleEnabled;
  final Widget? editor;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final List<Widget> actionButtons = <Widget>[
      if (editable)
        _MiniIconButton(
          icon: editing ? Icons.check : Icons.edit_outlined,
          tooltip: editTooltip,
          active: editing,
          onPressed: onToggleEdit,
        ),
      if (showReorder) ...<Widget>[
        _MiniIconButton(
          icon: Icons.arrow_upward,
          tooltip: moveUpTooltip,
          onPressed: canMoveUp ? onMoveUp : null,
        ),
        _MiniIconButton(
          icon: Icons.arrow_downward,
          tooltip: moveDownTooltip,
          onPressed: canMoveDown ? onMoveDown : null,
        ),
      ],
    ];
    return Material(
      color: enabled ? p.raised : p.sunken,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(GlRadius.sm),
        side: BorderSide(color: enabled ? p.line : p.lineSoft),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          GlSpace.md,
          GlSpace.sm,
          GlSpace.sm,
          GlSpace.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: InkWell(
                    mouseCursor: editable
                        ? SystemMouseCursors.click
                        : SystemMouseCursors.basic,
                    onTap: editable ? onToggleEdit : null,
                    borderRadius: BorderRadius.circular(GlRadius.xs),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: touch ? context.density.tapTarget : 0,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GlType.label.copyWith(
                                    color: enabled ? p.ink : p.ink3,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (rank > 0) ...<Widget>[
                                const SizedBox(width: GlSpace.xs),
                                Text(
                                  '#$rank',
                                  style: GlType.numericSmall.copyWith(
                                    color: p.ink3,
                                  ),
                                ),
                              ],
                              for (final String badge in <String>[
                                ?slotBadge,
                                ?editedBadge,
                              ]) ...<Widget>[
                                const SizedBox(width: GlSpace.xs),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.sunken,
                                    borderRadius: BorderRadius.circular(
                                      GlRadius.xs,
                                    ),
                                    border: Border.all(color: p.line),
                                  ),
                                  child: Text(
                                    badge,
                                    style: GlType.micro.copyWith(
                                      color: p.ink2,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (!editing) ...<Widget>[
                            const SizedBox(height: 1),
                            Text(
                              previewText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GlType.caption.copyWith(
                                color: hasValue && enabled ? p.ink2 : p.ink3,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: GlSpace.xs),
                if (!touch) ...actionButtons,
                const SizedBox(width: GlSpace.xxs),
                GlInlineSwitch(
                  semanticLabel: label,
                  value: enabled,
                  onChanged: onToggleEnabled,
                ),
              ],
            ),
            if (touch && actionButtons.isNotEmpty) ...<Widget>[
              const SizedBox(height: GlSpace.xxs),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actionButtons,
              ),
            ],
            if (editor != null) ...<Widget>[
              const SizedBox(height: GlSpace.sm),
              editor!,
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniIconButton extends StatelessWidget {
  const _MiniIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final bool enabled = onPressed != null;
    final double boxSize = touch ? 48 : 24;
    return Semantics(
      button: true,
      enabled: enabled,
      onTap: onPressed,
      excludeSemantics: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: active ? p.accentSoft : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GlRadius.sm),
            side: active ? BorderSide(color: p.accent) : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            mouseCursor: enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onTap: onPressed,
            borderRadius: BorderRadius.circular(GlRadius.sm),
            child: SizedBox(
              width: boxSize,
              height: boxSize,
              child: Icon(
                icon,
                size: touch ? 18 : 13,
                color: !enabled
                    ? p.lineStrong
                    : (active ? p.accent : p.ink2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WatermarkBackdropSection extends StatelessWidget {
  const _WatermarkBackdropSection({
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
    final WatermarkSettings wm = controller.currentStyle.watermark;
    final bool isSolid = wm.bgStyle == WatermarkBgStyle.solid;

    return GlSection(
      title: l10n.watermarkSectionBackdrop,
      padding: padding,
      showHeader: showHeader,
      trailing: isSolid
          ? GlColorHexBadge(
              color: wm.bgColor,
              semanticLabel: l10n.backgroundLabel,
              onTap: () => _pickColor(context),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlSegmentedControl<WatermarkBgStyle>(
            value: wm.bgStyle,
            onChanged: controller.setWatermarkBgStyle,
            options: <GlSegmentedOption<WatermarkBgStyle>>[
              GlSegmentedOption<WatermarkBgStyle>(
                value: WatermarkBgStyle.blur,
                label: l10n.watermarkBgBlur,
              ),
              GlSegmentedOption<WatermarkBgStyle>(
                value: WatermarkBgStyle.solid,
                label: l10n.watermarkBgSolid,
              ),
            ],
          ),
          const SizedBox(height: GlSpace.md),
          if (!isSolid)
            GlSliderRow(
              label: l10n.watermarkBlurAmount,
              value: wm.bgBlur,
              min: 0.20,
              max: 1.00,
              divisions: 16,
              valueLabelBuilder: (double v) => '${(v * 100).round()}%',
              onChanged: (double v) => controller.previewStyleTransient(
                (StyleSettings s) => s.watermark.bgBlur = v,
              ),
              onChangeEnd: controller.setWatermarkBgBlur,
            )
          else ...<Widget>[
            if (!showHeader)
              GlField(
                label: l10n.backgroundLabel,
                trailing: GlColorHexBadge(
                  color: wm.bgColor,
                  semanticLabel: l10n.backgroundLabel,
                  onTap: () => _pickColor(context),
                ),
                child: GlColorSwatches(
                  colors: GlBackdrops.all,
                  value: wm.bgColor,
                  size: 24,
                  onChanged: controller.setWatermarkBgColor,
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
                value: wm.bgColor,
                size: 24,
                onChanged: controller.setWatermarkBgColor,
                trailing: GlIconButton(
                  icon: Icons.palette_outlined,
                  tooltip: l10n.backgroundLabel,
                  size: 16,
                  onPressed: () => _pickColor(context),
                ),
              ),
          ],
          const SizedBox(height: GlSpace.md),
          GlField(
            label: l10n.watermarkAspect,
            child: Wrap(
              spacing: GlSpace.xs,
              runSpacing: GlSpace.xs,
              children: WatermarkAspect.values.map((WatermarkAspect aspect) {
                return GlChoicePill(
                  label: _aspectLabel(l10n, aspect),
                  selected: wm.aspect == aspect,
                  onTap: () => controller.setWatermarkAspect(aspect),
                );
              }).toList(growable: false),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickColor(BuildContext context) async {
    final Color? color = await GlColorPickerDialog.pick(
      context,
      initial: controller.currentStyle.watermark.bgColor,
    );
    if (color != null) controller.setWatermarkBgColor(color);
  }

  static String _aspectLabel(AppLocalizations l10n, WatermarkAspect aspect) {
    return switch (aspect) {
      WatermarkAspect.original => l10n.watermarkAspectOriginal,
      WatermarkAspect.landscape => l10n.watermarkAspectLandscape,
      WatermarkAspect.r9x16 => '9:16',
      WatermarkAspect.r16x9 => '16:9',
      WatermarkAspect.r4x3 => '4:3',
      WatermarkAspect.r3x2 => '3:2',
      WatermarkAspect.r1x1 => '1:1',
      WatermarkAspect.r4x5 => '4:5',
    };
  }
}

class _WatermarkFrameSection extends StatelessWidget {
  const _WatermarkFrameSection({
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
    final WatermarkSettings wm = controller.currentStyle.watermark;

    return GlSection(
      title: l10n.watermarkSectionFrame,
      padding: padding,
      showHeader: showHeader,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlSliderRow(
            label: l10n.watermarkPhotoWidth,
            value: wm.photoWidthRatio,
            min: 0.72,
            max: 0.96,
            divisions: 24,
            valueLabelBuilder: (double v) => '${(v * 100).round()}%',
            onChanged: (double v) => controller.previewStyleTransient(
              (StyleSettings s) => s.watermark.photoWidthRatio = v,
            ),
            onChangeEnd: controller.setWatermarkPhotoWidthRatio,
          ),
          const SizedBox(height: GlSpace.sm),
          GlSwitchRow(
            label: l10n.watermarkRadius,
            value: wm.showRadius,
            onChanged: controller.setWatermarkShowRadius,
          ),
          if (wm.showRadius) ...<Widget>[
            const SizedBox(height: GlSpace.xxs),
            GlSliderRow(
              label: '',
              semanticLabel: l10n.watermarkRadius,
              value: wm.cornerRadius,
              min: 0.0,
              max: 5.0,
              divisions: 50,
              valueLabelBuilder: (double v) => '${v.toStringAsFixed(1)}%',
              onChanged: (double v) => controller.previewStyleTransient(
                (StyleSettings s) => s.watermark.cornerRadius = v,
              ),
              onChangeEnd: controller.setWatermarkCornerRadius,
            ),
          ],
          const SizedBox(height: GlSpace.sm),
          GlSwitchRow(
            label: l10n.watermarkShadow,
            value: wm.showShadow,
            onChanged: controller.setWatermarkShowShadow,
          ),
          if (wm.showShadow) ...<Widget>[
            const SizedBox(height: GlSpace.xxs),
            GlSliderRow(
              label: '',
              semanticLabel: l10n.watermarkShadow,
              value: wm.shadowBlur,
              min: 0.0,
              max: 10.0,
              divisions: 50,
              valueLabelBuilder: (double v) => '${v.toStringAsFixed(1)}%',
              onChanged: (double v) => controller.previewStyleTransient(
                (StyleSettings s) => s.watermark.shadowBlur = v,
              ),
              onChangeEnd: controller.setWatermarkShadowBlur,
            ),
          ],
        ],
      ),
    );
  }
}

class _WatermarkLayoutSwitcher extends StatelessWidget {
  const _WatermarkLayoutSwitcher({required this.controller});

  final GearLabController controller;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return GlSegmentedControl<WatermarkLayout>(
      value: controller.currentStyle.watermark.layout,
      onChanged: controller.setWatermarkLayout,
      options: <GlSegmentedOption<WatermarkLayout>>[
        GlSegmentedOption<WatermarkLayout>(
          value: WatermarkLayout.centered,
          label: l10n.watermarkLayoutCentered,
        ),
        GlSegmentedOption<WatermarkLayout>(
          value: WatermarkLayout.splitBar,
          label: l10n.watermarkLayoutSplit,
        ),
        GlSegmentedOption<WatermarkLayout>(
          value: WatermarkLayout.film,
          label: l10n.watermarkLayoutFilm,
        ),
      ],
    );
  }
}

class _FilmEdgeSection extends StatelessWidget {
  const _FilmEdgeSection({
    required this.controller,
    required this.padding,
    required this.showHeader,
  });

  final GearLabController controller;
  final EdgeInsets padding;
  final bool showHeader;

  static String _formatLabel(AppLocalizations l10n, FilmFormat format) {
    return switch (format) {
      FilmFormat.f135 => l10n.filmFormat135,
      FilmFormat.f135Half => l10n.filmFormat135Half,
      FilmFormat.f135Xpan => l10n.filmFormat135Xpan,
      FilmFormat.f120 => l10n.filmFormat120,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final FilmEdgeSettings film = controller.currentStyle.watermark.filmEdge;
    final PhotoItem? photo = controller.selectedPhoto;
    final bool useMobileSheet = !showHeader || context.useTouchSheet;
    final bool touch = context.density.touch;
    final double toggleWidth = touch ? 168 : 144;
    final bool showSprocketFill =
        film.format.is135 && film.viewMode == FilmViewMode.strip;
    final double? forcedAspect = film.format.forcedCropAspect;
    final bool canPanCrop =
        forcedAspect != null &&
        (photo == null || (photo.aspect - forcedAspect).abs() > 0.01);

    return GlSection(
      title: l10n.filmSectionEdge,
      padding: padding,
      showHeader: showHeader,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _WatermarkLayoutSwitcher(controller: controller),
          const SizedBox(height: GlSpace.lg),
          if (useMobileSheet)
            FilmStockMobileTile(
              selected: film.stock,
              formatLabel: _formatLabel(l10n, film.format),
              onSelected: controller.setFilmStock,
            )
          else
            GlField(
              label: l10n.filmStockLabel,
              child: FilmStockDropdown(
                selected: film.stock,
                onSelected: controller.setFilmStock,
              ),
            ),
          const SizedBox(height: GlSpace.md),
          GlField(
            label: l10n.filmFormatLabel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                GlSegmentedControl<FilmFormat>(
                  value: film.format,
                  onChanged: controller.setFilmFormat,
                  options: <GlSegmentedOption<FilmFormat>>[
                    for (final FilmFormat format in FilmFormat.values)
                      GlSegmentedOption<FilmFormat>(
                        value: format,
                        label: _formatLabel(l10n, format),
                      ),
                  ],
                ),
                if (canPanCrop) ...<Widget>[
                  const SizedBox(height: GlSpace.xs),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.filmCropHint,
                          style: GlType.caption.copyWith(color: context.gl.ink3),
                        ),
                      ),
                      if (film.hasCustomCropAlign) ...<Widget>[
                        const SizedBox(width: GlSpace.xs),
                        GlCompactPill(
                          label: l10n.filmCropReset,
                          onTap: controller.resetFilmCropAlign,
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: GlSpace.md),
          _InlinePropertyRow(
            label: l10n.filmViewLabel,
            control: SizedBox(
              width: MediaQuery.textScalerOf(context).scale(1.0) > 1.25
                  ? null
                  : toggleWidth,
              child: GlSegmentedControl<FilmViewMode>(
                value: film.viewMode,
                onChanged: controller.setFilmViewMode,
                options: <GlSegmentedOption<FilmViewMode>>[
                  GlSegmentedOption<FilmViewMode>(
                    value: FilmViewMode.strip,
                    label: l10n.filmViewStrip,
                  ),
                  GlSegmentedOption<FilmViewMode>(
                    value: FilmViewMode.frame,
                    label: l10n.filmViewFrame,
                  ),
                ],
              ),
            ),
          ),
          if (showSprocketFill) ...<Widget>[
            const SizedBox(height: GlSpace.md),
            _InlinePropertyRow(
              label: l10n.filmSprocketBgLabel,
              control: SizedBox(
                width: MediaQuery.textScalerOf(context).scale(1.0) > 1.25
                    ? null
                    : toggleWidth,
                child: GlSegmentedControl<FilmSprocketBg>(
                  value: film.sprocketBg,
                  onChanged: controller.setFilmSprocketBg,
                  options: <GlSegmentedOption<FilmSprocketBg>>[
                    GlSegmentedOption<FilmSprocketBg>(
                      value: FilmSprocketBg.white,
                      label: l10n.filmSprocketWhite,
                    ),
                    GlSegmentedOption<FilmSprocketBg>(
                      value: FilmSprocketBg.black,
                      label: l10n.filmSprocketBlack,
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: GlSpace.md),
          _InlinePropertyRow(
            label: l10n.filmFrameNumberLabel,
            control: _FilmFrameStepper(
              frameNumber: film.frameNumber,
              maxFrame: film.format.maxFrameNumber,
              onChanged: controller.setFilmFrameNumber,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlinePropertyRow extends StatelessWidget {
  const _InlinePropertyRow({required this.label, required this.control});

  final String label;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    if (textScale > 1.25) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GlType.label.copyWith(color: p.ink2),
          ),
          const SizedBox(height: GlSpace.xs),
          control,
        ],
      );
    }
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GlType.label.copyWith(color: p.ink2),
          ),
        ),
        const SizedBox(width: GlSpace.sm),
        control,
      ],
    );
  }
}

class _FilmFrameStepper extends StatelessWidget {
  const _FilmFrameStepper({
    required this.frameNumber,
    required this.maxFrame,
    required this.onChanged,
  });

  final int frameNumber;
  final int maxFrame;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final bool isAuto = frameNumber == 0;
    final double stepBtnSize = touch ? context.density.tapTarget : 28;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlCompactPill(
          label: l10n.filmFrameAuto,
          selected: isAuto,
          toggled: true,
          onTap: () => onChanged(isAuto ? 1 : 0),
        ),
        if (!isAuto) ...<Widget>[
          const SizedBox(width: GlSpace.xs),
          Material(
            color: p.raised,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(GlRadius.sm),
              side: BorderSide(color: p.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _StepperIconButton(
                  icon: Icons.remove,
                  tooltip: l10n.filmFrameDecrement,
                  size: stepBtnSize,
                  onPressed: frameNumber > 1
                      ? () => onChanged(frameNumber - 1)
                      : null,
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 28),
                  child: Text(
                    frameNumber.toString().padLeft(2, '0'),
                    textAlign: TextAlign.center,
                    style: GlType.numeric.copyWith(
                      color: p.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                _StepperIconButton(
                  icon: Icons.add,
                  tooltip: l10n.filmFrameIncrement,
                  size: stepBtnSize,
                  onPressed: frameNumber < maxFrame
                      ? () => onChanged(frameNumber + 1)
                      : null,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StepperIconButton extends StatelessWidget {
  const _StepperIconButton({
    required this.icon,
    required this.tooltip,
    required this.size,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final double size;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      onTap: onPressed,
      excludeSemantics: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          mouseCursor: enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onTap: onPressed,
          borderRadius: BorderRadius.circular(GlRadius.sm),
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              icon,
              size: 15,
              color: enabled ? p.ink2 : p.lineStrong,
            ),
          ),
        ),
      ),
    );
  }
}

enum _DateBackPlacement {
  inFrameTL,
  inFrameTR,
  inFrameBL,
  inFrameBR,
  interFrame,
}

class _FilmDateBackSection extends StatefulWidget {
  const _FilmDateBackSection({
    required this.controller,
    required this.padding,
    required this.showHeader,
  });

  final GearLabController controller;
  final EdgeInsets padding;
  final bool showHeader;

  @override
  State<_FilmDateBackSection> createState() => _FilmDateBackSectionState();
}

class _FilmDateBackSectionState extends State<_FilmDateBackSection> {
  final TextEditingController _customController = TextEditingController();
  final FocusNode _customFocus = FocusNode();
  String? _lastPhotoPath;

  @override
  void dispose() {
    _customController.dispose();
    _customFocus.dispose();
    super.dispose();
  }

  void _scheduleSyncCustomText(String external, String? photoPath) {
    final bool switchedPhoto = photoPath != _lastPhotoPath;
    _lastPhotoPath = photoPath;
    if ((!switchedPhoto && _customFocus.hasFocus) ||
        _customController.text == external) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _customController.text == external) return;
      if (switchedPhoto && _customFocus.hasFocus) _customFocus.unfocus();
      _customController.value = TextEditingValue(
        text: external,
        selection: TextSelection.collapsed(offset: external.length),
      );
    });
  }

  static _DateBackPlacement _currentPlacement(DateBackSettings date) {
    if (date.position == DateBackPosition.interFrame) {
      return _DateBackPlacement.interFrame;
    }
    return switch (date.corner) {
      DateBackCorner.topLeft => _DateBackPlacement.inFrameTL,
      DateBackCorner.topRight => _DateBackPlacement.inFrameTR,
      DateBackCorner.bottomLeft => _DateBackPlacement.inFrameBL,
      DateBackCorner.bottomRight => _DateBackPlacement.inFrameBR,
    };
  }

  static String _placementLabel(
    AppLocalizations l10n,
    _DateBackPlacement placement,
  ) {
    return switch (placement) {
      _DateBackPlacement.inFrameTL => l10n.dateBackPlacementInFrameTL,
      _DateBackPlacement.inFrameTR => l10n.dateBackPlacementInFrameTR,
      _DateBackPlacement.inFrameBL => l10n.dateBackPlacementInFrameBL,
      _DateBackPlacement.inFrameBR => l10n.dateBackPlacementInFrameBR,
      _DateBackPlacement.interFrame => l10n.dateBackPlacementInterFrame,
    };
  }

  void _applyPlacement(_DateBackPlacement next) {
    final GearLabController controller = widget.controller;
    switch (next) {
      case _DateBackPlacement.interFrame:
        controller.setDateBackPlacement(DateBackPosition.interFrame);
      case _DateBackPlacement.inFrameTL:
        controller.setDateBackPlacement(
          DateBackPosition.inFrame,
          corner: DateBackCorner.topLeft,
        );
      case _DateBackPlacement.inFrameTR:
        controller.setDateBackPlacement(
          DateBackPosition.inFrame,
          corner: DateBackCorner.topRight,
        );
      case _DateBackPlacement.inFrameBL:
        controller.setDateBackPlacement(
          DateBackPosition.inFrame,
          corner: DateBackCorner.bottomLeft,
        );
      case _DateBackPlacement.inFrameBR:
        controller.setDateBackPlacement(
          DateBackPosition.inFrame,
          corner: DateBackCorner.bottomRight,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final GearLabController controller = widget.controller;
    final DateBackSettings date = controller.currentStyle.watermark.dateBack;
    final bool touch = context.density.touch;
    final double toggleWidth = touch ? 168 : 144;
    _scheduleSyncCustomText(date.customText, controller.selectedPhoto?.path);

    final Widget? headerSwitch = widget.showHeader
        ? GlInlineSwitch(
            semanticLabel: l10n.dateBackEnable,
            value: date.enabled,
            onChanged: controller.setDateBackEnabled,
          )
        : null;

    final _DateBackPlacement placement = _currentPlacement(date);

    return GlSection(
      title: l10n.filmSectionDateBack,
      padding: widget.padding,
      showHeader: widget.showHeader,
      trailing: headerSwitch,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!widget.showHeader) ...<Widget>[
            GlSwitchRow(
              label: l10n.dateBackEnable,
              value: date.enabled,
              onChanged: controller.setDateBackEnabled,
            ),
            if (date.enabled) const SizedBox(height: GlSpace.md),
          ],
          if (date.enabled) ...<Widget>[
            GlField(
              label: l10n.dateBackStyleLabel,
              child: GlSegmentedControl<DateBackStyle>(
                value: date.style,
                onChanged: controller.setDateBackStyle,
                options: <GlSegmentedOption<DateBackStyle>>[
                  GlSegmentedOption<DateBackStyle>(
                    value: DateBackStyle.lcd,
                    label: l10n.dateBackStyleLcd,
                  ),
                  GlSegmentedOption<DateBackStyle>(
                    value: DateBackStyle.dotMatrix,
                    label: l10n.dateBackStyleDot,
                  ),
                ],
              ),
            ),
            const SizedBox(height: GlSpace.md),
            _InlinePropertyRow(
              label: l10n.dateBackPositionLabel,
              control: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.textScalerOf(context).scale(1.0) > 1.25
                      ? double.infinity
                      : (touch ? 200 : 168),
                ),
                child: Material(
                    color: p.raised,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(GlRadius.sm),
                      side: BorderSide(color: p.line),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: PopupMenuButton<_DateBackPlacement>(
                      initialValue: placement,
                      tooltip: l10n.dateBackPositionLabel,
                      position: PopupMenuPosition.under,
                      offset: const Offset(0, GlSpace.xs),
                      color: p.raised,
                      elevation: 6,
                      shadowColor: p.shadow,
                      surfaceTintColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(GlRadius.md),
                        side: BorderSide(color: p.line),
                      ),
                      onSelected: _applyPlacement,
                      itemBuilder: (BuildContext _) =>
                          <PopupMenuEntry<_DateBackPlacement>>[
                            for (final _DateBackPlacement opt
                                in _DateBackPlacement.values)
                              PopupMenuItem<_DateBackPlacement>(
                                value: opt,
                                height: touch ? context.density.tapTarget : 36,
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        _placementLabel(l10n, opt),
                                        style: GlType.label.copyWith(
                                          color: opt == placement
                                              ? p.accentText
                                              : p.ink,
                                          fontWeight: opt == placement
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                    if (opt == placement)
                                      Icon(
                                        Icons.check,
                                        size: 15,
                                        color: p.accent,
                                      ),
                                  ],
                                ),
                              ),
                          ],
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: touch
                              ? context.density.tapTarget
                              : GlSize.action,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: GlSpace.md,
                            vertical: GlSpace.xs,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  _placementLabel(l10n, placement),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GlType.label.copyWith(color: p.ink),
                                ),
                              ),
                              const SizedBox(width: GlSpace.xs),
                              Icon(
                                Icons.keyboard_arrow_down,
                                size: 16,
                                color: p.ink2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ),
            const SizedBox(height: GlSpace.md),
            _InlinePropertyRow(
              label: l10n.dateBackOrderLabel,
              control: SizedBox(
                width: context.isLargeTextScale ? null : toggleWidth,
                child: GlSegmentedControl<DateBackOrder>(
                  value: date.dateOrder,
                  onChanged: controller.setDateBackOrder,
                  options: <GlSegmentedOption<DateBackOrder>>[
                    GlSegmentedOption<DateBackOrder>(
                      value: DateBackOrder.ymd,
                      label: l10n.dateBackOrderYmd,
                    ),
                    GlSegmentedOption<DateBackOrder>(
                      value: DateBackOrder.mdy,
                      label: l10n.dateBackOrderMdy,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: GlSpace.md),
            GlSwitchRow(
              label: l10n.dateBackShootingData,
              value: date.showShootingData,
              onChanged: controller.setDateBackShowShootingData,
            ),
            const SizedBox(height: GlSpace.xxs),
            Text(
              l10n.dateBackShootingDataHint,
              style: GlType.caption.copyWith(color: p.ink3),
            ),
            const SizedBox(height: GlSpace.md),
            GlSliderRow(
              label: l10n.dateBackScaleLabel,
              value: date.scale,
              min: 0.60,
              max: 1.60,
              divisions: 20,
              valueLabelBuilder: (double v) => '${v.toStringAsFixed(2)}×',
              onChanged: (double v) => controller.previewStyleTransient(
                (StyleSettings s) => s.watermark.dateBack.scale = v,
              ),
              onChangeEnd: controller.setDateBackScale,
            ),
            const SizedBox(height: GlSpace.xs),
            GlSliderRow(
              label: l10n.dateBackIntensityLabel,
              value: date.intensity,
              min: 0.0,
              max: 6.0,
              divisions: 24,
              valueLabelBuilder: (double v) => '${v.toStringAsFixed(1)} EV',
              onChanged: (double v) => controller.previewStyleTransient(
                (StyleSettings s) => s.watermark.dateBack.intensity = v,
              ),
              onChangeEnd: controller.setDateBackIntensity,
            ),
            const SizedBox(height: GlSpace.md),
            GlField(
              label: l10n.dateBackCustomLabel,
              child: GlTextField(
                controller: _customController,
                focusNode: _customFocus,
                hint: l10n.dateBackCustomHint,
                semanticLabel: l10n.dateBackCustomLabel,
                maxLength: 40,
                onChanged: controller.setDateBackCustomText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilmCraftSection extends StatefulWidget {
  const _FilmCraftSection({
    required this.controller,
    required this.padding,
    required this.showHeader,
  });

  final GearLabController controller;
  final EdgeInsets padding;
  final bool showHeader;

  @override
  State<_FilmCraftSection> createState() => _FilmCraftSectionState();
}

class _FilmCraftSectionState extends State<_FilmCraftSection> {
  final TextEditingController _edgeTextController = TextEditingController();
  final FocusNode _edgeTextFocus = FocusNode();
  String? _lastPhotoPath;

  @override
  void dispose() {
    _edgeTextController.dispose();
    _edgeTextFocus.dispose();
    super.dispose();
  }

  void _scheduleSyncEdgeText(String external, String? photoPath) {
    final bool switchedPhoto = photoPath != _lastPhotoPath;
    _lastPhotoPath = photoPath;
    if ((!switchedPhoto && _edgeTextFocus.hasFocus) ||
        _edgeTextController.text == external) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _edgeTextController.text == external) return;
      if (switchedPhoto && _edgeTextFocus.hasFocus) _edgeTextFocus.unfocus();
      _edgeTextController.value = TextEditingValue(
        text: external,
        selection: TextSelection.collapsed(offset: external.length),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GearLabController controller = widget.controller;
    final FilmEdgeSettings film = controller.currentStyle.watermark.filmEdge;
    _scheduleSyncEdgeText(film.customEdgeText, controller.selectedPhoto?.path);

    return GlSection(
      title: l10n.filmSectionCraft,
      padding: widget.padding,
      showHeader: widget.showHeader,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlSliderRow(
            label: l10n.filmEdgeFogLabel,
            value: film.edgeFog,
            min: 0.0,
            max: 2.0,
            divisions: 40,
            valueLabelBuilder: (double v) => v.toStringAsFixed(2),
            onChanged: (double v) => controller.previewStyleTransient(
              (StyleSettings s) => s.watermark.filmEdge.edgeFog = v,
            ),
            onChangeEnd: controller.setFilmEdgeFog,
          ),
          const SizedBox(height: GlSpace.xs),
          GlSliderRow(
            label: l10n.filmLightLeakLabel,
            value: film.lightLeak,
            min: 0.0,
            max: 2.0,
            divisions: 40,
            valueLabelBuilder: (double v) => v.toStringAsFixed(2),
            onChanged: (double v) => controller.previewStyleTransient(
              (StyleSettings s) => s.watermark.filmEdge.lightLeak = v,
            ),
            onChangeEnd: controller.setFilmLightLeak,
          ),
          const SizedBox(height: GlSpace.md),
          GlField(
            label: l10n.filmBodyAndRollLabel,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: GlButton(
                    label: l10n.filmSwapCamera,
                    icon: Icons.camera_alt_outlined,
                    onPressed: controller.randomizeFilmCameraSeed,
                  ),
                ),
                const SizedBox(width: GlSpace.sm),
                Expanded(
                  child: GlButton(
                    label: l10n.filmAdvanceFrame,
                    icon: Icons.skip_next_outlined,
                    onPressed: controller.advanceFilmFrameSeed,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: GlSpace.md),
          GlField(
            label: l10n.filmCustomEdgeLabel,
            child: GlTextField(
              controller: _edgeTextController,
              focusNode: _edgeTextFocus,
              hint: l10n.filmCustomEdgeHint,
              semanticLabel: l10n.filmCustomEdgeLabel,
              maxLength: 48,
              onChanged: controller.setFilmCustomEdgeText,
            ),
          ),
        ],
      ),
    );
  }
}
