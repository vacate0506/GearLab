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

  String _fontLabel(AppLocalizations l10n, WatermarkFont font) {
    return switch (font) {
      WatermarkFont.system => l10n.watermarkFontSystem,
      WatermarkFont.sans => l10n.watermarkFontSans,
      WatermarkFont.serif => l10n.watermarkFontSerif,
      WatermarkFont.mono => l10n.watermarkFontMono,
    };
  }

  Future<void> _pickTextColor(BuildContext context, Color initial) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Color? picked = await showDialog<Color>(
      context: context,
      builder: (BuildContext context) => GlColorPickerDialog(
        initial: initial,
        title: l10n.watermarkTextColor,
      ),
    );
    if (picked != null) {
      widget.controller.setWatermarkTextColor(picked);
    }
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
      fallbackTemplate: controller.template,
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
    final CameraTemplate fallback = controller.template;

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
            fallbackTemplate: fallback,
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
          GlSegmentedControl<WatermarkLayout>(
            value: wm.layout,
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
            ],
          ),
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
                  fallbackTemplate: fallback,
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
          GlField(
            label: l10n.watermarkFont,
            child: Row(
              children: <Widget>[
                for (int i = 0; i < WatermarkFont.values.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: GlSpace.xs),
                  Expanded(
                    child: GlChoicePill(
                      label: _fontLabel(l10n, WatermarkFont.values[i]),
                      fontFamily: resolveWatermarkFontFamily(
                        WatermarkFont.values[i],
                      ),
                      selected: wm.font == WatermarkFont.values[i],
                      expand: true,
                      onTap: () =>
                          controller.setWatermarkFont(WatermarkFont.values[i]),
                    ),
                  ),
                ],
              ],
            ),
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
            valueLabel: '${(wm.textScale * 100).round()}%',
            onChanged: controller.setWatermarkTextScale,
          ),
          const SizedBox(height: 4),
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
              icon: Icons.colorize_outlined,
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
    return Container(
      padding: const EdgeInsets.fromLTRB(
        GlSpace.md,
        GlSpace.sm,
        GlSpace.sm,
        GlSpace.sm,
      ),
      decoration: BoxDecoration(
        color: enabled ? p.raised : p.sunken,
        borderRadius: BorderRadius.circular(GlRadius.sm),
        border: Border.all(color: enabled ? p.line : p.lineSoft),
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
                  child: Column(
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
                              style: GlType.numeric.copyWith(
                                color: p.ink3,
                                fontSize: 11,
                              ),
                            ),
                          ],
                          if (slotBadge != null) ...<Widget>[
                            const SizedBox(width: GlSpace.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: p.sunken,
                                borderRadius: BorderRadius.circular(GlRadius.xs),
                                border: Border.all(color: p.line),
                              ),
                              child: Text(
                                slotBadge!,
                                style: GlType.micro.copyWith(
                                  color: p.ink2,
                                  fontSize: 10,
                                  height: 1.2,
                                ),
                              ),
                            ),
                          ],
                          if (editedBadge != null) ...<Widget>[
                            const SizedBox(width: GlSpace.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: p.sunken,
                                borderRadius: BorderRadius.circular(GlRadius.xs),
                                border: Border.all(color: p.line),
                              ),
                              child: Text(
                                editedBadge!,
                                style: GlType.micro.copyWith(
                                  color: p.ink2,
                                  fontSize: 10,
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
              const SizedBox(width: 4),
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
              const SizedBox(width: 2),
              if (context.density.touch)
                Semantics(
                  label: label,
                  toggled: enabled,
                  child: Switch(
                    value: enabled,
                    onChanged: onToggleEnabled,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                  ),
                )
              else
                Semantics(
                  label: label,
                  toggled: enabled,
                  child: SizedBox(
                    height: 24,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: Switch(
                        value: enabled,
                        onChanged: onToggleEnabled,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (editor != null) ...<Widget>[
            const SizedBox(height: 6),
            editor!,
          ],
        ],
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
    final GlPalette p = context.gl;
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
              valueLabel: '${(wm.bgBlur * 100).round()}%',
              onChanged: controller.setWatermarkBgBlur,
            )
          else ...<Widget>[
            GlColorSwatches(
              colors: GlBackdrops.all,
              value: wm.bgColor,
              size: 24,
              onChanged: controller.setWatermarkBgColor,
            ),
            const SizedBox(height: GlSpace.sm),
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
                    GlColorFormat.hex(wm.bgColor),
                    style: GlType.numeric.copyWith(color: p.ink3),
                  ),
                ),
              ],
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
    final Color? color = await showDialog<Color>(
      context: context,
      builder: (BuildContext context) => GlColorPickerDialog(
        initial: controller.currentStyle.watermark.bgColor,
      ),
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
            valueLabel: '${(wm.photoWidthRatio * 100).round()}%',
            onChanged: controller.setWatermarkPhotoWidthRatio,
          ),
          const SizedBox(height: GlSpace.sm),
          GlSwitchRow(
            label: l10n.watermarkRadius,
            value: wm.showRadius,
            onChanged: controller.setWatermarkShowRadius,
          ),
          if (wm.showRadius) ...<Widget>[
            const SizedBox(height: 2),
            GlSliderRow(
              label: '',
              semanticLabel: l10n.watermarkRadius,
              value: wm.cornerRadius,
              min: 0.0,
              max: 5.0,
              divisions: 50,
              valueLabel: '${wm.cornerRadius.toStringAsFixed(1)}%',
              onChanged: controller.setWatermarkCornerRadius,
            ),
          ],
          const SizedBox(height: GlSpace.sm),
          GlSwitchRow(
            label: l10n.watermarkShadow,
            value: wm.showShadow,
            onChanged: controller.setWatermarkShowShadow,
          ),
          if (wm.showShadow) ...<Widget>[
            const SizedBox(height: 2),
            GlSliderRow(
              label: '',
              semanticLabel: l10n.watermarkShadow,
              value: wm.shadowBlur,
              min: 0.0,
              max: 10.0,
              divisions: 50,
              valueLabel: '${wm.shadowBlur.toStringAsFixed(1)}%',
              onChanged: controller.setWatermarkShadowBlur,
            ),
          ],
        ],
      ),
    );
  }
}
