import 'package:flutter/services.dart';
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
import 'quick_text_edit_sheet.dart';
import 'reorderable_field_list.dart';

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
            GlSpace.lg,
            GlSpace.lg,
            GlSpace.lg,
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

class FilmSectionContent extends StatelessWidget {
  const FilmSectionContent({
    super.key,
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

const List<WatermarkField> _kSplitLeftFields = <WatermarkField>[
  WatermarkField.model,
  WatermarkField.date,
  WatermarkField.custom,
];

const List<WatermarkField> _kSplitRightFields = <WatermarkField>[
  WatermarkField.params,
  WatermarkField.lens,
];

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

  String _originalExifValue(
    WatermarkField field,
    WatermarkSettings wm,
    PhotoExif exif,
  ) {
    if (field == WatermarkField.custom) return '';
    final PhotoExif stripped = switch (field) {
      WatermarkField.model => exif.copyWith(clearCustomModel: true),
      WatermarkField.params => exif.copyWith(clearCustomParams: true),
      WatermarkField.lens => exif.copyWith(clearCustomLens: true),
      WatermarkField.date => exif.copyWith(clearCustomDate: true),
      WatermarkField.custom => exif,
    };
    return resolveWatermarkFieldValue(
      field: field,
      settings: wm,
      exif: stripped,
    );
  }

  Future<void> _pickTextColor(BuildContext context, Color initial) async {
    final Color? picked = await GlColorPickerDialog.pick(
      context,
      initial: initial,
      title: AppLocalizations.of(context).watermarkTextColor,
      enableAlpha: true,
    );
    if (picked != null) widget.controller.setWatermarkTextColor(picked);
  }

  void _openDesktopInlineEditor(WatermarkField field, String currentValue) {
    final bool isCustom = field == WatermarkField.custom;
    if (!isCustom) {
      _exifEditController.value = TextEditingValue(
        text: currentValue,
        selection: TextSelection.collapsed(offset: currentValue.length),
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

  void _scheduleSyncExifController(String nextVal) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          _editingField == null ||
          _editingField == WatermarkField.custom) {
        return;
      }
      if (_exifEditController.text == nextVal) return;
      _exifEditController.value = TextEditingValue(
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

  void _activateFieldEdit(
    BuildContext context,
    WatermarkField field,
    String currentValue,
  ) {
    final GearLabController controller = widget.controller;
    if (!controller.currentStyle.watermark.enabledFields.contains(field)) {
      controller.setWatermarkFieldEnabled(field, true);
    }
    if (context.useTouchSheet) {
      _showQuickEditSheet(context, field);
      return;
    }
    if (_editingField == field) {
      setState(() => _editingField = null);
      return;
    }
    _openDesktopInlineEditor(field, currentValue);
  }

  Future<void> _showQuickEditSheet(
    BuildContext context,
    WatermarkField field,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GearLabController controller = widget.controller;
    final WatermarkSettings wm = controller.currentStyle.watermark;
    final PhotoExif exif = controller.selectedPhoto?.exif ?? PhotoExif.empty;
    final bool isCustom = field == WatermarkField.custom;
    final String initial = resolveWatermarkFieldValue(
      field: field,
      settings: wm,
      exif: exif,
    );
    await FieldQuickEditSheet.show(
      context,
      listenable: controller,
      fieldLabel: _fieldLabel(l10n, field),
      fieldHint: _fieldHint(l10n, field),
      initialValue: initial,
      showReorderControls: wm.layout == WatermarkLayout.centered,
      canMoveUp: () => controller.currentStyle.watermark.fieldOrder.indexOf(field) > 0,
      canMoveDown: () {
        final List<WatermarkField> order = controller.currentStyle.watermark.fieldOrder;
        final int idx = order.indexOf(field);
        return idx >= 0 && idx < order.length - 1;
      },
      onMoveUp: () => controller.moveWatermarkField(field, -1),
      onMoveDown: () => controller.moveWatermarkField(field, 1),
      onChanged: (String value) {
        if (isCustom) {
          controller.setWatermarkCustomText(value);
        } else {
          controller.setSelectedPhotoExifOverride(field, value);
        }
      },
      isOverridden: () {
        if (isCustom) return false;
        final PhotoExif currentExif =
            controller.selectedPhoto?.exif ?? PhotoExif.empty;
        return hasWatermarkFieldOverride(field, currentExif);
      },
      onRestoreExif: isCustom
          ? null
          : () {
              controller.clearSelectedPhotoExifOverride(field);
              final PhotoExif currentExif =
                  controller.selectedPhoto?.exif ?? PhotoExif.empty;
              return resolveWatermarkFieldValue(
                field: field,
                settings: controller.currentStyle.watermark,
                exif: currentExif,
              );
            },
      noteBuilder: (AppLocalizations sheetL10n) {
        if (isCustom) return sheetL10n.watermarkCustomSyncNote;
        final PhotoExif currentExif =
            controller.selectedPhoto?.exif ?? PhotoExif.empty;
        final String original = _originalExifValue(
          field,
          controller.currentStyle.watermark,
          currentExif,
        );
        return original.isNotEmpty
            ? sheetL10n.watermarkExifOriginalNote(original)
            : sheetL10n.watermarkExifManualNote;
      },
    );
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
    _exifEditController.value = TextEditingValue(
      text: restored,
      selection: TextSelection.collapsed(offset: restored.length),
    );
  }

  Widget _buildFieldRow({
    required BuildContext context,
    required WatermarkField field,
    required bool isSplit,
    required int rank,
    required bool showDividerTop,
    FieldDragCallbacks? drag,
  }) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GearLabController controller = widget.controller;
    final WatermarkSettings wm = controller.currentStyle.watermark;
    final PhotoItem? photo = controller.selectedPhoto;
    final PhotoExif exif = photo?.exif ?? PhotoExif.empty;
    final bool enabled = wm.enabledFields.contains(field);
    final bool isCustom = field == WatermarkField.custom;
    final bool canEdit = isCustom || photo != null;
    final bool isEditing =
        !context.useTouchSheet && _editingField == field && enabled && canEdit;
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
              : (photo == null
                    ? l10n.exifPendingImport
                    : (canEdit
                          ? l10n.watermarkTapToEditHint
                          : l10n.watermarkFieldEmpty)));

    return ReorderableFieldRow(
      key: ValueKey<WatermarkField>(field),
      label: _fieldLabel(l10n, field),
      previewText: previewText,
      hasValue: rawValue.isNotEmpty,
      enabled: enabled,
      rank: isSplit ? 0 : rank,
      editedBadge: isOverridden ? l10n.watermarkExifEdited : null,
      showDividerTop: showDividerTop,
      drag: drag,
      dragHandleTooltip: l10n.watermarkDragHandle,
      editable: canEdit,
      editing: isEditing,
      editTooltip: isCustom
          ? l10n.watermarkEditCustom
          : l10n.watermarkEditField,
      onActivateEdit: canEdit
          ? () => _activateFieldEdit(context, field, rawValue)
          : null,
      onToggleEnabled: (bool value) {
        if (!value && _editingField == field) {
          setState(() => _editingField = null);
        }
        controller.setWatermarkFieldEnabled(field, value);
        if (value && canEdit && rawValue.isEmpty) {
          _activateFieldEdit(context, field, rawValue);
        }
      },
      editor: isEditing
          ? CallbackShortcuts(
              bindings: <ShortcutActivator, VoidCallback>{
                const SingleActivator(LogicalKeyboardKey.escape): () =>
                    setState(() => _editingField = null),
              },
              child: isCustom
                  ? GlTextField(
                      controller: widget.customController,
                      focusNode: widget.customFocus,
                      hint: _fieldHint(l10n, field),
                      semanticLabel: _fieldLabel(l10n, field),
                      maxLength: 120,
                      onChanged: controller.setWatermarkCustomText,
                      onSubmitted: (_) => setState(() => _editingField = null),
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
                            onSubmitted: (_) =>
                                setState(() => _editingField = null),
                          ),
                        ),
                        if (isOverridden) ...<Widget>[
                          const SizedBox(width: GlSpace.xs),
                          FieldMiniIconButton(
                            icon: Icons.restart_alt,
                            tooltip: l10n.watermarkResetExif,
                            onPressed: () => _restoreExifField(field),
                          ),
                        ],
                      ],
                    ),
            )
          : null,
    );
  }

