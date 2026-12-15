import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../l10n/generated/app_localizations.dart';
import 'color_picker_dialog.dart';
import 'editor_controller.dart';
import 'font_picker_field.dart';
import 'quick_text_edit_sheet.dart';

class CollageSectionContent extends StatelessWidget {
  const CollageSectionContent({
    super.key,
    required this.index,
    required this.controller,
    required this.headerController,
    required this.headerFocus,
    this.compact = false,
  });

  final int index;
  final GearLabController controller;
  final TextEditingController headerController;
  final FocusNode headerFocus;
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
        return _CollageTemplateSection(
          controller: controller,
          padding: padding,
          showHeader: !compact,
        );
      case 1:
        return _CollageLayoutSection(
          controller: controller,
          padding: padding,
          showHeader: !compact,
        );
      default:
        return _CollageStyleSection(
          controller: controller,
          headerController: headerController,
          headerFocus: headerFocus,
          padding: padding,
          showHeader: !compact,
        );
    }
  }
}

class _CollageTemplateSection extends StatelessWidget {
  const _CollageTemplateSection({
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
    final CollageSettings col = controller.currentStyle.collage;
    final List<CollageTemplate> multiTemplates = CollageTemplate.values
        .where((CollageTemplate tpl) => !tpl.isSlice)
        .toList(growable: false);
    final List<CollageTemplate> sliceTemplates = CollageTemplate.values
        .where((CollageTemplate tpl) => tpl.isSlice)
        .toList(growable: false);

    Widget buildGrid(List<CollageTemplate> templates) {
      return LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          const int cols = 3;
          final double cellW =
              (constraints.maxWidth - GlSpace.sm * (cols - 1)) / cols;
          final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
          final double cellH =
              (cellW / 1.02) + (textScale > 1.0 ? (textScale - 1.0) * 20.0 : 0);
          return Wrap(
            spacing: GlSpace.sm,
            runSpacing: GlSpace.sm,
            children: templates.map((CollageTemplate tpl) {
              final bool selected = col.template == tpl;
              return SizedBox(
                width: cellW > 0 ? cellW : null,
                height: cellH > 0 ? cellH : null,
                child: _TemplateCard(
                  template: tpl,
                  label: _templateLabel(l10n, tpl),
                  selected: selected,
                  onTap: () => controller.setCollageTemplate(tpl),
                ),
              );
            }).toList(growable: false),
          );
        },
      );
    }

    return GlSection(
      title: l10n.collageSectionTemplate,
      padding: padding,
      showHeader: showHeader,
      showTopBorder: false,
      trailing: Text(
        col.template.isSlice
            ? l10n.collageSliceBadge(col.template.sliceCount)
            : l10n.collageSelectedCount(controller.collagePhotos.length),
        style: GlType.caption.copyWith(
          color: p.ink3,
          fontFeatures: const <FontFeature>[GlType.tabular],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          buildGrid(multiTemplates),
          const SizedBox(height: GlSpace.md),
          Row(
            children: <Widget>[
              Text(
                l10n.collageSectionSlice,
                style: GlType.caption.copyWith(
                  color: p.ink2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: GlSpace.sm),
              Expanded(child: Divider(height: 1, color: p.lineSoft)),
            ],
          ),
          const SizedBox(height: GlSpace.sm),
          buildGrid(sliceTemplates),
        ],
      ),
    );
  }

  static String _templateLabel(AppLocalizations l10n, CollageTemplate tpl) {
    return switch (tpl) {
      CollageTemplate.grid9 => l10n.collageTplGrid9,
      CollageTemplate.grid9Numbered => l10n.collageTplGrid9Numbered,
      CollageTemplate.grid4 => l10n.collageTplGrid4,
      CollageTemplate.grid6 => l10n.collageTplGrid6,
      CollageTemplate.triptych => l10n.collageTplTriptych,
      CollageTemplate.longVertical => l10n.collageTplLongV,
      CollageTemplate.longHorizontal => l10n.collageTplLongH,
      CollageTemplate.beforeAfterH => l10n.collageTplBeforeAfterH,
      CollageTemplate.beforeAfterV => l10n.collageTplBeforeAfterV,
      CollageTemplate.sliceGrid9 => l10n.collageTplSlice9,
      CollageTemplate.sliceStrip3 => l10n.collageTplSlice3,
      CollageTemplate.sliceGrid4 => l10n.collageTplSlice4,
    };
  }
}

