import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../l10n/generated/app_localizations.dart';

class GlColorPickerDialog extends StatefulWidget {
  const GlColorPickerDialog({
    super.key,
    required this.initial,
    this.title,
    this.enableAlpha = false,
    this.asBottomSheet = false,
  });

  final Color initial;
  final String? title;
  final bool enableAlpha;
  final bool asBottomSheet;

  static Future<Color?> pick(
    BuildContext context, {
    required Color initial,
    String? title,
    bool enableAlpha = false,
  }) {
    if (context.useTouchSheet) {
      return showModalBottomSheet<Color>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => GlColorPickerDialog(
          initial: initial,
          title: title,
          enableAlpha: enableAlpha,
          asBottomSheet: true,
        ),
      );
    }
    return showDialog<Color>(
      context: context,
      builder: (_) => GlColorPickerDialog(
        initial: initial,
        title: title,
        enableAlpha: enableAlpha,
      ),
    );
  }

  @override
  State<GlColorPickerDialog> createState() => _GlColorPickerDialogState();
}

class _GlColorPickerDialogState extends State<GlColorPickerDialog> {
  late HSVColor _hsv;
  late double _alpha;
  late final TextEditingController _hexController;
  bool _hexInvalid = false;

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initial);
    _alpha = widget.enableAlpha ? widget.initial.a : 1.0;
    _hexController = TextEditingController(text: _hex(_color));
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  Color get _color => _hsv.withAlpha(widget.enableAlpha ? _alpha : 1.0).toColor();

  void _setColor(Color color, {bool syncHex = true}) {
    final Color normalized = widget.enableAlpha
        ? color
        : color.withValues(alpha: 1.0);
    setState(() {
      _hsv = HSVColor.fromColor(normalized);
      _alpha = widget.enableAlpha ? normalized.a : 1.0;
      _hexInvalid = false;
      if (syncHex) _hexController.text = _hex(normalized);
    });
  }

  void _setHsv(HSVColor value) {
    setState(() {
      _hsv = value;
      _hexInvalid = false;
      _hexController.text = _hex(_color);
    });
  }

  void _setAlpha(double value) {
    if (!widget.enableAlpha) return;
    setState(() {
      _alpha = value.clamp(0, 1);
      _hexInvalid = false;
      _hexController.text = _hex(_color);
    });
  }

  Color? _parseHex(String value) {
    final String raw = value.replaceAll('#', '').trim();
    if (!widget.enableAlpha && raw.length != 6) return null;
    if (widget.enableAlpha && raw.length != 6 && raw.length != 8) return null;
    if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(raw)) return null;
    final int? parsed = int.tryParse(raw, radix: 16);
    if (parsed == null) return null;
    if (!widget.enableAlpha) {
      return Color(0xFF000000 | (parsed & 0xFFFFFF));
    }
    final int argb = raw.length == 6 ? (0xFF000000 | parsed) : parsed;
    return Color(argb);
  }

  void _onHexChanged(String value) {
    final Color? parsed = _parseHex(value);
    if (parsed == null) {
      if (!_hexInvalid) setState(() => _hexInvalid = true);
      return;
    }
    _setColor(parsed, syncHex: false);
  }

  void _onHexSubmitted(String value) {
    final Color? parsed = _parseHex(value);
    if (parsed == null) {
      if (!_hexInvalid) setState(() => _hexInvalid = true);
      return;
    }
    _setColor(parsed);
    Navigator.pop(context, parsed);
  }

  Color _resolveDoneColor() => _parseHex(_hexController.text) ?? _color;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final double sliderHitHeight = touch ? 48 : 24;
    return GlDialogFrame(
      title: widget.title ?? l10n.backdropColorLabel,
      maxWidth: 392,
      asBottomSheet: widget.asBottomSheet,
      onClose: () => Navigator.pop(context),
      actions: <Widget>[
        GlButton(
          label: l10n.cancel,
          onPressed: () => Navigator.pop(context),
        ),
        GlButton(
          label: l10n.done,
          variant: GlButtonVariant.primary,
          onPressed: _hexInvalid
              ? null
              : () => Navigator.pop(context, _resolveDoneColor()),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: 152,
            child: _SaturationValueField(
              semanticLabel: l10n.colorPickerPlane,
              increaseSaturationLabel: l10n.colorSaturationIncrease,
              decreaseSaturationLabel: l10n.colorSaturationDecrease,
              hue: _hsv.hue,
              saturation: _hsv.saturation,
              value: _hsv.value,
              onChanged: (double s, double v) {
                _setHsv(
                  HSVColor.fromAHSV(1, _hsv.hue, s.clamp(0, 1), v.clamp(0, 1)),
                );
              },
            ),
          ),
          SizedBox(height: touch ? GlSpace.xs : GlSpace.sm),
          _SliderField(
            barHeight: 16,
            hitHeight: sliderHitHeight,
            value: _hsv.hue / 360.0,
            semanticLabel: l10n.colorHue,
            semanticValue: '${_hsv.hue.round()}°',
            formatValue: (double v) => '${(v * 360.0).round()}°',
            painter: _HuePainter(_hsv.hue),
            onChanged: (double value) {
              _setHsv(
                HSVColor.fromAHSV(
                  1,
                  value.clamp(0.0, 1.0) * 360.0,
                  _hsv.saturation,
                  _hsv.value,
                ),
              );
            },
          ),
          if (widget.enableAlpha)
            _SliderField(
              barHeight: 16,
              hitHeight: sliderHitHeight,
              value: _alpha,
              semanticLabel: l10n.colorOpacity,
              semanticValue: '${(_alpha * 100).round()}%',
              formatValue: (double v) => '${(v * 100).round()}%',
              painter: _AlphaPainter(_hsv.withAlpha(1).toColor(), _alpha),
              onChanged: _setAlpha,
            ),
          const SizedBox(height: GlSpace.md),
          Row(
            children: <Widget>[
              Semantics(
                button: true,
                label: l10n.colorRevertOriginal,
                onTap: () => _setColor(widget.initial),
                excludeSemantics: true,
                child: Tooltip(
                  message: l10n.colorRevertOriginal,
                  child: Container(
                    width: 52,
                    height: touch
                        ? context.density.tapTarget
                        : context.density.controlHeight,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(GlRadius.sm),
                      border: Border.all(
                        color: _hexInvalid ? p.danger : p.lineStrong,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(child: ColoredBox(color: widget.initial)),
                            Expanded(child: ColoredBox(color: _color)),
                          ],
                        ),
                        Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            mouseCursor: SystemMouseCursors.click,
                            onTap: () => _setColor(widget.initial),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: GlSpace.sm),
              Expanded(
                child: GlTextField(
                  controller: _hexController,
                  hint: widget.enableAlpha ? '#80FFFFFF' : '#FFFFFF',
                  semanticLabel: widget.title ?? l10n.backdropColorLabel,
                  maxLength: widget.enableAlpha ? 9 : 7,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
                  ],
                  textInputAction: TextInputAction.done,
                  onChanged: _onHexChanged,
                  onSubmitted: _onHexSubmitted,
                ),
              ),
            ],
          ),
          if (_hexInvalid) ...<Widget>[
            const SizedBox(height: GlSpace.xs),
            Semantics(
              liveRegion: true,
              child: Text(
                widget.enableAlpha
                    ? l10n.colorHexInvalidAlpha
                    : l10n.colorHexInvalid,
                style: GlType.caption.copyWith(color: p.danger),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _hex(Color color) {
    final int argb = color.toARGB32();
    final int alpha = (argb >> 24) & 0xFF;
    final String rgb = (argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return alpha == 0xFF
        ? '#${rgb.toUpperCase()}'
        : '#${alpha.toRadixString(16).padLeft(2, '0')}${rgb.toUpperCase()}';
  }
}

class _SaturationValueField extends StatelessWidget {
  const _SaturationValueField({
    required this.semanticLabel,
    required this.increaseSaturationLabel,
    required this.decreaseSaturationLabel,
    required this.hue,
    required this.saturation,
    required this.value,
    required this.onChanged,
  });

  final String semanticLabel;
  final String increaseSaturationLabel;
  final String decreaseSaturationLabel;
  final double hue;
  final double saturation;
  final double value;
  final void Function(double saturation, double value) onChanged;

  void _update(Offset position, Size size) {
    onChanged(
      (position.dx / size.width).clamp(0.0, 1.0),
      1 - (position.dy / size.height).clamp(0.0, 1.0),
    );
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    const double step = 0.05;
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      onChanged((saturation - step).clamp(0.0, 1.0), value);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      onChanged((saturation + step).clamp(0.0, 1.0), value);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      onChanged(saturation, (value + step).clamp(0.0, 1.0));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      onChanged(saturation, (value - step).clamp(0.0, 1.0));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final double incV = (value + 0.05).clamp(0.0, 1.0);
    final double decV = (value - 0.05).clamp(0.0, 1.0);
    final double incS = (saturation + 0.05).clamp(0.0, 1.0);
    final double decS = (saturation - 0.05).clamp(0.0, 1.0);
    return Semantics(
      slider: true,
      label: semanticLabel,
      value: '${(saturation * 100).round()}% / ${(value * 100).round()}%',
      increasedValue: '${(saturation * 100).round()}% / ${(incV * 100).round()}%',
      decreasedValue: '${(saturation * 100).round()}% / ${(decV * 100).round()}%',
      onIncrease: () => onChanged(saturation, incV),
      onDecrease: () => onChanged(saturation, decV),
      customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
        CustomSemanticsAction(label: increaseSaturationLabel): () =>
            onChanged(incS, value),
        CustomSemanticsAction(label: decreaseSaturationLabel): () =>
            onChanged(decS, value),
      },
      child: Focus(
        onKeyEvent: _handleKey,
        child: Builder(
          builder: (BuildContext focusContext) {
            final bool focused = Focus.of(focusContext).hasFocus;
            return LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final Size size = Size(
                  constraints.maxWidth,
                  constraints.maxHeight,
                );
                return MouseRegion(
                  cursor: SystemMouseCursors.precise,
                  child: GestureDetector(
                    onPanDown: (DragDownDetails details) =>
                        _update(details.localPosition, size),
                    onPanUpdate: (DragUpdateDetails details) =>
                        _update(details.localPosition, size),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(GlRadius.sm),
                      child: CustomPaint(
                        painter: _SaturationValuePainter(
                          hue: hue,
                          saturation: saturation,
                          value: value,
                          border: focused ? p.focus : p.line,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _SliderField extends StatelessWidget {
  const _SliderField({
    required this.barHeight,
    required this.hitHeight,
    required this.value,
    required this.semanticLabel,
    required this.semanticValue,
    required this.formatValue,
    required this.painter,
    required this.onChanged,
  });

  final double barHeight;
  final double hitHeight;
  final double value;
  final String semanticLabel;
  final String semanticValue;
  final String Function(double) formatValue;
  final CustomPainter painter;
  final ValueChanged<double> onChanged;

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    const double step = 0.05;
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
        event.logicalKey == LogicalKeyboardKey.arrowDown) {
      onChanged((value - step).clamp(0.0, 1.0));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight ||
        event.logicalKey == LogicalKeyboardKey.arrowUp) {
      onChanged((value + step).clamp(0.0, 1.0));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final double inc = (value + 0.05).clamp(0.0, 1.0);
    final double dec = (value - 0.05).clamp(0.0, 1.0);
    return Semantics(
      slider: true,
      label: semanticLabel,
      value: semanticValue,
      increasedValue: formatValue(inc),
      decreasedValue: formatValue(dec),
      onIncrease: () => onChanged(inc),
      onDecrease: () => onChanged(dec),
      child: Focus(
        onKeyEvent: _handleKey,
        child: Builder(
          builder: (BuildContext focusContext) {
            final bool focused = Focus.of(focusContext).hasFocus;
            return SizedBox(
              height: hitHeight,
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final double width = math.max(1.0, constraints.maxWidth);
                  return MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanDown: (DragDownDetails details) => onChanged(
                        (details.localPosition.dx / width).clamp(0.0, 1.0),
                      ),
                      onPanUpdate: (DragUpdateDetails details) => onChanged(
                        (details.localPosition.dx / width).clamp(0.0, 1.0),
                      ),
                      child: Center(
                        child: SizedBox(
                          height: barHeight,
                          width: double.infinity,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(GlRadius.pill),
                            child: CustomPaint(
                              painter: painter,
                              foregroundPainter: null,
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: focused ? p.focus : p.line,
                                    width: focused ? 1.5 : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    GlRadius.pill,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SaturationValuePainter extends CustomPainter {
  const _SaturationValuePainter({
    required this.hue,
    required this.saturation,
    required this.value,
    required this.border,
  });

  final double hue;
  final double saturation;
  final double value;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Color hueColor = HSVColor.fromAHSV(1, hue, 1, 1).toColor();
    final Paint paint = Paint()
      ..shader = LinearGradient(
        colors: <Color>[Colors.white, hueColor],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
    final Paint black = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[Colors.transparent, Colors.black],
      ).createShader(rect);
    canvas.drawRect(rect, black);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(0.5),
        const Radius.circular(GlRadius.sm),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = border,
    );
    final Offset handle = Offset(
      saturation.clamp(0, 1) * size.width,
      (1 - value.clamp(0, 1)) * size.height,
    );
    canvas.drawCircle(
      handle,
      7,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white,
    );
    canvas.drawCircle(
      handle,
      8.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.black54,
    );
  }

  @override
  bool shouldRepaint(covariant _SaturationValuePainter oldDelegate) =>
      oldDelegate.hue != hue ||
      oldDelegate.saturation != saturation ||
      oldDelegate.value != value ||
      oldDelegate.border != border;
}

class _HuePainter extends CustomPainter {
  const _HuePainter(this.hue);

  final double hue;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Paint paint = Paint()
      ..shader = LinearGradient(
        colors: <Color>[
          for (int i = 0; i <= 6; i++)
            HSVColor.fromAHSV(1, i * 60.0, 1, 1).toColor(),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
    _drawHandle(canvas, size, hue / 360.0);
  }

  @override
  bool shouldRepaint(covariant _HuePainter oldDelegate) => oldDelegate.hue != hue;
}

class _AlphaPainter extends CustomPainter {
  const _AlphaPainter(this.color, this.alpha);

  final Color color;
  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    const double cell = 7;
    final Paint check = Paint()..color = Colors.white;
    canvas.drawRect(rect, check);
    check.color = GlPalette.light.line;
    for (double y = 0; y < size.height; y += cell) {
      for (double x = 0; x < size.width; x += cell) {
        final int ix = (x / cell).floor();
        final int iy = (y / cell).floor();
        if ((ix + iy).isEven) {
          canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), check);
        }
      }
    }
    final Paint alphaPaint = Paint()
      ..shader = LinearGradient(
        colors: <Color>[color.withValues(alpha: 0), color],
      ).createShader(rect);
    canvas.drawRect(rect, alphaPaint);
    _drawHandle(canvas, size, alpha);
  }

  @override
  bool shouldRepaint(covariant _AlphaPainter oldDelegate) =>
      oldDelegate.alpha != alpha || oldDelegate.color != color;
}

void _drawHandle(Canvas canvas, Size size, double fraction) {
  final double x = fraction.clamp(0, 1) * size.width;
  final double y = size.height / 2;
  final Paint white = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = Colors.white;
  final Paint black = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..color = Colors.black54;
  final double radius = math.max(5, size.height / 2 - 2);
  canvas.drawCircle(Offset(x, y), radius, white);
  canvas.drawCircle(Offset(x, y), radius + 1, black);
}