  Widget _buildSplitFieldGroups(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final WatermarkSettings wm = widget.controller.currentStyle.watermark;
    int countEnabled(List<WatermarkField> fields) =>
        fields.where(wm.enabledFields.contains).length;

    Widget buildGroup(String label, List<WatermarkField> fields) {
      return GlGroupedCard(
        label: label,
        trailingMeta: '${countEnabled(fields)}/${fields.length}',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < fields.length; i++)
              _buildFieldRow(
                context: context,
                field: fields[i],
                isSplit: true,
                rank: 0,
                showDividerTop: i > 0,
              ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        buildGroup(l10n.watermarkGroupLeft, _kSplitLeftFields),
        const SizedBox(height: GlSpace.md),
        buildGroup(l10n.watermarkGroupRight, _kSplitRightFields),
      ],
    );
  }

  Widget _buildCenteredFieldList(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GearLabController controller = widget.controller;
    final WatermarkSettings wm = controller.currentStyle.watermark;
    final List<WatermarkField> fields = wm.fieldOrder;
    final int enabledCount = fields.where(wm.enabledFields.contains).length;

    final List<int> ranks = List<int>.filled(fields.length, 0);
    int activeRank = 0;
    for (int i = 0; i < fields.length; i++) {
      if (wm.enabledFields.contains(fields[i])) {
        ranks[i] = ++activeRank;
      }
    }

    return GlGroupedCard(
      label: l10n.watermarkGroupOrder,
      trailingMeta: '$enabledCount/${fields.length}',
      child: ReorderableFieldList(
        itemCount: fields.length,
        onReorder: controller.reorderWatermarkField,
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
                isSplit: false,
                rank: ranks[i],
                showDividerTop: i > 0 && !isDragging,
                drag: drag,
              );
            },
      ),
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
    final bool photoChanged = photoPath != _lastPhotoPath;
    _lastPhotoPath = photoPath;
    if (_editingField != null) {
      final WatermarkField active = _editingField!;
      final bool isCustom = active == WatermarkField.custom;
      final bool canEdit = isCustom || photo != null;
      if (!wm.enabledFields.contains(active) || !canEdit) {
        _scheduleCloseEditor();
      } else if (!isCustom && (photoChanged || !_exifEditFocus.hasFocus)) {
        final String nextVal = resolveWatermarkFieldValue(
          field: active,
          settings: wm,
          exif: exif,
        );
        if (_exifEditController.text != nextVal) {
          _scheduleSyncExifController(nextVal);
        }
      }
    }