class _TemplateCard extends StatefulWidget {
  const _TemplateCard({
    required this.template,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final CollageTemplate template;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_TemplateCard> createState() => _TemplateCardState();
}

class _TemplateCardState extends State<_TemplateCard> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Semantics(
      button: true,
      selected: widget.selected,
      onTap: widget.onTap,
      excludeSemantics: true,
      label: widget.label,
      child: Material(
        color: widget.selected ? p.accentSoft : p.raised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GlRadius.md),
          side: BorderSide(
            color: _focused
                ? p.focus
                : (widget.selected ? p.accent : p.line),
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
          borderRadius: BorderRadius.circular(GlRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: GlSpace.xs,
              vertical: GlSpace.sm,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                SizedBox(
                  width: 36,
                  height: 36,
                  child: CustomPaint(
                    painter: _TemplateGlyphPainter(
                      template: widget.template,
                      fg: widget.selected ? p.accent : p.ink2,
                      bg: p.surface,
                      border: widget.selected ? p.accent : p.lineStrong,
                    ),
                  ),
                ),
                const SizedBox(height: GlSpace.xs),
                Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GlType.captionSmall.copyWith(
                    color: widget.selected ? p.accentText : p.ink2,
                    fontWeight: widget.selected
                        ? FontWeight.w600
                        : FontWeight.w500,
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

class _TemplateGlyphPainter extends CustomPainter {
  const _TemplateGlyphPainter({
    required this.template,
    required this.fg,
    required this.bg,
    required this.border,
  });

  final CollageTemplate template;
  final Color fg;
  final Color bg;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect frame = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(4),
    );
    canvas.drawRRect(frame, Paint()..color = bg);
    canvas.drawRRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = border,
    );

    final Paint cellPaint = Paint()..color = fg.withValues(alpha: 0.62);
    const double pad = 4;
    const double gap = 2;
    final double w = size.width - pad * 2;
    final double h = size.height - pad * 2;

    void drawGrid(int cols, int rows, {double topOffset = 0}) {
      final double availH = h - topOffset;
      final double cw = (w - gap * (cols - 1)) / cols;
      final double ch = (availH - gap * (rows - 1)) / rows;
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                pad + c * (cw + gap),
                pad + topOffset + r * (ch + gap),
                cw,
                ch,
              ),
              const Radius.circular(1),
            ),
            cellPaint,
          );
        }
      }
    }

    void drawSlice(int cols, int rows, {double aspectH = 1.0}) {
      final double boxH = h * aspectH;
      final double top = pad + (h - boxH) * 0.5;
      final Rect area = Rect.fromLTWH(pad, top, w, boxH);
      canvas.drawRRect(
        RRect.fromRectAndRadius(area, const Radius.circular(1.5)),
        cellPaint,
      );
      final Paint cutPaint = Paint()
        ..color = bg
        ..strokeWidth = 1.25;
      for (int c = 1; c < cols; c++) {
        final double x = area.left + area.width * c / cols;
        canvas.drawLine(Offset(x, area.top), Offset(x, area.bottom), cutPaint);
      }
      for (int r = 1; r < rows; r++) {
        final double y = area.top + area.height * r / rows;
        canvas.drawLine(Offset(area.left, y), Offset(area.right, y), cutPaint);
      }
    }

    switch (template) {
      case CollageTemplate.grid9:
        drawGrid(3, 3);
      case CollageTemplate.grid9Numbered:
        canvas.drawRect(
          Rect.fromLTWH(pad, pad, w * 0.45, 2),
          cellPaint,
        );
        drawGrid(3, 3, topOffset: 4);
      case CollageTemplate.grid4:
        drawGrid(2, 2);
      case CollageTemplate.grid6:
        drawGrid(2, 3);
      case CollageTemplate.triptych:
        drawGrid(1, 3);
      case CollageTemplate.longVertical:
        drawGrid(1, 4);
      case CollageTemplate.longHorizontal:
        drawGrid(3, 1);
      case CollageTemplate.beforeAfterH:
        drawGrid(2, 1);
      case CollageTemplate.beforeAfterV:
        drawGrid(1, 2);
      case CollageTemplate.sliceGrid9:
        drawSlice(3, 3);
      case CollageTemplate.sliceStrip3:
        drawSlice(3, 1, aspectH: 0.46);
      case CollageTemplate.sliceGrid4:
        drawSlice(2, 2);
    }
  }

  @override
  bool shouldRepaint(covariant _TemplateGlyphPainter oldDelegate) =>
      oldDelegate.template != template ||
      oldDelegate.fg != fg ||
      oldDelegate.bg != bg ||
      oldDelegate.border != border;
}

