import 'dart:ui' as ui;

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
            dimension: 14,
            child: CircularProgressIndicator(
              strokeWidth: 1.8,
              color: variant == GlButtonVariant.primary ? p.onAccent : p.ink2,
            ),
          )
        : Icon(icon, size: 16);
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
            style: GlType.button.copyWith(
              color: variant == GlButtonVariant.primary ? p.onAccent : null,
            ),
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
    this.size = 18,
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
    final Widget button = IconButton(
      onPressed: onPressed,
      iconSize: size,
      tooltip: tooltip,
      icon: Icon(icon, color: selected ? p.accent : p.ink2),
    );
    if (badge == null) return Semantics(button: true, label: tooltip, child: button);
    return Semantics(
      button: true,
      label: tooltip,
      child: Badge(
        label: Text(badge!, style: GlType.micro.copyWith(color: p.onAccent)),
        backgroundColor: p.accent,
        child: button,
      ),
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
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(right: BorderSide(color: p.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ?header,
          Expanded(child: child),
        ],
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
      height: 44,
      padding: EdgeInsets.symmetric(horizontal: d.panePadding),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.line)),
      ),
      child: Row(
        children: <Widget>[
          Text(title, style: GlType.paneTitle.copyWith(color: p.ink)),
          if (subtitle != null) ...<Widget>[
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GlType.caption.copyWith(color: p.ink3),
              ),
            ),
          ],
          const Spacer(),
          if (meta != null)
            Text(meta!, style: GlType.numeric.copyWith(color: p.ink2)),
          ...actions.map(
            (Widget action) => Padding(
              padding: const EdgeInsets.only(left: 4),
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
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final GlDensity d = context.density;
    return Container(
      padding:
          padding ??
          EdgeInsets.fromLTRB(d.panePadding, GlSpace.lg, d.panePadding, GlSpace.lg),
      decoration: showHeader
          ? BoxDecoration(
              border: Border(top: BorderSide(color: p.lineSoft)),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (showHeader) ...<Widget>[
            Row(
              children: <Widget>[
                Text(title, style: GlType.section.copyWith(color: p.ink)),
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
                const Spacer(),
                ?trailing,
              ],
            ),
            const SizedBox(height: GlSpace.md),
          ] else if (trailing != null) ...<Widget>[
            Row(
              children: <Widget>[
                const Spacer(),
                trailing!,
              ],
            ),
            const SizedBox(height: GlSpace.sm),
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
              Text(label!, style: GlType.label.copyWith(color: p.ink2)),
              const Spacer(),
              ?trailing,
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
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.maxLength,
    this.textInputAction,
    this.focusNode,
  });

  final TextEditingController controller;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final int? maxLength;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final TextStyle textStyle = GlType.body.copyWith(color: p.ink);
    final StrutStyle lockedStrut = StrutStyle.fromTextStyle(
      textStyle,
      forceStrutHeight: true,
    );
    return SizedBox(
      height: 32,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        enabled: enabled,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        maxLength: maxLength,
        maxLines: 1,
        textAlignVertical: TextAlignVertical.center,
        textInputAction: textInputAction,
        style: textStyle,
        strutStyle: lockedStrut,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: textStyle.copyWith(color: p.ink3),
          counterText: '',
          isDense: true,
          constraints: const BoxConstraints.tightFor(height: 32),
          contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        ),
      ),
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
    final Widget row = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: options.map((GlSegmentedOption<T> option) {
        final bool selected = option.value == value;
        final Widget child = InkWell(
          onTap: () => onChanged(option.value),
          borderRadius: BorderRadius.circular(GlRadius.sm),
          child: AnimatedContainer(
            duration: GlDuration.fast,
            curve: GlCurve.standard,
            width: expand ? double.infinity : null,
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: GlSpace.sm),
            decoration: BoxDecoration(
              color: selected ? p.raised : Colors.transparent,
              borderRadius: BorderRadius.circular(GlRadius.sm),
              border: Border.all(
                color: selected ? p.line : Colors.transparent,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (option.icon != null) ...<Widget>[
                  Icon(
                    option.icon,
                    size: 14,
                    color: selected ? p.ink : p.ink3,
                  ),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    option.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GlType.label.copyWith(
                      color: selected ? p.ink : p.ink3,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        return expand
            ? Expanded(child: child)
            : Padding(
                padding: const EdgeInsets.only(right: 2),
                child: child,
              );
      }).toList(growable: false),
    );
    return Container(
      height: 32,
      padding: const EdgeInsets.all(GlSpace.xxs),
      decoration: BoxDecoration(
        color: p.sunken,
        borderRadius: BorderRadius.circular(GlRadius.md),
        border: Border.all(color: p.line),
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
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
        const SizedBox(width: 8),
        SizedBox(
          height: 28,
          child: FittedBox(
            fit: BoxFit.contain,
            child: Switch(
              value: value,
              onChanged: enabled ? onChanged : null,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ),
      ],
    );
  }
}

class GlSliderRow extends StatelessWidget {
  const GlSliderRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.valueLabel,
    this.supporting,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final int? divisions;
  final String? valueLabel;
  final String? supporting;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (label.isNotEmpty)
          Row(
            children: <Widget>[
              Text(label, style: GlType.label.copyWith(color: p.ink2)),
              const Spacer(),
              Text(
                valueLabel ?? value.toStringAsFixed(2),
                style: GlType.numeric.copyWith(color: p.ink),
              ),
            ],
          ),
        Row(
          children: <Widget>[
            Expanded(
              child: SizedBox(
                height: 28,
                child: Slider(
                  value: value.clamp(min, max),
                  min: min,
                  max: max,
                  divisions: divisions,
                  onChanged: onChanged,
                ),
              ),
            ),
            if (label.isEmpty) ...<Widget>[
              const SizedBox(width: GlSpace.sm),
              Text(
                valueLabel ?? value.toStringAsFixed(2),
                style: GlType.numeric.copyWith(color: p.ink2),
              ),
            ],
          ],
        ),
        if (supporting != null)
          Text(supporting!, style: GlType.caption.copyWith(color: p.ink3)),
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
    this.size = 22,
  });

  final List<Color> colors;
  final Color value;
  final ValueChanged<Color> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Wrap(
      spacing: GlSpace.sm,
      runSpacing: GlSpace.sm,
      children: colors.map((Color color) {
        final bool selected = color.toARGB32() == value.toARGB32();
        return Semantics(
          button: true,
          selected: selected,
          label: _hex(color),
          child: Tooltip(
            message: _hex(color),
            child: InkResponse(
              onTap: () => onChanged(color),
              radius: size,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? p.ink : p.lineStrong,
                    width: selected ? 2 : 1,
                  ),
                  boxShadow: selected
                      ? <BoxShadow>[
                          BoxShadow(
                            color: p.surface,
                            spreadRadius: 2,
                          ),
                          BoxShadow(
                            color: p.ink,
                            spreadRadius: 3,
                            blurRadius: 0,
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ),
        );
      }).toList(growable: false),
    );
  }

  static String _hex(Color color) {
    final int argb = color.toARGB32();
    return '#${argb.toRadixString(16).substring(2).toUpperCase()}';
  }
}

class GlCameraFinishBadge extends StatelessWidget {
  const GlCameraFinishBadge({
    super.key,
    required this.label,
    required this.silver,
    this.compact = false,
  });

  final String label;
  final bool silver;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final BoxDecoration dotDecoration = BoxDecoration(
      shape: BoxShape.circle,
      gradient: silver
          ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFFECE9E2), Color(0xFF9A978E)],
            )
          : null,
      color: silver ? null : const Color(0xFF232528),
      border: Border.all(
        color: p.isLight ? const Color(0x33000000) : p.lineStrong,
        width: 0.8,
      ),
    );
    if (compact) {
      return Tooltip(
        message: label,
        child: Container(width: 8, height: 8, decoration: dotDecoration),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: p.raised.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(GlRadius.pill),
        border: Border.all(color: p.line, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(width: 7, height: 7, decoration: dotDecoration),
          const SizedBox(width: 3),
          Text(
            label,
            style: GlType.micro.copyWith(
              fontSize: 9.5,
              height: 1.0,
              letterSpacing: 0,
              color: p.ink3,
            ),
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
    this.assetPath,
    required this.brand,
    required this.model,
    required this.selected,
    required this.onTap,
    this.width = GlSize.cameraCard,
    this.stageHeight = 52,
    this.showBrand = true,
    this.finishBadge,
    this.trailingOverlay,
  });

  final ui.Image? image;
  final String? assetPath;
  final String brand;
  final String model;
  final bool selected;
  final VoidCallback onTap;
  final double? width;
  final double stageHeight;
  final bool showBrand;
  final Widget? finishBadge;
  final Widget? trailingOverlay;

  @override
  State<GlCameraCard> createState() => _GlCameraCardState();
}

class _GlCameraCardState extends State<GlCameraCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool active = widget.selected || _hover;
    final Color stageColor = widget.selected
        ? Colors.transparent
        : (p.isLight
              ? Color.lerp(p.raised, p.sunken, 0.52)!
              : p.surface);
    final Color dividerColor = widget.selected
        ? p.accent.withValues(alpha: 0.22)
        : p.lineSoft;

    final Widget nameplate = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          if (widget.showBrand) ...<Widget>[
            Text(
              widget.brand.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GlType.micro.copyWith(
                fontSize: 9.5,
                color: widget.selected ? p.accentText : p.ink3,
                letterSpacing: 0.6,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 1),
          ],
          Text(
            widget.model,
            maxLines: 2,
            softWrap: true,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GlType.caption.copyWith(
              fontSize: 12,
              color: active ? p.ink : p.ink2,
              fontWeight: FontWeight.w600,
              height: 1.18,
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      selected: widget.selected,
      label: '${widget.brand} ${widget.model}',
      child: Tooltip(
        message: '${widget.brand} ${widget.model}',
        waitDuration: const Duration(milliseconds: 500),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: GlDuration.fast,
              curve: GlCurve.standard,
              width: widget.width,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: widget.selected ? p.accentSoft : p.raised,
                borderRadius: BorderRadius.circular(GlRadius.md),
                border: Border.all(
                  color: widget.selected
                      ? p.accent
                      : (_hover ? p.lineStrong : p.line),
                  width: widget.selected ? 1.5 : 1,
                ),
              ),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  return Column(
                    mainAxisSize: constraints.hasBoundedHeight
                        ? MainAxisSize.max
                        : MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Container(
                        height: widget.stageHeight,
                        color: stageColor,
                        child: Stack(
                          fit: StackFit.expand,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              child: Center(
                                child: widget.image != null
                                    ? RawImage(
                                        image: widget.image,
                                        fit: BoxFit.contain,
                                        filterQuality: FilterQuality.medium,
                                      )
                                    : widget.assetPath != null
                                    ? Image.asset(
                                        widget.assetPath!,
                                        cacheWidth: 280,
                                        fit: BoxFit.contain,
                                        filterQuality: FilterQuality.medium,
                                        gaplessPlayback: true,
                                        errorBuilder:
                                            (
                                              BuildContext context,
                                              Object _,
                                              StackTrace? _,
                                            ) => Icon(
                                              Icons.photo_camera_outlined,
                                              size: 22,
                                              color: p.ink3,
                                            ),
                                      )
                                    : Icon(
                                        Icons.photo_camera_outlined,
                                        size: 22,
                                        color: p.ink3,
                                      ),
                              ),
                            ),
                            if (widget.finishBadge != null)
                              Positioned(
                                left: 6,
                                bottom: 5,
                                child: widget.finishBadge!,
                              ),
                            if (widget.trailingOverlay != null)
                              Positioned(
                                top: 5,
                                right: 5,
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
  });

  final int index;
  final String name;
  final String meta;
  final Widget thumbnail;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final String removeTooltip;

  @override
  State<GlPhotoRow> createState() => _GlPhotoRowState();
}

class _GlPhotoRowState extends State<GlPhotoRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final GlDensity d = context.density;
    return Semantics(
      button: true,
      selected: widget.selected,
      label: '${(widget.index + 1).toString().padLeft(2, '0')} ${widget.name}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            height: GlSize.libraryRow,
            decoration: BoxDecoration(
              color: widget.selected ? p.accentSoft : Colors.transparent,
              border: Border(
                left: BorderSide(
                  color: widget.selected ? p.accent : Colors.transparent,
                  width: 2,
                ),
                bottom: BorderSide(color: p.lineSoft),
              ),
            ),
            padding: EdgeInsets.only(left: d.panePadding - 2, right: GlSpace.sm),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 20,
                  child: Text(
                    (widget.index + 1).toString().padLeft(2, '0'),
                    style: GlType.numeric.copyWith(
                      color: widget.selected ? p.accentText : p.ink3,
                    ),
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(GlRadius.xs),
                  child: SizedBox(width: 46, height: 38, child: widget.thumbnail),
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
                        style: GlType.bodyStrong.copyWith(
                          color: widget.selected ? p.ink : p.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GlType.caption.copyWith(color: p.ink3),
                      ),
                    ],
                  ),
                ),
                if (_hover || widget.selected)
                  GlIconButton(
                    icon: Icons.close,
                    tooltip: widget.removeTooltip,
                    size: 14,
                    onPressed: widget.onRemove,
                  )
                else
                  const SizedBox(width: 36),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GlPhotoStripCard extends StatelessWidget {
  const GlPhotoStripCard({
    super.key,
    required this.index,
    required this.thumbnail,
    required this.selected,
    required this.onTap,
    required this.label,
  });

  final int index;
  final Widget thumbnail;
  final bool selected;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 78,
          height: 58,
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? p.accent : p.line,
              width: selected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(GlRadius.xs),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(GlRadius.xs - 1),
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                thumbnail,
                Positioned(
                  left: 3,
                  top: 3,
                  child: Container(
                    color: p.canvas.withValues(alpha: 0.82),
                    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                    child: Text(
                      (index + 1).toString().padLeft(2, '0'),
                      style: GlType.micro.copyWith(color: p.ink2),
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

class GlEmptyState extends StatelessWidget {
  const GlEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                border: Border.all(color: p.lineStrong),
                borderRadius: BorderRadius.circular(GlRadius.md),
              ),
              child: Icon(icon, size: 20, color: p.ink3),
            ),
            const SizedBox(height: GlSpace.md),
            Text(title, style: GlType.bodyStrong.copyWith(color: p.ink)),
            const SizedBox(height: GlSpace.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GlType.caption.copyWith(color: p.ink3),
            ),
            if (action != null) ...<Widget>[
              const SizedBox(height: GlSpace.md),
              action!,
            ],
          ],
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
    required this.child,
    this.actions = const <Widget>[],
    this.maxWidth = 520,
    this.onClose,
    this.description,
  });

  final String title;
  final String? description;
  final Widget child;
  final List<Widget> actions;
  final double maxWidth;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool compact = context.isCompactLayout;
    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: compact ? GlSpace.md : 40,
        vertical: 24,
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
                GlSpace.md,
                GlSpace.md,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: GlType.heading.copyWith(color: p.ink),
                        ),
                        if (description != null) ...<Widget>[
                          const SizedBox(height: 3),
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
            Divider(height: 1, color: p.line),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(GlSpace.xl),
                child: child,
              ),
            ),
            if (actions.isNotEmpty) ...<Widget>[
              Divider(height: 1, color: p.line),
              Padding(
                padding: const EdgeInsets.all(GlSpace.lg),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: actions
                      .map(
                        (Widget action) => Padding(
                          padding: const EdgeInsets.only(left: GlSpace.sm),
                          child: action,
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
            ],
          ],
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
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const double length = 10;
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

class GlDivider extends StatelessWidget {
  const GlDivider({super.key, this.vertical = false, this.inset = 0});

  final bool vertical;
  final double inset;

  @override
  Widget build(BuildContext context) {
    final Color color = context.gl.line;
    return vertical
        ? VerticalDivider(width: 1, thickness: 1, color: color, indent: inset)
        : Divider(height: 1, thickness: 1, color: color, indent: inset);
  }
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

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(GlRadius.sm),
        child: AnimatedContainer(
          duration: GlDuration.fast,
          padding: const EdgeInsets.symmetric(
            horizontal: GlSpace.md,
            vertical: GlSpace.sm,
          ),
          // Keep border width constant (1.0) and reinforce the selected outline
          // with a zero-blur spread shadow so toggling never shifts text metrics.
          decoration: BoxDecoration(
            color: selected ? p.accentSoft : p.sunken,
            borderRadius: BorderRadius.circular(GlRadius.sm),
            border: Border.all(
              color: selected ? p.accent : p.line,
              width: 1,
            ),
            boxShadow: selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: p.accent,
                      spreadRadius: 0.5,
                      blurRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 16, color: selected ? p.accentText : p.ink3),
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
                  width: 15,
                  height: 15,
                  child: selected
                      ? Icon(Icons.check, size: 15, color: p.accentText)
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small read-only key/value line used inside inspector sections.
class GlInfoRow extends StatelessWidget {
  const GlInfoRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          Text(label, style: GlType.label.copyWith(color: p.ink2)),
          const Spacer(),
          Text(value, style: GlType.numeric.copyWith(color: p.ink)),
        ],
      ),
    );
  }
}