    final Color effectiveInk = effectiveWatermarkInk(wm);
    final bool isAutoColor = wm.textColor == null;
    final String hexCode = GlColorFormat.hex(effectiveInk);
    final bool isSplit = wm.layout == WatermarkLayout.splitBar;
    final bool largeText = context.isLargeTextScale;

    final Widget fontPicker = FontPickerField(
      controller: controller,
      selectedFont: wm.font,
      selectedCustomFontFamily: wm.customFontFamily,
      onSelectFont: controller.setWatermarkFont,
      onSelectCustomFont: controller.setWatermarkCustomFont,
      applyMode: ComposeMode.watermark,
      showLabel: false,
    );
    final Widget boldToggle = GlIconToggle(
      icon: Icons.format_bold,
      tooltip: l10n.watermarkBold,
      selected: wm.bold,
      onTap: () => controller.setWatermarkBold(!wm.bold),
    );
    final Widget italicToggle = GlIconToggle(
      icon: Icons.format_italic,
      tooltip: l10n.watermarkItalic,
      selected: wm.italic,
      onTap: () => controller.setWatermarkItalic(!wm.italic),
    );

    return GlSection(
      title: l10n.watermarkSectionText,
      padding: widget.padding,
      showHeader: widget.showHeader,
      showTopBorder: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _WatermarkLayoutSwitcher(controller: controller),
          const SizedBox(height: GlSpace.md),
          if (isSplit)
            _buildSplitFieldGroups(context)
          else
            _buildCenteredFieldList(context),
          const SizedBox(height: GlSpace.lg),
          GlGroupedCard(
            label: l10n.watermarkGroupStyle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: GlSpace.md,
                    vertical: GlSpace.xxs,
                  ),
                  child: GlSwitchRow(
                    label: l10n.watermarkUse35mm,
                    value: wm.use35mmFocal,
                    onChanged: controller.setWatermarkUse35mmFocal,
                  ),
                ),
                Divider(height: 1, color: p.lineSoft),
                Padding(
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
                      const SizedBox(height: GlSpace.md),
                      GlSliderRow(
                        label: l10n.watermarkTextScale,
                        value: wm.textScale,
                        min: 0.70,
                        max: 1.40,
                        divisions: 14,
                        valueLabelBuilder: (double v) =>
                            '${(v * 100).round()}%',
                        onChanged: (double v) => controller.previewStyleTransient(
                          (StyleSettings s) => s.watermark.textScale = v,
                        ),
                        onChangeEnd: controller.setWatermarkTextScale,
                      ),
                      const SizedBox(height: GlSpace.sm),
                      Divider(height: 1, color: p.lineSoft),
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
                        onAutoSelected: () =>
                            controller.setWatermarkTextColor(null),
                        onChanged: controller.setWatermarkTextColor,
                        trailing: GlIconButton(
                          icon: Icons.palette_outlined,
                          tooltip: l10n.watermarkTextColor,
                          size: 16,
                          onPressed: () =>
                              _pickTextColor(context, effectiveInk),
                        ),
                      ),
                    ],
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
            child: GlChoicePillStrip(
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
    final GlPalette p = context.gl;
    final WatermarkSettings wm = controller.currentStyle.watermark;

    return GlSection(
      title: l10n.watermarkSectionFrame,
      padding: padding,
      showHeader: showHeader,
      child: GlGroupedCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                GlSpace.md,
                GlSpace.md,
                GlSpace.md,
                GlSpace.sm,
              ),
              child: GlSliderRow(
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
            ),
            Divider(height: 1, color: p.lineSoft),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: GlSpace.md,
                vertical: GlSpace.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  GlSwitchRow(
                    label: l10n.watermarkRadius,
                    value: wm.showRadius,
                    onChanged: controller.setWatermarkShowRadius,
                  ),
                  if (wm.showRadius)
                    GlSliderRow(
                      label: '',
                      semanticLabel: l10n.watermarkRadius,
                      value: wm.cornerRadius,
                      min: 0.0,
                      max: 5.0,
                      divisions: 50,
                      valueLabelBuilder: (double v) =>
                          '${v.toStringAsFixed(1)}%',
                      onChanged: (double v) => controller.previewStyleTransient(
                        (StyleSettings s) => s.watermark.cornerRadius = v,
                      ),
                      onChangeEnd: controller.setWatermarkCornerRadius,
                    ),
                ],
              ),
            ),
            Divider(height: 1, color: p.lineSoft),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: GlSpace.md,
                vertical: GlSpace.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  GlSwitchRow(
                    label: l10n.watermarkShadow,
                    value: wm.showShadow,
                    onChanged: controller.setWatermarkShowShadow,
                  ),
                  if (wm.showShadow)
                    GlSliderRow(
                      label: '',
                      semanticLabel: l10n.watermarkShadow,
                      value: wm.shadowBlur,
                      min: 0.0,
                      max: 10.0,
                      divisions: 50,
                      valueLabelBuilder: (double v) =>
                          '${v.toStringAsFixed(1)}%',
                      onChanged: (double v) => controller.previewStyleTransient(
                        (StyleSettings s) => s.watermark.shadowBlur = v,
                      ),
                      onChangeEnd: controller.setWatermarkShadowBlur,
                    ),
                ],
              ),
            ),
          ],
        ),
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
      showTopBorder: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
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
          neutralActive: true,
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
            if (context.useTouchSheet)
              GlField(
                label: l10n.dateBackPositionLabel,
                child: GlChoicePillStrip(
                  children: <Widget>[
                    for (final _DateBackPlacement opt
                        in _DateBackPlacement.values)
                      GlChoicePill(
                        label: _placementLabel(l10n, opt),
                        selected: opt == placement,
                        onTap: () => _applyPlacement(opt),
                      ),
                  ],
                ),
              )
            else
              _InlinePropertyRow(
                label: l10n.dateBackPositionLabel,
                control: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.textScalerOf(context).scale(1.0) > 1.25
                        ? double.infinity
                        : 168,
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
                                height: 36,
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
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: GlSize.action,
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
            GlGroupedCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: GlSpace.md,
                      vertical: GlSpace.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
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
                        if (date.showShootingData) ...<Widget>[
                          const SizedBox(height: GlSpace.sm),
                          GlSwitchRow(
                            label: l10n.watermarkUse35mm,
                            value: controller.currentStyle.watermark.use35mmFocal,
                            onChanged: controller.setWatermarkUse35mmFocal,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Divider(height: 1, color: p.lineSoft),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      GlSpace.md,
                      GlSpace.md,
                      GlSpace.md,
                      GlSpace.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        GlSliderRow(
                          label: l10n.dateBackScaleLabel,
                          value: date.scale,
                          min: 0.60,
                          max: 1.60,
                          divisions: 20,
                          valueLabelBuilder: (double v) =>
                              '${v.toStringAsFixed(2)}×',
                          onChanged: (double v) =>
                              controller.previewStyleTransient(
                                (StyleSettings s) =>
                                    s.watermark.dateBack.scale = v,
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
                          valueLabelBuilder: (double v) =>
                              '${v.toStringAsFixed(1)} EV',
                          onChanged: (double v) =>
                              controller.previewStyleTransient(
                                (StyleSettings s) =>
                                    s.watermark.dateBack.intensity = v,
                              ),
                          onChangeEnd: controller.setDateBackIntensity,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: GlSpace.md),
            if (context.useTouchSheet)
              GlGroupedCard(
                child: GlQuickEditRow(
                  label: l10n.dateBackCustomLabel,
                  previewText: date.customText.trim().isNotEmpty
                      ? date.customText.trim()
                      : l10n.dateBackCustomHint,
                  hasValue: date.customText.trim().isNotEmpty,
                  onTap: () => showGlQuickTextEditSheet(
                    context,
                    title: l10n.watermarkEditTitle(l10n.dateBackCustomLabel),
                    note: l10n.dateBackCustomHint,
                    fields: <GlQuickEditField>[
                      GlQuickEditField(
                        label: l10n.dateBackCustomLabel,
                        hint: l10n.dateBackCustomHint,
                        initialValue: date.customText,
                        maxLength: 40,
                        onChanged: controller.setDateBackCustomText,
                      ),
                    ],
                  ),
                ),
              )
            else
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
          GlGroupedCard(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                GlSpace.md,
                GlSpace.md,
                GlSpace.md,
                GlSpace.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  GlSliderRow(
                    label: l10n.filmEdgeFogLabel,
                    value: film.edgeFog,
                    min: 0.0,
                    max: 2.0,
                    divisions: 40,
                    valueLabelBuilder: (double v) => '${(v * 100).round()}%',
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
                    valueLabelBuilder: (double v) => '${(v * 100).round()}%',
                    onChanged: (double v) => controller.previewStyleTransient(
                      (StyleSettings s) => s.watermark.filmEdge.lightLeak = v,
                    ),
                    onChangeEnd: controller.setFilmLightLeak,
                  ),
                ],
              ),
            ),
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
          if (context.useTouchSheet)
            GlGroupedCard(
              child: GlQuickEditRow(
                label: l10n.filmCustomEdgeLabel,
                previewText: film.customEdgeText.trim().isNotEmpty
                    ? film.customEdgeText.trim()
                    : l10n.filmCustomEdgeHint,
                hasValue: film.customEdgeText.trim().isNotEmpty,
                onTap: () => showGlQuickTextEditSheet(
                  context,
                  title: l10n.watermarkEditTitle(l10n.filmCustomEdgeLabel),
                  note: l10n.filmCustomEdgeHint,
                  fields: <GlQuickEditField>[
                    GlQuickEditField(
                      label: l10n.filmCustomEdgeLabel,
                      hint: l10n.filmCustomEdgeHint,
                      initialValue: film.customEdgeText,
                      maxLength: 48,
                      onChanged: controller.setFilmCustomEdgeText,
                    ),
                  ],
                ),
              ),
            )
          else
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