class _CollageLayoutSection extends StatelessWidget {
  const _CollageLayoutSection({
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
    final CollageSettings col = controller.currentStyle.collage;
    final bool isLong = col.template.isLongStrip;
    final bool isSlice = col.template.isSlice;
    final bool supportsPan = col.template.supportsCellPan;

    final bool hasCustomLayout = controller.hasCustomCollageLayout;
    final GlDensity density = context.density;

    Widget buildInlineResetButton({
      required String label,
      required VoidCallback onPressed,
    }) => TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: GlSpace.sm,
          vertical: GlSpace.xxs,
        ),
        minimumSize: Size(0, density.touch ? density.tapTarget : GlSize.dragHandle),
        tapTargetSize: density.touch
            ? MaterialTapTargetSize.padded
            : MaterialTapTargetSize.shrinkWrap,
        visualDensity: density.touch
            ? VisualDensity.standard
            : VisualDensity.compact,
      ),
      child: Text(
        label,
        style: GlType.caption.copyWith(
          color: p.accentText,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    return GlSection(
      title: l10n.collageSectionLayout,
      padding: padding,
      showHeader: showHeader,
      trailing: hasCustomLayout
          ? buildInlineResetButton(
              label: l10n.collageResetLayout,
              onPressed: controller.resetCollageLayoutToDefaults,
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (isSlice) ...<Widget>[
            Text(
              l10n.collageSliceNote(col.template.sliceCount),
              style: GlType.caption.copyWith(color: p.ink3),
            ),
            const SizedBox(height: GlSpace.md),
          ],
          if (!isLong) ...<Widget>[
            GlField(
              label: l10n.watermarkAspect,
              trailing: !showHeader && hasCustomLayout
                  ? buildInlineResetButton(
                      label: l10n.collageResetLayout,
                      onPressed: controller.resetCollageLayoutToDefaults,
                    )
                  : null,
              child: GlChoicePillStrip(
                children: CollageAspect.values.map((CollageAspect aspect) {
                  final bool selected = col.aspect == aspect;
                  return GlChoicePill(
                    label: _aspectLabel(l10n, aspect),
                    selected: selected,
                    onTap: () => controller.setCollageAspect(aspect),
                  );
                }).toList(growable: false),
              ),
            ),
            const SizedBox(height: GlSpace.md),
          ],
          if (!isSlice) ...<Widget>[
            GlSliderRow(
              label: l10n.collageOuterPadding,
              value: col.outerPadding,
              min: 0.0,
              max: 0.14,
              divisions: 28,
              valueLabelBuilder: (double v) => '${(v * 100).round()}%',
              onChanged: (double v) => controller.previewStyleTransient(
                (StyleSettings s) => s.collage.outerPadding = v,
              ),
              onChangeEnd: controller.setCollageOuterPadding,
            ),
            const SizedBox(height: GlSpace.sm),
            GlSliderRow(
              label: l10n.collageSpacing,
              value: col.spacing,
              min: 0.0,
              max: 0.06,
              divisions: 24,
              valueLabelBuilder: (double v) => '${(v * 100).toStringAsFixed(1)}%',
              onChanged: (double v) => controller.previewStyleTransient(
                (StyleSettings s) => s.collage.spacing = v,
              ),
              onChangeEnd: controller.setCollageSpacing,
            ),
            const SizedBox(height: GlSpace.sm),
          ],
          GlSliderRow(
            label: l10n.collageCornerRadius,
            value: col.cornerRadius,
            min: 0.0,
            max: 0.08,
            divisions: 16,
            valueLabelBuilder: (double v) => '${(v * 100).round()}%',
            onChanged: (double v) => controller.previewStyleTransient(
              (StyleSettings s) => s.collage.cornerRadius = v,
            ),
            onChangeEnd: controller.setCollageCornerRadius,
          ),
          if (!showHeader && isLong && hasCustomLayout) ...<Widget>[
            const SizedBox(height: GlSpace.sm),
            Align(
              alignment: Alignment.centerRight,
              child: buildInlineResetButton(
                label: l10n.collageResetLayout,
                onPressed: controller.resetCollageLayoutToDefaults,
              ),
            ),
          ],
          if (supportsPan) ...<Widget>[
            const SizedBox(height: GlSpace.md),
            Row(
              children: <Widget>[
                Icon(Icons.open_with, size: GlIconSize.sm, color: p.ink3),
                const SizedBox(width: GlSpace.xs),
                Expanded(
                  child: Text(
                    l10n.collagePanHint,
                    style: GlType.caption.copyWith(color: p.ink3),
                  ),
                ),
                if (col.hasCustomCropAlign) ...<Widget>[
                  const SizedBox(width: GlSpace.sm),
                  buildInlineResetButton(
                    label: l10n.collageResetCrop,
                    onPressed: controller.resetCollageCropAligns,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _aspectLabel(AppLocalizations l10n, CollageAspect aspect) {
    return switch (aspect) {
      CollageAspect.auto => l10n.collageAspectAuto,
      CollageAspect.r3x4 => '3:4',
      CollageAspect.r4x5 => '4:5',
      CollageAspect.r1x1 => '1:1',
      CollageAspect.r9x16 => '9:16',
      CollageAspect.r16x9 => '16:9',
    };
  }
}

class _CollageStyleSection extends StatelessWidget {
  const _CollageStyleSection({
    required this.controller,
    required this.headerController,
    required this.headerFocus,
    required this.padding,
    required this.showHeader,
  });

  final GearLabController controller;
  final TextEditingController headerController;
  final FocusNode headerFocus;
  final EdgeInsets padding;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CollageSettings col = controller.currentStyle.collage;
    final bool isSlice = col.template.isSlice;
    final bool isBeforeAfter =
        col.template == CollageTemplate.beforeAfterH ||
        col.template == CollageTemplate.beforeAfterV;

    return GlSection(
      title: l10n.collageSectionStyle,
      padding: padding,
      showHeader: showHeader,
      trailing: GlColorHexBadge(
        color: col.bgColor,
        semanticLabel: l10n.backdropColorLabel,
        onTap: () => _pickColor(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!showHeader)
            GlField(
              label: l10n.backdropColorLabel,
              trailing: GlColorHexBadge(
                color: col.bgColor,
                semanticLabel: l10n.backdropColorLabel,
                onTap: () => _pickColor(context),
              ),
              child: GlColorSwatches(
                colors: GlBackdrops.collage,
                value: col.bgColor,
                size: 24,
                onChanged: controller.setCollageBgColor,
              ),
            )
          else
            GlColorSwatches(
              colors: GlBackdrops.collage,
              value: col.bgColor,
              size: 24,
              onChanged: controller.setCollageBgColor,
            ),
          if (!isSlice) ...<Widget>[
            const SizedBox(height: GlSpace.md),
            if (context.useTouchSheet)
              GlGroupedCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    GlQuickEditRow(
                      label: l10n.collageShowHeader,
                      previewText: col.headerTitle.trim().isNotEmpty
                          ? col.headerTitle.trim()
                          : l10n.watermarkTapToEditHint,
                      hasValue: col.headerTitle.trim().isNotEmpty,
                      enabled: col.showHeader,
                      onToggleEnabled: controller.setCollageShowHeader,
                      onTap: () => showGlQuickTextEditSheet(
                        context,
                        title: l10n.watermarkEditTitle(l10n.collageShowHeader),
                        fields: <GlQuickEditField>[
                          GlQuickEditField(
                            label: l10n.collageShowHeader,
                            hint: l10n.collageHeaderHint,
                            initialValue: col.headerTitle,
                            maxLength: 80,
                            onChanged: (String v) {
                              if (!controller.currentStyle.collage.showHeader &&
                                  v.trim().isNotEmpty) {
                                controller.setCollageShowHeader(true);
                              }
                              controller.setCollageHeaderTitle(v);
                            },
                          ),
                        ],
                      ),
                    ),
                    if (isBeforeAfter)
                      GlQuickEditRow(
                        label: l10n.collageShowBaLabels,
                        showDividerTop: true,
                        previewText:
                            '${col.beforeLabel.trim().isNotEmpty ? col.beforeLabel.trim() : l10n.collageBeforeHint} / ${col.afterLabel.trim().isNotEmpty ? col.afterLabel.trim() : l10n.collageAfterHint}',
                        hasValue:
                            col.beforeLabel.trim().isNotEmpty ||
                            col.afterLabel.trim().isNotEmpty,
                        enabled: col.showBeforeAfterLabels,
                        onToggleEnabled:
                            controller.setCollageShowBeforeAfterLabels,
                        onTap: () => showGlQuickTextEditSheet(
                          context,
                          title: l10n.watermarkEditTitle(
                            l10n.collageShowBaLabels,
                          ),
                          fields: <GlQuickEditField>[
                            GlQuickEditField(
                              label: l10n.collageBeforeHint,
                              hint: l10n.collageBeforeHint,
                              initialValue: col.beforeLabel,
                              maxLength: 24,
                              onChanged: (String v) {
                                if (!controller
                                        .currentStyle
                                        .collage
                                        .showBeforeAfterLabels &&
                                    v.trim().isNotEmpty) {
                                  controller.setCollageShowBeforeAfterLabels(
                                    true,
                                  );
                                }
                                controller.setCollageBeforeLabel(v);
                              },
                            ),
                            GlQuickEditField(
                              label: l10n.collageAfterHint,
                              hint: l10n.collageAfterHint,
                              initialValue: col.afterLabel,
                              maxLength: 24,
                              onChanged: (String v) {
                                if (!controller
                                        .currentStyle
                                        .collage
                                        .showBeforeAfterLabels &&
                                    v.trim().isNotEmpty) {
                                  controller.setCollageShowBeforeAfterLabels(
                                    true,
                                  );
                                }
                                controller.setCollageAfterLabel(v);
                              },
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: context.gl.lineSoft),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: GlSpace.md,
                        ),
                        child: GlSwitchRow(
                          label: l10n.collageShowNumbers,
                          value: col.showNumbers,
                          onChanged: controller.setCollageShowNumbers,
                        ),
                      ),
                  ],
                ),
              )
            else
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
                            label: l10n.collageShowHeader,
                            value: col.showHeader,
                            onChanged: controller.setCollageShowHeader,
                          ),
                          if (col.showHeader) ...<Widget>[
                            const SizedBox(height: GlSpace.xs),
                            GlTextField(
                              controller: headerController,
                              focusNode: headerFocus,
                              hint: l10n.collageHeaderHint,
                              semanticLabel: l10n.collageShowHeader,
                              maxLength: 80,
                              onChanged: controller.setCollageHeaderTitle,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Divider(height: 1, color: context.gl.lineSoft),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: GlSpace.md,
                        vertical: GlSpace.sm,
                      ),
                      child: isBeforeAfter
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                GlSwitchRow(
                                  label: l10n.collageShowBaLabels,
                                  value: col.showBeforeAfterLabels,
                                  onChanged:
                                      controller.setCollageShowBeforeAfterLabels,
                                ),
                                if (col.showBeforeAfterLabels) ...<Widget>[
                                  const SizedBox(height: GlSpace.xs),
                                  _BeforeAfterLabelInputs(
                                    controller: controller,
                                  ),
                                ],
                              ],
                            )
                          : GlSwitchRow(
                              label: l10n.collageShowNumbers,
                              value: col.showNumbers,
                              onChanged: controller.setCollageShowNumbers,
                            ),
                    ),
                  ],
                ),
              ),
            if (col.showHeader ||
                (!isBeforeAfter && col.showNumbers) ||
                (isBeforeAfter && col.showBeforeAfterLabels)) ...<Widget>[
              const SizedBox(height: GlSpace.md),
              Divider(height: 1, color: context.gl.lineSoft),
              const SizedBox(height: GlSpace.md),
              FontPickerField(
                controller: controller,
                selectedFont: col.font,
                selectedCustomFontFamily: col.customFontFamily,
                onSelectFont: controller.setCollageFont,
                onSelectCustomFont: controller.setCollageCustomFont,
                applyMode: ComposeMode.collage,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _pickColor(BuildContext context) async {
    final Color? picked = await GlColorPickerDialog.pick(
      context,
      initial: controller.currentStyle.collage.bgColor,
      title: AppLocalizations.of(context).backdropColorLabel,
    );
    if (picked != null) controller.setCollageBgColor(picked);
  }
}

class _BeforeAfterLabelInputs extends StatefulWidget {
  const _BeforeAfterLabelInputs({required this.controller});

  final GearLabController controller;

  @override
  State<_BeforeAfterLabelInputs> createState() =>
      _BeforeAfterLabelInputsState();
}

class _BeforeAfterLabelInputsState extends State<_BeforeAfterLabelInputs> {
  late final TextEditingController _beforeController;
  late final TextEditingController _afterController;
  final FocusNode _beforeFocus = FocusNode();
  final FocusNode _afterFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final CollageSettings col = widget.controller.currentStyle.collage;
    _beforeController = TextEditingController(text: col.beforeLabel);
    _afterController = TextEditingController(text: col.afterLabel);
  }

  @override
  void didUpdateWidget(covariant _BeforeAfterLabelInputs oldWidget) {
    super.didUpdateWidget(oldWidget);
    final CollageSettings col = widget.controller.currentStyle.collage;
    if (!_beforeFocus.hasFocus && _beforeController.text != col.beforeLabel) {
      _beforeController.text = col.beforeLabel;
    }
    if (!_afterFocus.hasFocus && _afterController.text != col.afterLabel) {
      _afterController.text = col.afterLabel;
    }
  }

  @override
  void dispose() {
    _beforeController.dispose();
    _afterController.dispose();
    _beforeFocus.dispose();
    _afterFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: GlTextField(
            controller: _beforeController,
            focusNode: _beforeFocus,
            hint: l10n.collageBeforeHint,
            semanticLabel: l10n.collageBeforeHint,
            maxLength: 24,
            onChanged: widget.controller.setCollageBeforeLabel,
          ),
        ),
        const SizedBox(width: GlSpace.sm),
        Expanded(
          child: GlTextField(
            controller: _afterController,
            focusNode: _afterFocus,
            hint: l10n.collageAfterHint,
            semanticLabel: l10n.collageAfterHint,
            maxLength: 24,
            onChanged: widget.controller.setCollageAfterLabel,
          ),
        ),
      ],
    );
  }
}
