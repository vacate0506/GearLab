import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// Button variants used by the application. Primary is the only accent-filled
/// control on a screen; everything else is a hairline or text action.
enum GlButtonVariant { primary, secondary, ghost, danger }

class GlButton extends StatelessWidget {
  const GlButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = GlButtonVariant.secondary,
    this.expand = false,
    this.tooltip,
    this.busy = false,
    this.autofocus = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GlButtonVariant variant;
  final bool expand;
  final String? tooltip;
  final bool busy;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final Widget iconWidget = busy
        ? SizedBox.square(
            dimension: GlIconSize.sm,
            child: CircularProgressIndicator(
              strokeWidth: 1.8,
              color: p.ink3,
            ),
          )
        : Icon(icon, size: GlIconSize.md);
    final Widget child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (icon != null || busy) ...<Widget>[
          iconWidget,
          const SizedBox(width: GlSpace.sm),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GlType.button,
          ),
        ),
      ],
    );

    final Widget button;
    switch (variant) {
      case GlButtonVariant.primary:
        button = FilledButton(
          autofocus: autofocus,
          onPressed: busy ? null : onPressed,
          child: child,
        );
      case GlButtonVariant.secondary:
        button = OutlinedButton(
          autofocus: autofocus,
          onPressed: busy ? null : onPressed,
          child: child,
        );
      case GlButtonVariant.ghost:
        button = TextButton(
          autofocus: autofocus,
          onPressed: busy ? null : onPressed,
          child: child,
        );
      case GlButtonVariant.danger:
        button = FilledButton(
          autofocus: autofocus,
          style: FilledButton.styleFrom(
            backgroundColor: p.danger,
            foregroundColor: p.dangerInk,
            disabledBackgroundColor: p.sunken,
            disabledForegroundColor: p.ink3,
          ),
          onPressed: busy ? null : onPressed,
          child: child,
        );
    }

    final Widget sized = expand
        ? SizedBox(width: double.infinity, child: button)
        : button;
    return tooltip == null ? sized : Tooltip(message: tooltip!, child: sized);
  }
}

class GlIconButton extends StatelessWidget {
  const GlIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size = GlIconSize.lg,
    this.selected = false,
    this.badge,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  final bool selected;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final Color resolvedColor = onPressed == null
        ? p.ink3.withValues(alpha: 0.45)
        : (selected ? p.accent : p.ink2);
    final Widget button = IconButton(
      onPressed: onPressed,
      iconSize: size,
      tooltip: badge == null ? tooltip : '$tooltip ($badge)',
      icon: Icon(icon, color: resolvedColor),
    );
    if (badge == null) return button;
    return Badge(
      label: ExcludeSemantics(
        child: Text(
          badge!,
          style: GlType.micro.copyWith(
            color: p.onAccent,
            fontFeatures: const <FontFeature>[GlType.tabular],
          ),
        ),
      ),
      backgroundColor: p.accent,
      child: button,
    );
  }
}

/// A flat pane separated by a hairline instead of a rounded card.
class GlPane extends StatelessWidget {
  const GlPane({super.key, required this.child, this.header, this.width});

  final Widget child;
  final Widget? header;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return SizedBox(
      width: width,
      child: Material(
        color: p.surface,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: p.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ?header,
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class GlPaneHeader extends StatelessWidget {
  const GlPaneHeader({
    super.key,
    required this.title,
    this.meta,
    this.actions = const <Widget>[],
    this.subtitle,
  });

  final String title;
  final String? meta;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final GlDensity d = context.density;
    return Container(
      constraints: BoxConstraints(
        minHeight: d.touch ? d.tapTarget : GlSize.paneHeader,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: d.panePadding,
        vertical: GlSpace.xs,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.lineSoft)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Row(
              children: <Widget>[
                Flexible(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.paneTitle.copyWith(color: p.ink),
                    ),
                  ),
                ),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(width: GlSpace.sm),
                  Flexible(
                    child: Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.caption.copyWith(color: p.ink3),
                    ),
                  ),
                ],
                if (meta != null) ...<Widget>[
                  const SizedBox(width: GlSpace.sm),
                  Flexible(
                    child: Text(
                      meta!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.numeric.copyWith(color: p.ink3),
                    ),
                  ),
                ],
              ],
            ),
          ),
          ...actions.map(
            (Widget action) => Padding(
              padding: const EdgeInsets.only(left: GlSpace.xs),
              child: action,
            ),
          ),
        ],
      ),
    );
  }
}

class GlSection extends StatelessWidget {
  const GlSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.subtitle,
    this.padding,
    this.showHeader = true,
    this.showTopBorder = true,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool showHeader;
  final bool showTopBorder;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final GlDensity d = context.density;
    return Container(
      padding:
          padding ??
          EdgeInsets.fromLTRB(d.panePadding, GlSpace.lg, d.panePadding, GlSpace.lg),
      decoration: showHeader && showTopBorder
          ? BoxDecoration(
              border: Border(top: BorderSide(color: p.line)),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (showHeader) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Row(
                    children: <Widget>[
                      Flexible(
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GlType.section.copyWith(color: p.ink),
                          ),
                        ),
                      ),
                      if (subtitle != null) ...<Widget>[
                        const SizedBox(width: GlSpace.sm),
                        Flexible(
                          child: Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GlType.caption.copyWith(color: p.ink3),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: GlSpace.sm),
                  trailing!,
                ],
              ],
            ),
            const SizedBox(height: GlSpace.md),
          ],
          child,
        ],
      ),
    );
  }
}

class GlField extends StatelessWidget {
  const GlField({
    super.key,
    this.label,
    required this.child,
    this.trailing,
    this.supporting,
  });

  final String? label;
  final Widget child;
  final Widget? trailing;
  final String? supporting;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (label != null) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GlType.label.copyWith(color: p.ink2),
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: GlSpace.sm),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: GlSpace.xs),
        ],
        child,
        if (supporting != null) ...<Widget>[
          const SizedBox(height: GlSpace.xs),
          Text(supporting!, style: GlType.caption.copyWith(color: p.ink3)),
        ],
      ],
    );
  }
}

class GlTextField extends StatelessWidget {
  const GlTextField({
    super.key,
    required this.controller,
    this.hint,
    this.semanticLabel,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.maxLength,
    this.inputFormatters,
    this.textInputAction,
    this.focusNode,
    this.clearable = false,
    this.clearTooltip,
  });

  final TextEditingController controller;
  final String? hint;
  final String? semanticLabel;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;
  final bool clearable;
  final String? clearTooltip;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final bool lockCompactDesktop = !touch && textScale <= 1.05;
    final TextStyle textStyle = GlType.body.copyWith(color: p.ink);
    final StrutStyle lockedStrut = StrutStyle.fromTextStyle(
      textStyle,
      forceStrutHeight: true,
    );
    final double clearHit = touch ? context.density.tapTarget : GlSize.action;
    final Widget? suffix = clearable
        ? ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (BuildContext context, TextEditingValue value, _) {
              if (!enabled || value.text.isEmpty) {
                return const SizedBox.shrink();
              }
              return Semantics(
                button: true,
                label: clearTooltip ?? '',
                onTap: () {
                  controller.clear();
                  onChanged?.call('');
                },
                excludeSemantics: true,
                child: Tooltip(
                  message: clearTooltip ?? '',
                  child: Material(
                    type: MaterialType.transparency,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      mouseCursor: SystemMouseCursors.click,
                      customBorder: const CircleBorder(),
                      onTap: () {
                        controller.clear();
                        onChanged?.call('');
                      },
                      child: SizedBox(
                        width: clearHit,
                        height: clearHit,
                        child: Icon(
                          Icons.close,
                          size: touch ? GlIconSize.lg : GlIconSize.sm,
                          color: p.ink3,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          )
        : null;
    final Widget field = TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      maxLength: maxLength,
      inputFormatters: inputFormatters,
      maxLines: 1,
      textAlignVertical: TextAlignVertical.center,
      textInputAction: textInputAction,
      style: textStyle,
      strutStyle: lockCompactDesktop ? lockedStrut : null,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: textStyle.copyWith(color: p.ink3),
        counterText: '',
        isDense: true,
        suffixIcon: suffix,
        suffixIconConstraints: clearable
            ? BoxConstraints(maxHeight: clearHit, maxWidth: clearHit)
            : null,
        constraints: lockCompactDesktop
            ? const BoxConstraints.tightFor(height: 32)
            : BoxConstraints(minHeight: touch ? 48 : 32),
        contentPadding: EdgeInsets.symmetric(
          horizontal: GlSpace.md,
          vertical: lockCompactDesktop ? 0 : (touch ? GlSpace.md : GlSpace.sm),
        ),
      ),
    );
    final Widget sized = lockCompactDesktop
        ? SizedBox(height: 32, child: field)
        : field;
    if (semanticLabel == null || semanticLabel!.isEmpty) return sized;
    return Semantics(label: semanticLabel, textField: true, child: sized);
  }
}

/// Shared semantic + Material + InkWell + minSize + padding interactive shell
/// backing `GlSegmentedControl`, `GlChoiceTile`, `GlChoicePill`, and
/// `GlColorHexBadge` without duplicating ripple/focus/accessibility boilerplate.
class _GlTapSurface extends StatefulWidget {
  const _GlTapSurface({
    required this.label,
    required this.onTap,
    required this.color,
    required this.borderColor,
    required this.padding,
    required this.child,
    this.borderWidth = 1.0,
    this.minWidth = 0,
    this.minHeight = 0,
    this.selected,
    this.toggled,
    this.shadow,
  });

  final String label;
  final VoidCallback? onTap;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final double minWidth;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  final bool? selected;
  final bool? toggled;
  final List<BoxShadow>? shadow;
  final Widget child;

  @override
  State<_GlTapSurface> createState() => _GlTapSurfaceState();
}

class _GlTapSurfaceState extends State<_GlTapSurface> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final BorderRadius radius = BorderRadius.circular(GlRadius.sm);
    final bool enabled = widget.onTap != null;
    final bool showFocus = enabled && _focused;
    Widget surface = Material(
      color: widget.color,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: showFocus ? p.focus : widget.borderColor,
          width: showFocus ? 1.5 : widget.borderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onTap: widget.onTap,
        onFocusChange: (bool value) {
          if (_focused != value) setState(() => _focused = value);
        },
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: widget.minWidth,
            minHeight: widget.minHeight,
          ),
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      ),
    );
    if (!enabled) {
      surface = Opacity(opacity: 0.45, child: surface);
    }
    if (widget.shadow != null) {
      surface = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: widget.shadow,
        ),
        child: surface,
      );
    }
    return Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected,
      toggled: widget.toggled,
      onTap: widget.onTap,
      excludeSemantics: true,
      label: widget.label,
      child: surface,
    );
  }
}

class GlSegmentedOption<T> {
  const GlSegmentedOption({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

class GlSegmentedControl<T> extends StatelessWidget {
  const GlSegmentedControl({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.expand = true,
  });

  final List<GlSegmentedOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final double minInnerHeight = touch ? context.density.tapTarget : 28;
    final double minOuterHeight = touch
        ? context.density.tapTarget + GlSpace.xs
        : GlSize.action;
    final List<BoxShadow>? activeShadow = p.isLight
        ? <BoxShadow>[
            BoxShadow(
              color: p.shadow,
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ]
        : null;
    final Widget row = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < options.length; i++) ...<Widget>[
          if (!expand && i > 0) const SizedBox(width: GlSpace.xxs),
          () {
            final GlSegmentedOption<T> option = options[i];
            final bool selected = option.value == value;
            final Widget child = _GlTapSurface(
              label: option.label,
              selected: selected,
              onTap: () => onChanged(option.value),
              color: selected ? p.raised : Colors.transparent,
              borderColor: selected ? p.line : Colors.transparent,
              shadow: selected ? activeShadow : null,
              minWidth: expand ? double.infinity : 0,
              minHeight: minInnerHeight,
              padding: EdgeInsets.symmetric(
                horizontal: options.length >= 4
                    ? GlSpace.xxs
                    : (options.length >= 3 ? GlSpace.xs : GlSpace.sm),
                vertical: GlSpace.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (option.icon != null) ...<Widget>[
                    Icon(
                      option.icon,
                      size: GlIconSize.sm,
                      color: selected ? p.ink : p.ink3,
                    ),
                    const SizedBox(width: GlSpace.xs),
                  ],
                  Flexible(
                    child: Text(
                      option.label,
                      maxLines: textScale > 1.2 ? 2 : 1,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.label.copyWith(
                        color: selected ? p.ink : p.ink3,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            );
            return expand ? Expanded(child: child) : child;
          }(),
        ],
      ],
    );
    return Container(
      constraints: BoxConstraints(minHeight: minOuterHeight),
      padding: const EdgeInsets.all(GlSpace.xxs),
      decoration: BoxDecoration(
        color: p.sunken,
        borderRadius: BorderRadius.circular(GlRadius.md),
        border: Border.all(color: p.lineSoft),
      ),
      child: row,
    );
  }
}

class GlSwitchRow extends StatelessWidget {
  const GlSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.supporting,
    this.enabled = true,
  });

  final String label;
  final String? supporting;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final bool interactive = enabled && onChanged != null;
    final Widget switchControl = ExcludeSemantics(
      child: Switch(
        value: value,
        onChanged: interactive ? onChanged : null,
        materialTapTargetSize: touch
            ? MaterialTapTargetSize.padded
            : MaterialTapTargetSize.shrinkWrap,
      ),
    );
    return Semantics(
      toggled: value,
      enabled: interactive,
      onTap: interactive ? () => onChanged!(!value) : null,
      excludeSemantics: true,
      label: supporting != null ? '$label, $supporting' : label,
      child: InkWell(
        mouseCursor: interactive
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onTap: interactive ? () => onChanged!(!value) : null,
        borderRadius: BorderRadius.circular(GlRadius.sm),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: touch ? 48 : GlSize.action),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      label,
                      style: GlType.label.copyWith(
                        color: enabled ? p.ink2 : p.ink3,
                      ),
                    ),
                    if (supporting != null)
                      Text(
                        supporting!,
                        style: GlType.caption.copyWith(color: p.ink3),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: GlSpace.sm),
              if (touch)
                switchControl
              else
                SizedBox(
                  height: 28,
                  child: FittedBox(fit: BoxFit.contain, child: switchControl),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class GlSliderRow extends StatefulWidget {
  const GlSliderRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.valueLabel,
    this.valueLabelBuilder,
    this.supporting,
    this.semanticLabel,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;
  final double min;
  final double max;
  final int? divisions;
  final String? valueLabel;
  final String Function(double value)? valueLabelBuilder;
  final String? supporting;
  final String? semanticLabel;

  @override
  State<GlSliderRow> createState() => _GlSliderRowState();
}

class _GlSliderRowState extends State<GlSliderRow> {
  double? _dragValue;
  bool _dragging = false;

  @override
  void didUpdateWidget(covariant GlSliderRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.onChangeEnd == null) {
      _dragValue = null;
    } else if (_dragValue != null &&
        (widget.value - oldWidget.value).abs() > 1e-6 &&
        (widget.value - _dragValue!).abs() > 1e-6) {
      // External reset (e.g., Reset Defaults or photo switch) overrides local drag state.
      _dragValue = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final String effectiveLabel = widget.semanticLabel ?? widget.label;
    final double displayValue = (_dragValue ?? widget.value).clamp(
      widget.min,
      widget.max,
    );
    final String resolvedLabel =
        widget.valueLabelBuilder?.call(displayValue) ??
        (_dragValue == null ? widget.valueLabel : null) ??
        displayValue.toStringAsFixed(2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (widget.label.isNotEmpty)
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GlType.label.copyWith(color: p.ink2),
                ),
              ),
              const SizedBox(width: GlSpace.sm),
              Text(
                resolvedLabel,
                style: GlType.numeric.copyWith(color: p.ink),
              ),
            ],
          ),
        Row(
          children: <Widget>[
            Expanded(
              child: SizedBox(
                height: context.density.touch ? 48 : 28,
                child: Semantics(
                  label: effectiveLabel.isNotEmpty ? effectiveLabel : null,
                  child: Slider(
                    mouseCursor: SystemMouseCursors.click,
                    value: displayValue,
                    min: widget.min,
                    max: widget.max,
                    divisions: widget.divisions,
                    onChangeStart: widget.onChangeEnd == null
                        ? null
                        : (double v) {
                            _dragging = true;
                            setState(() => _dragValue = v);
                          },
                    onChanged: (double v) {
                      if (widget.onChangeEnd != null) {
                        if (_dragging) {
                          setState(() => _dragValue = v);
                          widget.onChanged(v);
                        } else {
                          // Keyboard arrow keys and TalkBack SemanticsAction
                          // invoke onChanged without onChangeStart/onChangeEnd;
                          // commit immediately so edits are never silently lost.
                          if (_dragValue != null) {
                            setState(() => _dragValue = null);
                          }
                          widget.onChanged(v);
                          widget.onChangeEnd!(v);
                        }
                      } else {
                        widget.onChanged(v);
                      }
                    },
                    onChangeEnd: widget.onChangeEnd == null
                        ? null
                        : (double v) {
                            _dragging = false;
                            setState(() => _dragValue = null);
                            widget.onChangeEnd!(v);
                          },
                  ),
                ),
              ),
            ),
            if (widget.label.isEmpty) ...<Widget>[
              const SizedBox(width: GlSpace.sm),
              Text(
                resolvedLabel,
                style: GlType.numeric.copyWith(color: p.ink2),
              ),
            ],
          ],
        ),
        if (widget.supporting != null)
          Text(
            widget.supporting!,
            style: GlType.caption.copyWith(color: p.ink3),
          ),
      ],
    );
  }
}

class GlColorSwatches extends StatelessWidget {
  const GlColorSwatches({
    super.key,
    required this.colors,
    required this.value,
    required this.onChanged,
    this.size = 24,
    this.autoSelected = false,
    this.autoTooltip,
    this.onAutoSelected,
  });

  final List<Color> colors;
  final Color? value;
  final ValueChanged<Color> onChanged;
  final double size;
  final bool autoSelected;
  final String? autoTooltip;
  final VoidCallback? onAutoSelected;

  @override
  Widget build(BuildContext context) {
    final bool touch = context.density.touch;
    final double outerSize = size + GlSpace.sm;
    final double hitSize = touch
        ? math.max(outerSize, context.density.tapTarget)
        : outerSize;

    final List<Widget> children = <Widget>[
      if (onAutoSelected != null && autoTooltip != null)
        _ColorSwatchDot(
          tooltip: autoTooltip!,
          selected: autoSelected,
          onTap: onAutoSelected!,
          size: size,
          outerSize: outerSize,
          hitSize: hitSize,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const <double>[0.5, 0.5],
            colors: <Color>[GlPalette.light.onAccent, GlPalette.light.ink],
          ),
        ),
      ...colors.map((Color color) {
        final bool selected =
            !autoSelected &&
            value != null &&
            color.toARGB32() == value!.toARGB32();
        return _ColorSwatchDot(
          tooltip: GlColorFormat.hex(color),
          selected: selected,
          onTap: () => onChanged(color),
          size: size,
          outerSize: outerSize,
          hitSize: hitSize,
          color: color,
        );
      }),
    ];
    final GlPalette p = context.gl;
    final Color? matColor = Material.maybeOf(context)?.color;
    final Color fade = (matColor != null && matColor.a >= 0.99)
        ? matColor
        : p.surface;
    return Stack(
      children: <Widget>[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(
            GlSpace.xxs,
            GlSpace.xxs,
            GlSpace.lg,
            GlSpace.xxs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int i = 0; i < children.length; i++) ...<Widget>[
                if (i > 0) SizedBox(width: touch ? GlSpace.xxs : GlSpace.xs),
                children[i],
              ],
            ],
          ),
        ),
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: GlSpace.lg,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: <Color>[
                    fade.withValues(alpha: 0),
                    fade.withValues(alpha: 0.92),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ColorSwatchDot extends StatefulWidget {
  const _ColorSwatchDot({
    required this.tooltip,
    required this.selected,
    required this.onTap,
    required this.size,
    required this.outerSize,
    required this.hitSize,
    this.color,
    this.gradient,
  });

  final String tooltip;
  final bool selected;
  final VoidCallback onTap;
  final double size;
  final double outerSize;
  final double hitSize;
  final Color? color;
  final Gradient? gradient;

  @override
  State<_ColorSwatchDot> createState() => _ColorSwatchDotState();
}

class _ColorSwatchDotState extends State<_ColorSwatchDot> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool ringed = widget.selected || _focused;
    final Color ringColor = _focused ? p.focus : p.accent;
    return Semantics(
      button: true,
      selected: widget.selected,
      onTap: widget.onTap,
      excludeSemantics: true,
      label: widget.tooltip,
      child: Tooltip(
        message: widget.tooltip,
        child: InkResponse(
          mouseCursor: SystemMouseCursors.click,
          onTap: widget.onTap,
          onFocusChange: (bool value) {
            if (_focused != value) setState(() => _focused = value);
          },
          radius: math.max(widget.size, widget.hitSize * 0.52),
          child: SizedBox(
            width: widget.hitSize,
            height: widget.hitSize,
            child: Center(
              child: Container(
                width: widget.outerSize,
                height: widget.outerSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ringed ? ringColor : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: SizedBox.square(
                    dimension: widget.size,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: widget.color,
                        gradient: widget.gradient,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.lineStrong, width: 1),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlCameraFinishBadge extends StatelessWidget {
  const GlCameraFinishBadge({
    super.key,
    required this.label,
    required this.silver,
    this.swatchColor,
    this.compact = false,
  });

  final String label;
  final bool silver;
  final Color? swatchColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final BoxDecoration dotDecoration = BoxDecoration(
      shape: BoxShape.circle,
      gradient: silver && swatchColor == null
          ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                GlBackdrops.finishSilverLight,
                GlBackdrops.finishSilverDark,
              ],
            )
          : null,
      color: swatchColor ?? (silver ? null : GlBackdrops.finishBlack),
      border: Border.all(
        color: p.lineStrong,
        width: 0.8,
      ),
    );
    if (compact) {
      return Tooltip(
        message: label,
        child: Container(
          width: GlSpace.sm,
          height: GlSpace.sm,
          decoration: dotDecoration,
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: GlSpace.xs,
        vertical: GlSpace.xxs,
      ),
      decoration: BoxDecoration(
        color: p.raised.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(GlRadius.xs),
        border: Border.all(color: p.line, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: GlSpace.sm,
            height: GlSpace.sm,
            decoration: dotDecoration,
          ),
          const SizedBox(width: GlSpace.xs),
          Text(
            label,
            style: GlType.micro.copyWith(height: 1.0, color: p.ink3),
          ),
        ],
      ),
    );
  }
}

class GlCameraCard extends StatefulWidget {
  const GlCameraCard({
    super.key,
    this.image,
    this.loading = false,
    required this.brand,
    required this.model,
    required this.selected,
    required this.onTap,
    this.onLongPress,
    this.width = GlSize.cameraCard,
    this.stageHeight = 52,
    this.showBrand = true,
    this.finishBadge,
    this.leadingOverlay,
    this.trailingOverlay,
  });

  final ui.Image? image;
  final bool loading;
  final String brand;
  final String model;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final double? width;
  final double stageHeight;
  final bool showBrand;
  final Widget? finishBadge;
  final Widget? leadingOverlay;
  final Widget? trailingOverlay;

  @override
  State<GlCameraCard> createState() => _GlCameraCardState();
}

class _GlCameraCardState extends State<GlCameraCard> {
  bool _hover = false;
  bool _focused = false;
  bool _fadeInImage = false;

  @override
  void didUpdateWidget(covariant GlCameraCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image == null && widget.image != null) {
      _fadeInImage = true;
    } else if (widget.image == null) {
      _fadeInImage = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool active = widget.selected || _hover || _focused;
    final Color stageColor = widget.selected
        ? Colors.transparent
        : p.cameraStage;
    final Color dividerColor = widget.selected
        ? p.accent.withValues(alpha: 0.22)
        : p.lineSoft;

    final Widget nameplate = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: GlSpace.sm,
        vertical: GlSpace.xs,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          if (widget.showBrand) ...<Widget>[
            Text(
              widget.brand,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GlType.micro.copyWith(
                color: widget.selected ? p.accentText : p.ink3,
                height: 1.2,
              ),
            ),
            const SizedBox(height: GlSpace.xxs),
          ],
          Text(
            widget.model,
            maxLines: 2,
            softWrap: true,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GlType.caption.copyWith(
              color: active ? p.ink : p.ink2,
              fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w500,
              height: 1.18,
            ),
          ),
        ],
      ),
    );

    return Semantics(
      selected: widget.selected,
      child: Tooltip(
        message: '${widget.brand} ${widget.model}',
        excludeFromSemantics: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: Material(
            color: widget.selected ? p.accentSoft : p.raised,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(GlRadius.md),
              side: BorderSide(
                color: _focused
                    ? p.focus
                    : (widget.selected
                          ? p.accent
                          : (_hover ? p.lineStrong : p.line)),
                width: (widget.selected || _focused) ? 1.5 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              mouseCursor: SystemMouseCursors.click,
              onTap: widget.onTap,
              onLongPress: widget.onLongPress,
              onFocusChange: (bool value) {
                if (_focused != value) setState(() => _focused = value);
              },
              borderRadius: BorderRadius.circular(GlRadius.md),
              child: SizedBox(
                width: widget.width,
                child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  return Column(
                    mainAxisSize: constraints.hasBoundedHeight
                        ? MainAxisSize.max
                        : MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Ink(
                        height: widget.stageHeight,
                        color: stageColor,
                        child: Stack(
                          fit: StackFit.expand,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: GlSpace.sm,
                                vertical: GlSpace.sm,
                              ),
                              child: Center(
                                child: widget.image != null
                                    ? (_fadeInImage
                                          ? TweenAnimationBuilder<double>(
                                              key: ValueKey<ui.Image>(
                                                widget.image!,
                                              ),
                                              tween: Tween<double>(
                                                begin: 0,
                                                end: 1,
                                              ),
                                              duration: context.glDuration(
                                                GlDuration.fast,
                                              ),
                                              curve: GlCurve.standard,
                                              builder: (
                                                BuildContext context,
                                                double opacity,
                                                _,
                                              ) => RawImage(
                                                image: widget.image,
                                                opacity:
                                                    AlwaysStoppedAnimation<
                                                      double
                                                    >(opacity),
                                                fit: BoxFit.contain,
                                                filterQuality:
                                                    FilterQuality.medium,
                                              ),
                                            )
                                          : RawImage(
                                              image: widget.image,
                                              fit: BoxFit.contain,
                                              filterQuality:
                                                  FilterQuality.medium,
                                            ))
                                    : (widget.loading
                                          ? FractionallySizedBox(
                                              widthFactor: 0.56,
                                              heightFactor: 0.58,
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  color: p.lineSoft.withValues(
                                                    alpha: p.isLight
                                                        ? 0.7
                                                        : 0.45,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        GlRadius.xs,
                                                      ),
                                                ),
                                              ),
                                            )
                                          : Icon(
                                              Icons.photo_camera_outlined,
                                              size: GlIconSize.touch,
                                              color: p.ink3,
                                            )),
                              ),
                            ),
                            if (widget.finishBadge != null)
                              Positioned(
                                left: GlSpace.xs,
                                bottom: GlSpace.xs,
                                child: widget.finishBadge!,
                              ),
                            if (widget.leadingOverlay != null)
                              Positioned(
                                top: 0,
                                left: 0,
                                child: widget.leadingOverlay!,
                              ),
                            if (widget.trailingOverlay != null)
                              Positioned(
                                top: 0,
                                right: 0,
                                child: widget.trailingOverlay!,
                              ),
                          ],
                        ),
                      ),
                      Container(height: 1, color: dividerColor),
                      if (constraints.hasBoundedHeight)
                        Expanded(child: Center(child: nameplate))
                      else
                        nameplate,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
  }
}

class GlCardOverlayButton extends StatefulWidget {
  const GlCardOverlayButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.alignment = Alignment.topRight,
    this.selected = false,
    this.active = false,
    this.opacity = 1.0,
    this.onFocusChange,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Alignment alignment;
  final bool selected;
  final bool active;
  final double opacity;
  final ValueChanged<bool>? onFocusChange;

  @override
  State<GlCardOverlayButton> createState() => _GlCardOverlayButtonState();
}

class _GlCardOverlayButtonState extends State<GlCardOverlayButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final double hitSize = touch ? context.density.tapTarget : GlSize.dragHandle;
    final double badgeSize = touch ? 24 : 20;
    final double alpha = _focused ? 1.0 : widget.opacity.clamp(0.0, 1.0);
    final Color bg = p.raised.withValues(alpha: 0.94 * alpha);
    final Color border = _focused
        ? p.focus
        : (widget.active ? p.accent : p.lineStrong).withValues(alpha: alpha);
    final Color iconColor = (widget.active ? p.accent : p.ink2).withValues(
      alpha: alpha,
    );

    return Semantics(
      button: true,
      selected: widget.selected,
      excludeSemantics: true,
      onTap: widget.onTap,
      label: widget.tooltip,
      child: Tooltip(
        message: widget.tooltip,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onFocusChange: (bool value) {
              if (_focused != value) setState(() => _focused = value);
              widget.onFocusChange?.call(value);
            },
            onTap: widget.onTap,
            child: SizedBox(
              width: hitSize,
              height: hitSize,
              child: Align(
                alignment: widget.alignment,
                child: Padding(
                  padding: const EdgeInsets.all(GlSpace.xs),
                  child: Ink(
                    width: badgeSize,
                    height: badgeSize,
                    decoration: BoxDecoration(
                      color: bg,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: border,
                        width: _focused ? 1.5 : 1,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        widget.icon,
                        size: GlIconSize.sm,
                        color: iconColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlPhotoRow extends StatefulWidget {
  const GlPhotoRow({
    super.key,
    required this.index,
    required this.name,
    required this.meta,
    required this.thumbnail,
    required this.selected,
    required this.onTap,
    required this.onRemove,
    required this.removeTooltip,
    this.isMotionPhoto = false,
    this.motionBadgeLabel,
  });

  final int index;
  final String name;
  final String meta;
  final Widget thumbnail;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final String removeTooltip;
  final bool isMotionPhoto;
  final String? motionBadgeLabel;

  @override
  State<GlPhotoRow> createState() => _GlPhotoRowState();
}

class _GlPhotoRowState extends State<GlPhotoRow> {
  bool _hover = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final GlDensity d = context.density;
    return Semantics(
      selected: widget.selected,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Material(
          color: widget.selected
              ? p.raised
              : (_hover ? p.sunken.withValues(alpha: 0.65) : Colors.transparent),
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            onTap: widget.onTap,
            onFocusChange: (bool value) => setState(() => _focused = value),
            child: Container(
              constraints: const BoxConstraints(minHeight: GlSize.libraryRow),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: _focused
                        ? p.focus
                        : (widget.selected ? p.accent : Colors.transparent),
                    width: 2,
                  ),
                  bottom: BorderSide(color: p.lineSoft),
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                d.panePadding - 2,
                GlSpace.sm,
                GlSpace.sm,
                GlSpace.sm,
              ),
              child: Row(
                children: <Widget>[
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 20),
                    child: Padding(
                      padding: const EdgeInsets.only(right: GlSpace.xs),
                      child: Text(
                        (widget.index + 1).toString().padLeft(2, '0'),
                        style: GlType.numeric.copyWith(
                          color: widget.selected ? p.accentText : p.ink3,
                        ),
                      ),
                    ),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(GlRadius.sm),
                    child: SizedBox(
                      width: 44,
                      height: 36,
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          widget.thumbnail,
                          if (widget.isMotionPhoto)
                            Positioned(
                              right: GlSpace.xxs,
                              top: GlSpace.xxs,
                              child: GlMotionBadge(
                                semanticLabel: widget.motionBadgeLabel,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: GlSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          widget.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GlType.body.copyWith(
                            color: p.ink,
                            fontWeight: widget.selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: GlSpace.xxs),
                        Text(
                          widget.meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GlType.caption.copyWith(
                            color: p.ink3,
                            fontFeatures: const <FontFeature>[GlType.tabular],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_hover || _focused || widget.selected || d.touch)
                    GlIconButton(
                      icon: Icons.close,
                      tooltip: widget.removeTooltip,
                      size: GlIconSize.md,
                      onPressed: widget.onRemove,
                    )
                  else
                    SizedBox(width: d.iconButtonSize),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlPhotoStripCard extends StatefulWidget {
  const GlPhotoStripCard({
    super.key,
    required this.index,
    required this.thumbnail,
    required this.selected,
    required this.onTap,
    required this.label,
    this.showIndexBadge = true,
    this.isMotionPhoto = false,
    this.motionBadgeLabel,
  });

  final int index;
  final Widget thumbnail;
  final bool selected;
  final VoidCallback onTap;
  final String label;
  final bool showIndexBadge;
  final bool isMotionPhoto;
  final String? motionBadgeLabel;

  @override
  State<GlPhotoStripCard> createState() => _GlPhotoStripCardState();
}

class _GlPhotoStripCardState extends State<GlPhotoStripCard> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool ringed = widget.selected || _focused;
    return Semantics(
      button: true,
      selected: widget.selected,
      onTap: widget.onTap,
      excludeSemantics: true,
      label: widget.label,
      child: Container(
        width: 80,
        height: 56,
        decoration: BoxDecoration(
          border: Border.all(
            color: _focused
                ? p.focus
                : (widget.selected ? p.accent : p.line),
            width: ringed ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(GlRadius.sm),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(GlRadius.xs),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              widget.thumbnail,
              Positioned.fill(
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    mouseCursor: SystemMouseCursors.click,
                    onTap: widget.onTap,
                    onFocusChange: (bool value) {
                      if (_focused != value) setState(() => _focused = value);
                    },
                  ),
                ),
              ),
              IgnorePointer(
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    if (widget.showIndexBadge)
                      Positioned(
                        left: GlSpace.xs,
                        top: GlSpace.xs,
                        child: Container(
                          decoration: BoxDecoration(
                            color: GlPalette.dark.surface.withValues(
                              alpha: 0.78,
                            ),
                            borderRadius: BorderRadius.circular(GlRadius.xs),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: GlSpace.xs,
                            vertical: GlSpace.xxs,
                          ),
                          child: Text(
                            (widget.index + 1).toString().padLeft(2, '0'),
                            style: GlType.micro.copyWith(
                              color: GlPalette.dark.ink,
                              height: 1.1,
                              fontFeatures: const <FontFeature>[GlType.tabular],
                            ),
                          ),
                        ),
                      ),
                    if (widget.isMotionPhoto)
                      Positioned(
                        right: GlSpace.xs,
                        top: GlSpace.xs,
                        child: GlMotionBadge(
                          semanticLabel: widget.motionBadgeLabel,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact high-contrast Live Photo indicator icon shared across library rows,
/// mobile filmstrips, and collage reorder cards.
class GlMotionBadge extends StatelessWidget {
  const GlMotionBadge({super.key, this.size = GlIconSize.sm, this.semanticLabel});

  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.all(GlSpace.xxs),
        decoration: BoxDecoration(
          color: GlPalette.dark.surface.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(GlRadius.pill),
        ),
        child: Icon(
          Icons.motion_photos_on_outlined,
          size: size,
          color: GlPalette.dark.ink,
        ),
      ),
    );
  }
}

class GlEmptyState extends StatelessWidget {
  const GlEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(GlSpace.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (!compact) ...<Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: 0.72),
                    border: Border.all(color: p.line),
                    borderRadius: BorderRadius.circular(GlRadius.md),
                  ),
                  child: Icon(icon, size: GlIconSize.touch, color: p.ink3),
                ),
                const SizedBox(height: GlSpace.md),
              ],
              Text(
                title,
                textAlign: TextAlign.center,
                style: compact
                    ? GlType.label.copyWith(color: p.ink2)
                    : GlType.bodyStrong.copyWith(color: p.ink),
              ),
              if (message.isNotEmpty) ...<Widget>[
                const SizedBox(height: GlSpace.xs),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: GlType.caption.copyWith(
                    color: compact ? p.ink3 : p.ink2,
                  ),
                ),
              ],
              if (action != null) ...<Widget>[
                const SizedBox(height: GlSpace.md),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class GlActionBar extends StatelessWidget {
  const GlActionBar({super.key, required this.children, this.padding});

  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Container(
      padding:
          padding ??
          const EdgeInsets.symmetric(
            horizontal: GlSpace.lg,
            vertical: GlSpace.md,
          ),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: Row(children: children),
    );
  }
}

class GlDialogFrame extends StatelessWidget {
  const GlDialogFrame({
    super.key,
    required this.title,
    this.child,
    this.actions = const <Widget>[],
    this.maxWidth = 520,
    this.onClose,
    this.description,
    this.scrollable = true,
    this.asBottomSheet = false,
    this.showDragHandle = true,
  });

  final String title;
  final String? description;
  final Widget? child;
  final List<Widget> actions;
  final double maxWidth;
  final VoidCallback? onClose;
  final bool scrollable;
  final bool asBottomSheet;
  final bool showDragHandle;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    if (asBottomSheet) {
      final EdgeInsets pad = MediaQuery.paddingOf(context);
      final double viewInsetBottom = MediaQuery.viewInsetsOf(context).bottom;
      final double maxSheetH = math.max(
        220.0,
        (MediaQuery.sizeOf(context).height - viewInsetBottom) * 0.88,
      );
      return Padding(
        padding: EdgeInsets.only(bottom: viewInsetBottom),
        child: Material(
          color: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(GlRadius.xl),
            ),
            side: BorderSide(color: p.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: EdgeInsets.only(
              left: pad.left,
              right: pad.right,
              bottom: pad.bottom,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxSheetH),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (showDragHandle)
                    const GlSheetHandle(bottomMargin: 0)
                  else
                    const SizedBox(height: GlSpace.md),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      GlSpace.lg,
                      GlSpace.xs,
                      GlSpace.sm,
                      GlSpace.sm,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Semantics(
                                header: true,
                                child: Text(
                                  title,
                                  style: GlType.heading.copyWith(color: p.ink),
                                ),
                              ),
                              if (description != null) ...<Widget>[
                                const SizedBox(height: GlSpace.xxs),
                                Text(
                                  description!,
                                  style: GlType.caption.copyWith(color: p.ink3),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (onClose != null)
                          GlIconButton(
                            icon: Icons.close,
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).closeButtonLabel,
                            onPressed: onClose,
                          ),
                      ],
                    ),
                  ),
                  if (child != null) ...<Widget>[
                    Divider(height: 1, color: p.line),
                    Flexible(
                      child: scrollable
                          ? SingleChildScrollView(
                              padding: const EdgeInsets.all(GlSpace.lg),
                              child: child,
                            )
                          : Padding(
                              padding: const EdgeInsets.all(GlSpace.lg),
                              child: child,
                            ),
                    ),
                  ],
                  if (actions.isNotEmpty) ...<Widget>[
                    Divider(height: 1, color: p.line),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        GlSpace.lg,
                        GlSpace.md,
                        GlSpace.lg,
                        GlSpace.lg,
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: GlSpace.sm,
                        runSpacing: GlSpace.sm,
                        children: actions,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }
    final bool compact = context.isCompactLayout;
    return SafeArea(
      child: Dialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: compact ? GlSpace.md : GlSpace.xl + GlSpace.lg,
          vertical: GlSpace.xl,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                GlSpace.xl,
                GlSpace.lg,
                GlSpace.lg,
                GlSpace.md,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: GlType.heading.copyWith(color: p.ink),
                          ),
                        ),
                        if (description != null) ...<Widget>[
                          const SizedBox(height: GlSpace.xxs),
                          Text(
                            description!,
                            style: GlType.caption.copyWith(color: p.ink3),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (onClose != null)
                    GlIconButton(
                      icon: Icons.close,
                      tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                      onPressed: onClose,
                    ),
                ],
              ),
            ),
            if (child != null) ...<Widget>[
              Divider(height: 1, color: p.line),
              Flexible(
                child: scrollable
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.all(GlSpace.xl),
                        child: child,
                      )
                    : Padding(
                        padding: const EdgeInsets.all(GlSpace.xl),
                        child: child,
                      ),
              ),
            ],
            if (actions.isNotEmpty) ...<Widget>[
              Divider(height: 1, color: p.line),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: GlSpace.xl,
                  vertical: GlSpace.lg,
                ),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: GlSpace.sm,
                  runSpacing: GlSpace.sm,
                  children: actions,
                ),
              ),
            ],
          ],
        ),
        ),
      ),
    );
  }
}

class GlCropMarks extends StatelessWidget {
  const GlCropMarks({super.key, required this.color, this.inset = 8});

  final Color color;
  final double inset;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _CropMarksPainter(color: color, inset: inset),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _CropMarksPainter extends CustomPainter {
  const _CropMarksPainter({required this.color, required this.inset});

  final Color color;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    final double availW = size.width - inset * 2;
    final double availH = size.height - inset * 2;
    if (availW <= 4 || availH <= 4) return;
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final double length = math.min(10.0, math.min(availW, availH) * 0.45);
    final double l = inset;
    final double r = size.width - inset;
    final double t = inset;
    final double b = size.height - inset;
    final Path path = Path()
      ..moveTo(l, t + length)
      ..lineTo(l, t)
      ..lineTo(l + length, t)
      ..moveTo(r - length, t)
      ..lineTo(r, t)
      ..lineTo(r, t + length)
      ..moveTo(l, b - length)
      ..lineTo(l, b)
      ..lineTo(l + length, b)
      ..moveTo(r - length, b)
      ..lineTo(r, b)
      ..lineTo(r, b - length);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CropMarksPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.inset != inset;
}

/// A large selectable option used by export and preference dialogs.
class GlChoiceTile extends StatelessWidget {
  const GlChoiceTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.value,
    this.caption,
    this.icon,
  });

  final String label;
  final String? caption;
  final String? value;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final TextStyle valueStyle = GlType.numericLarge.copyWith(
      color: selected ? p.accentText : p.ink,
    );
    final TextStyle labelStyle = GlType.label.copyWith(
      color: selected ? p.accentText : p.ink2,
      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
    );
    final TextStyle captionStyle = GlType.micro.copyWith(color: p.ink3);

    return _GlTapSurface(
      label: value != null ? '$value $label' : label,
      selected: selected,
      onTap: onTap,
      color: selected ? p.accentSoft : p.sunken,
      borderColor: selected ? p.accent : p.line,
      minHeight: context.density.touch ? context.density.tapTarget : 0,
      padding: const EdgeInsets.symmetric(
        horizontal: GlSpace.md,
        vertical: GlSpace.sm,
      ),
      child: Row(
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(
              icon,
              size: GlIconSize.md,
              color: selected ? p.accentText : p.ink3,
            ),
            const SizedBox(width: GlSpace.sm),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (value != null)
                  Text(
                    value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: valueStyle,
                    strutStyle: StrutStyle.fromTextStyle(
                      valueStyle,
                      forceStrutHeight: true,
                    ),
                  ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: labelStyle,
                  strutStyle: StrutStyle.fromTextStyle(
                    labelStyle,
                    forceStrutHeight: true,
                  ),
                ),
                if (caption != null)
                  Text(
                    caption!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: captionStyle,
                    strutStyle: StrutStyle.fromTextStyle(
                      captionStyle,
                      forceStrutHeight: true,
                    ),
                  ),
              ],
            ),
          ),
          if (value == null)
            SizedBox(
              width: GlIconSize.md,
              height: GlIconSize.md,
              child: selected
                  ? Icon(
                      Icons.check,
                      size: GlIconSize.md,
                      color: p.accentText,
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}

/// Shared selectable option pill used across watermark, collage, and mobile sheets.
class GlChoicePill extends StatelessWidget {
  const GlChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.fontFamily,
    this.expand = false,
    this.toggled = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final String? fontFamily;
  final bool expand;
  final bool toggled;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final Color fg = selected ? p.accentText : p.ink2;
    return _GlTapSurface(
      label: label,
      selected: toggled ? null : selected,
      toggled: toggled ? selected : null,
      onTap: onTap,
      color: selected ? p.accentSoft : p.raised,
      borderColor: selected ? p.accent : p.line,
      borderWidth: selected ? 1.2 : 1.0,
      minWidth: expand ? double.infinity : (touch ? context.density.tapTarget : 0),
      minHeight: touch ? context.density.tapTarget : 28,
      padding: EdgeInsets.symmetric(
        horizontal: touch ? GlSpace.md : GlSpace.sm,
        vertical: touch ? GlSpace.sm : GlSpace.xs,
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: GlIconSize.sm, color: selected ? fg : p.ink3),
            const SizedBox(width: GlSpace.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GlType.caption.copyWith(
                fontFamily: fontFamily,
                color: fg,
                fontWeight: FontWeight.w500,
                fontFeatures: const <FontFeature>[GlType.tabular],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared clickable hex color badge used in inspector section headers.
class GlColorHexBadge extends StatelessWidget {
  const GlColorHexBadge({
    super.key,
    required this.color,
    required this.onTap,
    required this.semanticLabel,
    this.displayText,
  });

  final Color color;
  final VoidCallback onTap;
  final String semanticLabel;
  final String? displayText;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final String text = displayText ?? GlColorFormat.hex(color);
    return _GlTapSurface(
      label: '$semanticLabel: $text',
      onTap: onTap,
      color: color,
      borderColor: p.lineStrong,
      minHeight: touch ? context.density.tapTarget : 24,
      padding: EdgeInsets.symmetric(
        horizontal: touch ? GlSpace.md : GlSpace.sm,
        vertical: touch ? GlSpace.sm : GlSpace.xs,
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          text,
          style: GlType.numeric.copyWith(
            color: GlColorFormat.contrastLabelOn(color),
          ),
        ),
      ),
    );
  }
}

/// Shared compact stadium pill with an invisible 48dp touch cushion on touch
/// density. Reused by Android sheet headers, stage live-preview toggle, and
/// camera panel filter chips.
class GlCompactPill extends StatefulWidget {
  const GlCompactPill({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.toggled = false,
    this.outlined = false,
    this.solidAccent = false,
    this.neutralActive = false,
    this.icon,
    this.iconSize = GlIconSize.sm,
    this.tooltip,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final bool toggled;
  final bool outlined;
  final bool solidAccent;
  final bool neutralActive;
  final IconData? icon;
  final double iconSize;
  final String? tooltip;

  @override
  State<GlCompactPill> createState() => _GlCompactPillState();
}

class _GlCompactPillState extends State<GlCompactPill> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final GlDensity d = context.density;
    final bool touch = d.touch;
    final Color bg = widget.selected
        ? (widget.neutralActive
              ? p.ink
              : (widget.solidAccent ? p.accent : p.accentSoft))
        : (widget.outlined ? p.raised : p.sunken);
    final Color fg = widget.selected
        ? (widget.neutralActive
              ? p.surface
              : (widget.solidAccent ? p.onAccent : p.accentText))
        : (widget.outlined ? p.ink : p.ink2);
    final BorderSide side = _focused
        ? BorderSide(color: p.focus, width: 1.5)
        : (widget.selected
              ? (widget.neutralActive
                    ? BorderSide.none
                    : BorderSide(
                        color: widget.solidAccent
                            ? p.accent
                            : p.accent.withValues(alpha: 0.55),
                      ))
              : (widget.outlined ? BorderSide(color: p.line) : BorderSide.none));

    final Widget pillContent = ConstrainedBox(
      constraints: BoxConstraints(minHeight: touch ? GlSize.action : d.controlHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: GlSpace.md,
          vertical: GlSpace.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (widget.icon != null) ...<Widget>[
              Icon(widget.icon, size: widget.iconSize, color: fg),
              const SizedBox(width: GlSpace.xs),
            ],
            Flexible(
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GlType.caption.copyWith(
                  color: fg,
                  fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w500,
                  fontFeatures: const <FontFeature>[GlType.tabular],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final Color rippleBase =
        widget.selected && (widget.neutralActive || widget.solidAccent)
            ? fg
            : p.ink;
    final Widget interactive = touch
        ? Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(GlRadius.pill),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              onFocusChange: (bool value) {
                if (_focused != value) setState(() => _focused = value);
              },
              hoverColor: rippleBase.withValues(alpha: 0.10),
              splashColor: rippleBase.withValues(alpha: 0.16),
              highlightColor: rippleBase.withValues(alpha: 0.10),
              customBorder: const StadiumBorder(),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: d.tapTarget,
                  minHeight: d.tapTarget,
                ),
                child: Center(
                  widthFactor: 1.0,
                  child: Ink(
                    decoration: ShapeDecoration(
                      color: bg,
                      shape: StadiumBorder(side: side),
                    ),
                    child: pillContent,
                  ),
                ),
              ),
            ),
          )
        : Material(
            color: bg,
            shape: StadiumBorder(side: side),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              mouseCursor: SystemMouseCursors.click,
              hoverColor: rippleBase.withValues(alpha: 0.10),
              splashColor: rippleBase.withValues(alpha: 0.16),
              highlightColor: rippleBase.withValues(alpha: 0.10),
              customBorder: const StadiumBorder(),
              onFocusChange: (bool value) {
                if (_focused != value) setState(() => _focused = value);
              },
              onTap: widget.onTap,
              child: pillContent,
            ),
          );

    final Widget result = Semantics(
      button: true,
      selected: widget.toggled ? null : widget.selected,
      toggled: widget.toggled ? widget.selected : null,
      label: widget.label,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: interactive,
    );
    if (widget.tooltip == null || widget.tooltip!.isEmpty) return result;
    return Tooltip(
      message: widget.tooltip!,
      excludeFromSemantics: true,
      child: result,
    );
  }
}

/// Shared color formatting and contrast helpers for photo-driven color badges.
abstract final class GlColorFormat {
  static String hex(Color color) {
    final int rgb = color.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  /// Picks readable light/dark ink over an arbitrary user-chosen swatch color
  /// using the WCAG 2.1 midpoint luminance (0.179).
  static Color contrastLabelOn(Color background) {
    return background.computeLuminance() > 0.179
        ? GlPalette.light.ink
        : GlPalette.light.raised;
  }
}

/// Shared bottom-sheet drag handle used across modal and inline sheets so
/// sheet chrome stays visually consistent across the app.
class GlSheetHandle extends StatelessWidget {
  const GlSheetHandle({
    super.key,
    this.topMargin = GlSpace.sm,
    this.bottomMargin = GlSpace.xs,
  });

  final double topMargin;
  final double bottomMargin;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        margin: EdgeInsets.only(top: topMargin, bottom: bottomMargin),
        decoration: BoxDecoration(
          color: context.gl.lineStrong.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(GlRadius.pill),
        ),
      ),
    );
  }
}

/// Unified header for touch modal bottom sheets (camera picker, film stock
/// picker, font picker, gallery album sheet) so title scale, horizontal rhythm,
/// quiet mono counts, and close actions stay identical across sheets.
class GlSheetHeader extends StatelessWidget {
  const GlSheetHeader({
    super.key,
    required this.title,
    this.meta,
    this.actions = const <Widget>[],
    this.onClose,
    this.showBottomBorder = false,
    this.horizontalPadding = GlSpace.lg,
  });

  final String title;
  final String? meta;
  final List<Widget> actions;
  final VoidCallback? onClose;
  final bool showBottomBorder;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const GlSheetHandle(bottomMargin: 0),
        Container(
          constraints: BoxConstraints(minHeight: context.density.tapTarget),
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            GlSpace.xs,
            onClose != null ? GlSpace.xs : horizontalPadding,
            GlSpace.xs,
          ),
          decoration: showBottomBorder
              ? BoxDecoration(
                  border: Border(bottom: BorderSide(color: p.lineSoft)),
                )
              : null,
          child: Row(
            children: <Widget>[
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GlType.paneTitle.copyWith(color: p.ink),
                        ),
                      ),
                    ),
                    if (meta != null) ...<Widget>[
                      const SizedBox(width: GlSpace.sm),
                      Flexible(
                        child: Text(
                          meta!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GlType.numeric.copyWith(color: p.ink3),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              for (final Widget action in actions) ...<Widget>[
                const SizedBox(width: GlSpace.xs),
                action,
              ],
              if (onClose != null) ...<Widget>[
                const SizedBox(width: GlSpace.xs),
                GlIconButton(
                  icon: Icons.close,
                  tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                  onPressed: onClose,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Shared compact inline switch for inspector section headers.
/// Keeps a full 48dp touch target on touch density and a 24px scaled switch on
/// pointer density.
class GlInlineSwitch extends StatelessWidget {
  const GlInlineSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final Widget control = context.density.touch
        ? Switch(
            value: value,
            onChanged: onChanged,
            materialTapTargetSize: MaterialTapTargetSize.padded,
          )
        : SizedBox(
            height: 24,
            child: FittedBox(
              fit: BoxFit.contain,
              child: Switch(
                value: value,
                onChanged: onChanged,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          );
    if (semanticLabel == null) return control;
    return Semantics(
      toggled: value,
      onTap: () => onChanged(!value),
      excludeSemantics: true,
      label: semanticLabel,
      child: control,
    );
  }
}

/// Shared grouped surface container separated internally by quiet 1px
/// hairlines. Keeps related settings unified without stacking individual
/// bordered cards.
class GlGroupedCard extends StatelessWidget {
  const GlGroupedCard({
    super.key,
    required this.child,
    this.label,
    this.trailingMeta,
  });

  final Widget child;
  final String? label;
  final String? trailingMeta;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final Widget surface = Material(
      color: p.raised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(GlRadius.lg),
        side: BorderSide(color: p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
    if (label == null && trailingMeta == null) return surface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(
            left: GlSpace.xs,
            right: GlSpace.xs,
            bottom: GlSpace.xs,
          ),
          child: Row(
            children: <Widget>[
              if (label != null)
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      label!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.caption.copyWith(color: p.ink3),
                    ),
                  ),
                )
              else
                const Spacer(),
              if (trailingMeta != null) ...<Widget>[
                const SizedBox(width: GlSpace.sm),
                Text(
                  trailingMeta!,
                  style: GlType.numericSmall.copyWith(color: p.ink3),
                ),
              ],
            ],
          ),
        ),
        surface,
      ],
    );
  }
}

/// Compact square neutral-active icon toggle (e.g. Bold / Italic) paired
/// inline with pickers without competing with primary accent buttons.
class GlIconToggle extends StatefulWidget {
  const GlIconToggle({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<GlIconToggle> createState() => _GlIconToggleState();
}

class _GlIconToggleState extends State<GlIconToggle> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final double boxSize = touch ? context.density.tapTarget : GlSize.iconToggle;
    final BorderRadius radius = BorderRadius.circular(GlRadius.md);
    final Color rippleBase = widget.selected ? p.surface : p.ink;
    return Semantics(
      button: true,
      toggled: widget.selected,
      onTap: widget.onTap,
      excludeSemantics: true,
      label: widget.tooltip,
      child: Tooltip(
        message: widget.tooltip,
        child: Material(
          color: widget.selected ? p.ink : p.raised,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: _focused ? p.focus : (widget.selected ? p.ink : p.line),
              width: _focused ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            onTap: widget.onTap,
            onFocusChange: (bool value) {
              if (_focused != value) setState(() => _focused = value);
            },
            splashColor: rippleBase.withValues(alpha: 0.14),
            highlightColor: rippleBase.withValues(alpha: 0.08),
            borderRadius: radius,
            child: SizedBox(
              width: boxSize,
              height: boxSize,
              child: Icon(
                widget.icon,
                size: GlIconSize.lg,
                color: widget.selected ? p.surface : p.ink2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Renders a set of [GlChoicePill]s as a single horizontal scrollable row on
/// touch layouts (preventing multi-row 48dp pill stacks) and as a clean [Wrap]
/// on desktop pointer layouts.
class GlChoicePillStrip extends StatelessWidget {
  const GlChoicePillStrip({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (!context.density.touch) {
      return Wrap(
        spacing: GlSpace.xs,
        runSpacing: GlSpace.xs,
        children: children,
      );
    }
    final GlPalette p = context.gl;
    final Color? matColor = Material.maybeOf(context)?.color;
    final Color fade = (matColor != null && matColor.a >= 0.99)
        ? matColor
        : p.surface;
    return Stack(
      children: <Widget>[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(right: GlSpace.md),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int i = 0; i < children.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: GlSpace.sm),
                children[i],
              ],
            ],
          ),
        ),
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: GlSpace.lg,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: <Color>[
                    fade.withValues(alpha: 0),
                    fade.withValues(alpha: 0.92),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Compact editable row designed to live inside a [GlGroupedCard].
/// Tapping the row body opens a quick-edit modal sheet on touch layouts while
/// the optional trailing switch toggles visibility independently.
class GlQuickEditRow extends StatelessWidget {
  const GlQuickEditRow({
    super.key,
    required this.label,
    required this.previewText,
    required this.hasValue,
    required this.onTap,
    this.enabled = true,
    this.showDividerTop = false,
    this.onToggleEnabled,
    this.switchSemanticLabel,
  });

  final String label;
  final String previewText;
  final bool hasValue;
  final VoidCallback? onTap;
  final bool enabled;
  final bool showDividerTop;
  final ValueChanged<bool>? onToggleEnabled;
  final String? switchSemanticLabel;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final double minRowHeight = touch
        ? GlSize.fieldRowTouch
        : GlSize.fieldRow;
    final bool editable = onTap != null;

    final Widget rowBody = Semantics(
      button: editable,
      onTap: onTap,
      excludeSemantics: true,
      label: '$label, $previewText',
      child: InkWell(
        mouseCursor: editable
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minRowHeight),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              GlSpace.md,
              GlSpace.xs,
              onToggleEnabled != null ? GlSpace.xs : GlSpace.md,
              GlSpace.xs,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GlType.label.copyWith(
                          color: enabled ? p.ink : p.ink3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: GlSpace.xxs),
                      Text(
                        previewText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GlType.caption.copyWith(
                          color: hasValue && enabled ? p.ink2 : p.ink3,
                        ),
                      ),
                    ],
                  ),
                ),
                if (editable) ...<Widget>[
                  const SizedBox(width: GlSpace.sm),
                  Icon(
                    Icons.edit_outlined,
                    size: GlIconSize.md,
                    color: enabled
                        ? p.ink3
                        : p.ink3.withValues(alpha: 0.55),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return Container(
      decoration: showDividerTop
          ? BoxDecoration(
              border: Border(top: BorderSide(color: p.lineSoft)),
            )
          : null,
      child: Row(
        children: <Widget>[
          Expanded(child: rowBody),
          if (onToggleEnabled != null)
            Padding(
              padding: const EdgeInsets.only(right: GlSpace.sm),
              child: GlInlineSwitch(
                semanticLabel: switchSemanticLabel ?? label,
                value: enabled,
                onChanged: onToggleEnabled!,
              ),
            ),
        ],
      ),
    );
  }
}

