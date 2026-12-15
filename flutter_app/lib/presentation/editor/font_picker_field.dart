import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../domain/watermark_renderer.dart' show resolveWatermarkFontFamily;
import '../../l10n/generated/app_localizations.dart';
import 'editor_controller.dart';

const List<WatermarkFont> _kBasicFonts = <WatermarkFont>[
  WatermarkFont.system,
  WatermarkFont.sans,
  WatermarkFont.serif,
  WatermarkFont.mono,
];

const List<WatermarkFont> _kVintageFonts = <WatermarkFont>[
  WatermarkFont.typewriter,
  WatermarkFont.editorial,
  WatermarkFont.script,
  WatermarkFont.retroMono,
];

const String _kSpecimenSample = 'Aa 35mm';
const double _kPopoverMinWidth = 240.0;
const double _kPopoverMinHeight = 160.0;
const double _kPopoverPreferredBelow = 260.0;
const double _kPopoverMaxHeight = 420.0;

String _fontDisplayName(AppLocalizations l10n, WatermarkFont font) {
  return switch (font) {
    WatermarkFont.system => l10n.watermarkFontSystem,
    WatermarkFont.sans => l10n.watermarkFontSans,
    WatermarkFont.serif => l10n.watermarkFontSerif,
    WatermarkFont.mono => l10n.watermarkFontMono,
    WatermarkFont.typewriter => l10n.watermarkFontTypewriter,
    WatermarkFont.editorial => l10n.watermarkFontEditorial,
    WatermarkFont.script => l10n.watermarkFontScript,
    WatermarkFont.retroMono => l10n.watermarkFontRetroMono,
  };
}

String _fontFamilySubtitle(AppLocalizations l10n, WatermarkFont font) {
  return switch (font) {
    WatermarkFont.system => l10n.fontFamilySystemSubtitle,
    WatermarkFont.sans => 'Montserrat',
    WatermarkFont.serif => 'Lora',
    WatermarkFont.mono => 'JetBrains Mono',
    WatermarkFont.typewriter => 'Courier Prime',
    WatermarkFont.editorial => 'Playfair Display',
    WatermarkFont.script => 'Caveat',
    WatermarkFont.retroMono => 'Space Mono',
  };
}

class _FontOption {
  const _FontOption({
    required this.builtInFont,
    required this.customFamily,
    required this.label,
    required this.fontFamily,
    this.customId,
  });

  final WatermarkFont builtInFont;
  final String customFamily;
  final String label;
  final String? fontFamily;
  final String? customId;

  bool get isCustom => customFamily.isNotEmpty;
}

List<_FontOption> _buildFontOptions(
  AppLocalizations l10n,
  List<CustomFontEntry> customFonts,
) {
  return <_FontOption>[
    for (final WatermarkFont f in _kBasicFonts)
      _FontOption(
        builtInFont: f,
        customFamily: '',
        label: _fontDisplayName(l10n, f),
        fontFamily: resolveWatermarkFontFamily(f),
      ),
    for (final WatermarkFont f in _kVintageFonts)
      _FontOption(
        builtInFont: f,
        customFamily: '',
        label: _fontDisplayName(l10n, f),
        fontFamily: resolveWatermarkFontFamily(f),
      ),
    for (final CustomFontEntry entry in customFonts)
      _FontOption(
        builtInFont: WatermarkFont.system,
        customFamily: entry.family,
        label: entry.name,
        fontFamily: entry.family,
        customId: entry.id,
      ),
  ];
}

List<Widget> _buildGroupedFontSections({
  required AppLocalizations l10n,
  required GlPalette palette,
  required int optionCount,
  required bool hasCustomFonts,
  required double sectionGap,
  required double headerGap,
  required Widget Function(int index) buildRow,
}) {
  final int basicEnd = _kBasicFonts.length;
  final int vintageEnd = basicEnd + _kVintageFonts.length;
  return <Widget>[
    _FontGroupHeader(label: l10n.fontGroupBasic),
    SizedBox(height: headerGap),
    for (int i = 0; i < basicEnd; i++) buildRow(i),
    SizedBox(height: sectionGap),
    Divider(height: 1, thickness: 1, color: palette.lineSoft),
    SizedBox(height: sectionGap),
    _FontGroupHeader(label: l10n.fontGroupVintage),
    SizedBox(height: headerGap),
    for (int i = basicEnd; i < vintageEnd; i++) buildRow(i),
    if (hasCustomFonts) ...<Widget>[
      SizedBox(height: sectionGap),
      Divider(height: 1, thickness: 1, color: palette.lineSoft),
      SizedBox(height: sectionGap),
      _FontGroupHeader(label: l10n.fontGroupCustom),
      SizedBox(height: headerGap),
      for (int i = vintageEnd; i < optionCount; i++) buildRow(i),
    ],
  ];
}

/// Curated + custom font selector shared across Watermark, Camera, and Collage
/// modes.
///
/// - **Desktop pointer layouts**: opens an anchored popover strictly inside the
///   right inspector column with zero dark scrim so the center preview canvas
///   stays 100% unobstructed, supporting real-time hover and `↑`/`↓` live
///   preview.
/// - **Compact or touch layouts (Android phones, tablets & foldables)**: opens
///   a native Modal Bottom Sheet with 48dp touch targets, System Back support,
///   and SafeArea / IME inset handling.
class FontPickerField extends StatefulWidget {
  const FontPickerField({
    super.key,
    required this.controller,
    required this.selectedFont,
    required this.selectedCustomFontFamily,
    required this.onSelectFont,
    required this.onSelectCustomFont,
    required this.applyMode,
    this.showLabel = true,
  });

  final GearLabController controller;
  final WatermarkFont selectedFont;
  final String selectedCustomFontFamily;
  final ValueChanged<WatermarkFont> onSelectFont;
  final ValueChanged<String> onSelectCustomFont;
  final ComposeMode applyMode;
  final bool showLabel;

  @override
  State<FontPickerField> createState() => _FontPickerFieldState();
}

class _FontPickerFieldState extends State<FontPickerField>
    with WidgetsBindingObserver {
  final GlobalKey _triggerKey = GlobalKey();
  final FocusNode _triggerFocusNode = FocusNode();
  bool _triggerFocused = false;
  OverlayEntry? _popoverEntry;
  ScrollPosition? _scrollPosition;
  WatermarkFont? _savedFont;
  String? _savedCustomFamily;

  bool get _isPopoverOpen => _popoverEntry != null;

  @override
  void dispose() {
    _closeDesktopPopover(restorePreview: true, notify: false);
    _triggerFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (_isPopoverOpen) {
      _closeDesktopPopover(restorePreview: true);
    }
  }

  void _onAncestorScroll() {
    if (_isPopoverOpen) {
      _closeDesktopPopover(restorePreview: true);
    }
  }

  void _detachPopoverListeners() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollPosition?.removeListener(_onAncestorScroll);
    _scrollPosition = null;
  }

  void _closeDesktopPopover({
    bool restorePreview = true,
    bool notify = true,
    bool restoreFocus = false,
  }) {
    final OverlayEntry? entry = _popoverEntry;
    if (entry == null) return;
    _popoverEntry = null;
    _detachPopoverListeners();
    entry.remove();
    entry.dispose();
    if (restorePreview) {
      widget.controller.clearTransientFontPreview(notify: notify);
    }
    _savedFont = null;
    _savedCustomFamily = null;
    if (notify && mounted) {
      setState(() {});
      if (restoreFocus) {
        _triggerFocusNode.requestFocus();
      }
    }
  }

  void _commitOption(_FontOption option, {bool restoreFocus = false}) {
    _closeDesktopPopover(restorePreview: false, restoreFocus: restoreFocus);
    if (option.isCustom) {
      widget.onSelectCustomFont(option.customFamily);
    } else {
      widget.onSelectFont(option.builtInFont);
    }
  }

  void _removeCustomFontFromPopover(CustomFontEntry entry) {
    if (_savedCustomFamily == entry.family) {
      _savedCustomFamily = '';
    }
    widget.controller.removeCustomFont(entry.id);
    _popoverEntry?.markNeedsBuild();
  }

  Future<void> _openPicker(BuildContext context) async {
    if (context.useTouchSheet) {
      await _openMobileSheet(context);
      return;
    }
    if (_isPopoverOpen) {
      _closeDesktopPopover(restorePreview: true);
      return;
    }
    _openDesktopPopover(context);
  }

  void _openDesktopPopover(BuildContext context) {
    final RenderBox? box =
        _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    final OverlayState overlay = Overlay.of(context, rootOverlay: true);
    if (box == null) return;

    final Offset origin = box.localToGlobal(Offset.zero);
    final Size triggerSize = box.size;
    final Size screen = MediaQuery.sizeOf(context);
    const double gap = GlSpace.xs;
    const double edgePad = GlSpace.md;

    final double availBelow =
        screen.height - (origin.dy + triggerSize.height + gap) - edgePad;
    final double availAbove = origin.dy - gap - edgePad;
    final bool openBelow =
        availBelow >= _kPopoverPreferredBelow || availBelow >= availAbove;
    final double maxHeight = math.min(
      _kPopoverMaxHeight,
      math.max(_kPopoverMinHeight, openBelow ? availBelow : availAbove),
    );
    final double popoverWidth = math.max(_kPopoverMinWidth, triggerSize.width);
    final double left = origin.dx.clamp(
      edgePad,
      math.max(edgePad, screen.width - popoverWidth - edgePad),
    );

    _savedFont = widget.selectedFont;
    _savedCustomFamily = widget.selectedCustomFontFamily;

    final OverlayEntry entry = OverlayEntry(
      builder: (BuildContext overlayContext) {
        final WatermarkFont committedFont = _savedFont ?? widget.selectedFont;
        final String committedCustom =
            _savedCustomFamily ?? widget.selectedCustomFontFamily;
        return Stack(
          children: <Widget>[
            // Transparent click-outside catcher — zero dark scrim so the
            // center photo preview stays 100% bright and unobstructed.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _closeDesktopPopover(restorePreview: true),
              ),
            ),
            Positioned(
              left: left,
              width: popoverWidth,
              top: openBelow ? origin.dy + triggerSize.height + gap : null,
              bottom: openBelow ? null : screen.height - origin.dy + gap,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: _DesktopFontPopover(
                  controller: widget.controller,
                  committedFont: committedFont,
                  committedCustomFamily: committedCustom,
                  openBelow: openBelow,
                  onPreview: (_FontOption option) {
                    widget.controller.previewFontTransient(
                      mode: widget.applyMode,
                      font: option.builtInFont,
                      customFontFamily: option.customFamily,
                    );
                  },
                  onRestorePreview: () {
                    widget.controller.clearTransientFontPreview();
                  },
                  onCommit: (_FontOption option, {bool fromKeyboard = false}) =>
                      _commitOption(option, restoreFocus: fromKeyboard),
                  onCancel: ({bool fromKeyboard = false}) =>
                      _closeDesktopPopover(
                        restorePreview: true,
                        restoreFocus: fromKeyboard,
                      ),
                  onRemoveCustomFont: _removeCustomFontFromPopover,
                  onImportFont: () async {
                    final AppLocalizations localizations = AppLocalizations.of(
                      context,
                    );
                    final ScaffoldMessengerState? messenger =
                        ScaffoldMessenger.maybeOf(context);
                    _closeDesktopPopover(restorePreview: true);
                    final bool imported = await widget.controller
                        .importCustomFont(
                          dialogTitle: localizations.watermarkFontImport,
                          applyToMode: widget.applyMode,
                        );
                    if (!imported && widget.controller.lastFontImportFailed) {
                      messenger
                        ?..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              localizations.watermarkFontImportFailed,
                            ),
                          ),
                        );
                    }
                  },
                ),
              ),
            ),
          ],
        );
      },
    );

    _popoverEntry = entry;
    WidgetsBinding.instance.addObserver(this);
    _scrollPosition = Scrollable.maybeOf(context)?.position;
    _scrollPosition?.addListener(_onAncestorScroll);
    overlay.insert(entry);
    setState(() {});
  }

  Future<void> _openMobileSheet(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final GlPalette p = context.gl;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: p.raised,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(GlRadius.xl)),
      ),
      builder: (BuildContext sheetContext) {
        return _MobileFontSheetBody(
          controller: widget.controller,
          applyMode: widget.applyMode,
          onSelectFont: (WatermarkFont font) {
            widget.onSelectFont(font);
            Navigator.of(sheetContext).pop();
          },
          onSelectCustomFont: (String family) {
            widget.onSelectCustomFont(family);
            Navigator.of(sheetContext).pop();
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final bool useSheet = context.useTouchSheet;

    final Widget picker = ValueListenableBuilder<List<CustomFontEntry>>(
      valueListenable: widget.controller.customFonts,
      builder: (
        BuildContext context,
        List<CustomFontEntry> customFonts,
        Widget? _,
      ) {
          final CustomFontEntry? activeCustom =
              widget.selectedCustomFontFamily.isEmpty
              ? null
              : customFonts
                    .where(
                      (CustomFontEntry e) =>
                          e.family == widget.selectedCustomFontFamily,
                    )
                    .firstOrNull;
          final String title = activeCustom != null
              ? activeCustom.name
              : _fontDisplayName(l10n, widget.selectedFont);
          final String subtitle = activeCustom != null
              ? l10n.fontGroupCustom
              : _fontFamilySubtitle(l10n, widget.selectedFont);
          final String? activeFamily = activeCustom != null
              ? activeCustom.family
              : resolveWatermarkFontFamily(widget.selectedFont);
          final double badgeSize = GlSize.action;

          return Semantics(
            button: true,
            excludeSemantics: true,
            onTap: () => _openPicker(context),
            label: '${l10n.watermarkFont}: $title',
            child: Material(
              key: _triggerKey,
              color: p.raised,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(GlRadius.md),
                side: BorderSide(
                  color: _triggerFocused
                      ? p.focus
                      : (_isPopoverOpen ? p.accent : p.line),
                  width: _triggerFocused
                      ? 1.5
                      : (_isPopoverOpen ? 1.25 : 1.0),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                focusNode: _triggerFocusNode,
                mouseCursor: SystemMouseCursors.click,
                onFocusChange: (bool focused) {
                  if (_triggerFocused != focused) {
                    setState(() => _triggerFocused = focused);
                  }
                },
                onTap: () => _openPicker(context),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: touch ? context.density.tapTarget : 40.0,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: GlSpace.sm,
                      vertical: GlSpace.xs,
                    ),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: badgeSize,
                          height: badgeSize,
                          padding: const EdgeInsets.all(GlSpace.xxs),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.sunken,
                            borderRadius: BorderRadius.circular(GlRadius.xs),
                            border: Border.all(color: p.lineSoft),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Aa',
                              maxLines: 1,
                              style: GlType.bodyStrong.copyWith(
                                height: 1.0,
                                color: p.ink,
                                fontFamily: activeFamily,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: GlSpace.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GlType.label.copyWith(
                                  color: p.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GlType.micro.copyWith(color: p.ink3),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: GlSpace.xs),
                        Icon(
                          useSheet
                              ? Icons.chevron_right
                              : (_isPopoverOpen
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down),
                          size: GlIconSize.lg,
                          color: _isPopoverOpen ? p.accent : p.ink3,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    if (!widget.showLabel) return picker;
    return GlField(label: l10n.watermarkFont, child: picker);
  }
}

/// Anchored desktop popover with zero dark scrim and live hover / `↑↓` preview.
class _DesktopFontPopover extends StatefulWidget {
  const _DesktopFontPopover({
    required this.controller,
    required this.committedFont,
    required this.committedCustomFamily,
    required this.openBelow,
    required this.onPreview,
    required this.onRestorePreview,
    required this.onCommit,
    required this.onCancel,
    required this.onRemoveCustomFont,
    required this.onImportFont,
  });

  final GearLabController controller;
  final WatermarkFont committedFont;
  final String committedCustomFamily;
  final bool openBelow;
  final ValueChanged<_FontOption> onPreview;
  final VoidCallback onRestorePreview;
  final void Function(_FontOption option, {bool fromKeyboard}) onCommit;
  final void Function({bool fromKeyboard}) onCancel;
  final ValueChanged<CustomFontEntry> onRemoveCustomFont;
  final VoidCallback onImportFont;

  @override
  State<_DesktopFontPopover> createState() => _DesktopFontPopoverState();
}

class _DesktopFontPopoverState extends State<_DesktopFontPopover> {
  final FocusNode _focusNode = FocusNode();
  final List<GlobalKey> _rowKeys = <GlobalKey>[];
  int? _hoveredIndex;
  int? _keyboardIndex;
  CustomFontEntry? _pendingDeleteFont;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _syncRowKeys(int count) {
    while (_rowKeys.length < count) {
      _rowKeys.add(GlobalKey());
    }
    if (_rowKeys.length > count) {
      _rowKeys.removeRange(count, _rowKeys.length);
    }
  }

  void _scrollIndexIntoView(int index, {required bool down}) {
    if (index < 0 || index >= _rowKeys.length) return;
    final BuildContext? rowCtx = _rowKeys[index].currentContext;
    if (rowCtx == null) return;
    Scrollable.ensureVisible(
      rowCtx,
      duration: context.glDuration(GlDuration.fast),
      curve: GlCurve.standard,
      alignmentPolicy: down
          ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
          : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    );
  }

  int _committedIndex(List<_FontOption> options) {
    for (int i = 0; i < options.length; i++) {
      final _FontOption opt = options[i];
      if (widget.committedCustomFamily.isNotEmpty) {
        if (opt.customFamily == widget.committedCustomFamily) return i;
      } else if (!opt.isCustom && opt.builtInFont == widget.committedFont) {
        return i;
      }
    }
    return 0;
  }

  int _clampIndex(int? idx, int length, int fallback) {
    if (idx == null || idx < 0 || idx >= length) return fallback;
    return idx;
  }

  KeyEventResult _handleKey(
    List<_FontOption> options,
    KeyEvent event,
  ) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final LogicalKeyboardKey key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      widget.onCancel(fromKeyboard: true);
      return KeyEventResult.handled;
    }
    if (options.isEmpty) return KeyEventResult.handled;
    final int fallback = _committedIndex(options);
    if (key == LogicalKeyboardKey.arrowDown) {
      final int current = _clampIndex(
        _keyboardIndex ?? _hoveredIndex,
        options.length,
        fallback,
      );
      final int next = (current + 1) % options.length;
      setState(() {
        _keyboardIndex = next;
        _hoveredIndex = null;
      });
      widget.onPreview(options[next]);
      _scrollIndexIntoView(next, down: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      final int current = _clampIndex(
        _keyboardIndex ?? _hoveredIndex,
        options.length,
        fallback,
      );
      final int prev = (current - 1 + options.length) % options.length;
      setState(() {
        _keyboardIndex = prev;
        _hoveredIndex = null;
      });
      widget.onPreview(options[prev]);
      _scrollIndexIntoView(prev, down: false);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      final int target = _clampIndex(
        _keyboardIndex ?? _hoveredIndex,
        options.length,
        fallback,
      );
      widget.onCommit(options[target], fromKeyboard: true);
      return KeyEventResult.handled;
    }
    // Consume editor navigation / destructive / save-export shortcuts while
    // the popover is active so they never leak underneath an uncommitted
    // hover/keyboard preview.
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.delete ||
        key == LogicalKeyboardKey.backspace ||
        ((HardwareKeyboard.instance.isControlPressed ||
                HardwareKeyboard.instance.isMetaPressed) &&
            (key == LogicalKeyboardKey.keyS ||
                key == LogicalKeyboardKey.keyE))) {
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;

    return ValueListenableBuilder<List<CustomFontEntry>>(
      valueListenable: widget.controller.customFonts,
      builder: (
        BuildContext context,
        List<CustomFontEntry> customFonts,
        Widget? _,
      ) {
        final List<_FontOption> options = _buildFontOptions(l10n, customFonts);
        _syncRowKeys(options.length);
        final int committedIdx = _committedIndex(options);
        final int? validHovered =
            (_hoveredIndex != null && _hoveredIndex! < options.length)
            ? _hoveredIndex
            : null;
        final int? validKeyboard =
            (_keyboardIndex != null && _keyboardIndex! < options.length)
            ? _keyboardIndex
            : null;
        final int activePreviewIdx =
            validHovered ?? validKeyboard ?? committedIdx;

        final Map<String, CustomFontEntry> customById =
            <String, CustomFontEntry>{
              for (final CustomFontEntry entry in customFonts) entry.id: entry,
            };

        Widget buildRow(int index) {
          final _FontOption opt = options[index];
          final bool isCommitted = index == committedIdx;
          final bool isPreviewing = index == activePreviewIdx;
          final CustomFontEntry? customEntry = opt.customId == null
              ? null
              : customById[opt.customId!];
          return MouseRegion(
            key: _rowKeys[index],
            cursor: SystemMouseCursors.click,
            onEnter: (_) {
              if (_hoveredIndex == index) return;
              setState(() {
                _hoveredIndex = index;
                _keyboardIndex = null;
              });
              widget.onPreview(opt);
            },
            child: _FontSpecimenRow(
              specimen: _kSpecimenSample,
              label: opt.label,
              fontFamily: opt.fontFamily,
              selected: isCommitted,
              highlighted: isPreviewing && !isCommitted,
              compactDesktop: true,
              onTap: () => widget.onCommit(opt),
              onRemove: customEntry == null
                  ? null
                  : () => setState(() => _pendingDeleteFont = customEntry),
              removeTooltip: l10n.watermarkFontRemove,
            ),
          );
        }

        return TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: 1.0),
          duration: context.glDuration(GlDuration.fast),
          curve: GlCurve.standard,
          builder: (BuildContext context, double t, Widget? child) {
            final double dy =
                (1.0 - t) * (widget.openBelow ? -GlSpace.xs : GlSpace.xs);
            return Opacity(
              opacity: t,
              alwaysIncludeSemantics: true,
              child: Transform.translate(offset: Offset(0, dy), child: child),
            );
          },
          child: FocusScope(
            autofocus: true,
            child: Focus(
              focusNode: _focusNode,
              autofocus: true,
              onKeyEvent: (FocusNode node, KeyEvent event) =>
                  _handleKey(options, event),
              child: Material(
                color: p.raised,
                elevation: p.isLight ? 8 : 3,
                shadowColor: p.shadow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(GlRadius.md),
                  side: BorderSide(color: p.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Flexible(
                      child: MouseRegion(
                        onExit: (_) {
                          if (_hoveredIndex != null) {
                            setState(() => _hoveredIndex = null);
                            if (_keyboardIndex == null) {
                              widget.onRestorePreview();
                            }
                          }
                        },
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(
                            GlSpace.sm,
                            GlSpace.sm,
                            GlSpace.sm,
                            GlSpace.xs,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _buildGroupedFontSections(
                              l10n: l10n,
                              palette: p,
                              optionCount: options.length,
                              hasCustomFonts: customFonts.isNotEmpty,
                              sectionGap: GlSpace.sm,
                              headerGap: GlSpace.xs,
                              buildRow: buildRow,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_pendingDeleteFont != null &&
                        customById.containsKey(_pendingDeleteFont!.id))
                      _FontDeleteConfirmBar(
                        fontName: _pendingDeleteFont!.name,
                        onCancel: () =>
                            setState(() => _pendingDeleteFont = null),
                        onConfirm: () {
                          final CustomFontEntry target = _pendingDeleteFont!;
                          setState(() {
                            _pendingDeleteFont = null;
                            if (_hoveredIndex != null &&
                                _hoveredIndex! >= options.length - 1) {
                              _hoveredIndex = null;
                            }
                            if (_keyboardIndex != null &&
                                _keyboardIndex! >= options.length - 1) {
                              _keyboardIndex = null;
                            }
                          });
                          widget.onRemoveCustomFont(target);
                        },
                      )
                    else ...<Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          GlSpace.md,
                          GlSpace.xs,
                          GlSpace.md,
                          GlSpace.sm,
                        ),
                        child: Text(
                          l10n.fontPreviewHint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GlType.micro.copyWith(color: p.ink3),
                        ),
                      ),
                      Divider(height: 1, thickness: 1, color: p.line),
                      InkWell(
                        mouseCursor: SystemMouseCursors.click,
                        onTap: widget.onImportFont,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: context.density.tapTarget,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: GlSpace.md,
                              vertical: GlSpace.sm,
                            ),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  Icons.add,
                                  size: GlIconSize.md,
                                  color: p.ink2,
                                ),
                                const SizedBox(width: GlSpace.sm),
                                Expanded(
                                  child: Text(
                                    l10n.fontImportLocal,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GlType.label.copyWith(color: p.ink),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Android / compact / touch Modal Bottom Sheet font specimen drawer.
class _MobileFontSheetBody extends StatefulWidget {
  const _MobileFontSheetBody({
    required this.controller,
    required this.applyMode,
    required this.onSelectFont,
    required this.onSelectCustomFont,
  });

  final GearLabController controller;
  final ComposeMode applyMode;
  final ValueChanged<WatermarkFont> onSelectFont;
  final ValueChanged<String> onSelectCustomFont;

  @override
  State<_MobileFontSheetBody> createState() => _MobileFontSheetBodyState();
}

class _MobileFontSheetBodyState extends State<_MobileFontSheetBody> {
  CustomFontEntry? _pendingDeleteFont;

  @override
  Widget build(BuildContext context) {
    final GearLabController controller = widget.controller;
    final ComposeMode applyMode = widget.applyMode;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final EdgeInsets pad = MediaQuery.paddingOf(context);
    final double viewInsetBottom = MediaQuery.viewInsetsOf(context).bottom;
    final double availableH = math.max(
      240.0,
      MediaQuery.sizeOf(context).height - viewInsetBottom,
    );
    final double maxSheetH = availableH * 0.78;

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        controller,
        controller.customFonts,
      ]),
      builder: (BuildContext context, Widget? _) {
        final List<CustomFontEntry> customFonts = controller.customFonts.value;
        final Map<String, CustomFontEntry> customById =
            <String, CustomFontEntry>{
              for (final CustomFontEntry entry in customFonts) entry.id: entry,
            };
        final List<_FontOption> options = _buildFontOptions(l10n, customFonts);
        final WatermarkFont liveFont = switch (applyMode) {
          ComposeMode.camera => controller.currentStyle.cameraFont,
          ComposeMode.collage => controller.currentStyle.collage.font,
          ComposeMode.watermark ||
          ComposeMode.film => controller.currentStyle.watermark.font,
        };
        final String liveCustomFamily = switch (applyMode) {
          ComposeMode.camera => controller.currentStyle.cameraCustomFontFamily,
          ComposeMode.collage =>
            controller.currentStyle.collage.customFontFamily,
          ComposeMode.watermark ||
          ComposeMode.film =>
            controller.currentStyle.watermark.customFontFamily,
        };

        Widget buildRow(int index) {
          final _FontOption opt = options[index];
          final bool isSelected = opt.isCustom
              ? liveCustomFamily == opt.customFamily
              : (liveCustomFamily.isEmpty && liveFont == opt.builtInFont);
          final CustomFontEntry? customEntry = opt.customId == null
              ? null
              : customById[opt.customId!];
          return _FontSpecimenRow(
            specimen: _kSpecimenSample,
            label: opt.label,
            fontFamily: opt.fontFamily,
            selected: isSelected,
            onTap: () {
              if (_pendingDeleteFont != null) {
                setState(() => _pendingDeleteFont = null);
              }
              if (opt.isCustom) {
                widget.onSelectCustomFont(opt.customFamily);
              } else {
                widget.onSelectFont(opt.builtInFont);
              }
            },
            onRemove: customEntry == null
                ? null
                : () => setState(() => _pendingDeleteFont = customEntry),
            removeTooltip: l10n.watermarkFontRemove,
          );
        }

        final CustomFontEntry? activeConfirm =
            (_pendingDeleteFont != null &&
                customById.containsKey(_pendingDeleteFont!.id))
            ? _pendingDeleteFont
            : null;

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxSheetH),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.only(left: pad.left, right: pad.right),
                child: GlSheetHeader(
                  title: l10n.fontPickerTitle,
                  onClose: () => Navigator.of(context).pop(),
                ),
              ),
              Divider(height: 1, thickness: 1, color: p.line),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.fromLTRB(
                    GlSpace.md + pad.left,
                    GlSpace.md,
                    GlSpace.md + pad.right,
                    GlSpace.md,
                  ),
                  children: _buildGroupedFontSections(
                    l10n: l10n,
                    palette: p,
                    optionCount: options.length,
                    hasCustomFonts: customFonts.isNotEmpty,
                    sectionGap: GlSpace.md,
                    headerGap: GlSpace.xs,
                    buildRow: buildRow,
                  ),
                ),
              ),
              Divider(height: 1, thickness: 1, color: p.line),
              SafeArea(
                top: false,
                child: activeConfirm != null
                    ? _FontDeleteConfirmBar(
                        fontName: activeConfirm.name,
                        onCancel: () =>
                            setState(() => _pendingDeleteFont = null),
                        onConfirm: () {
                          final String targetId = activeConfirm.id;
                          setState(() => _pendingDeleteFont = null);
                          controller.removeCustomFont(targetId);
                        },
                      )
                    : Padding(
                        padding: const EdgeInsets.all(GlSpace.md),
                        child: GlButton(
                          icon: Icons.add,
                          label: l10n.fontImportLocal,
                          variant: GlButtonVariant.secondary,
                          expand: true,
                          onPressed: () async {
                            final ScaffoldMessengerState? messenger =
                                ScaffoldMessenger.maybeOf(context);
                            final bool imported = await controller
                                .importCustomFont(
                                  dialogTitle: l10n.watermarkFontImport,
                                  applyToMode: applyMode,
                                );
                            if (imported && context.mounted) {
                              Navigator.of(context).pop();
                            } else if (!imported &&
                                controller.lastFontImportFailed &&
                                context.mounted) {
                              messenger
                                ?..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      l10n.watermarkFontImportFailed,
                                    ),
                                  ),
                                );
                            }
                          },
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FontDeleteConfirmBar extends StatelessWidget {
  const _FontDeleteConfirmBar({
    required this.fontName,
    required this.onCancel,
    required this.onConfirm,
  });

  final String fontName;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    return Container(
      padding: const EdgeInsets.all(GlSpace.md),
      color: p.danger.withValues(alpha: 0.08),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.watermarkFontDeleteConfirm(fontName),
            style: GlType.caption.copyWith(color: p.ink),
          ),
          const SizedBox(height: GlSpace.sm),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: GlSpace.xs,
            runSpacing: GlSpace.xs,
            children: <Widget>[
              GlButton(
                label: l10n.cancel,
                variant: GlButtonVariant.ghost,
                onPressed: onCancel,
              ),
              GlButton(
                label: l10n.watermarkFontRemove,
                variant: GlButtonVariant.danger,
                onPressed: onConfirm,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FontGroupHeader extends StatelessWidget {
  const _FontGroupHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: GlSpace.sm),
        child: Text(
          label,
          style: GlType.micro.copyWith(color: context.gl.ink3),
        ),
      ),
    );
  }
}

class _FontSpecimenRow extends StatelessWidget {
  const _FontSpecimenRow({
    required this.specimen,
    required this.label,
    required this.fontFamily,
    required this.selected,
    required this.onTap,
    this.highlighted = false,
    this.compactDesktop = false,
    this.onRemove,
    this.removeTooltip,
  });

  final String specimen;
  final String label;
  final String? fontFamily;
  final bool selected;
  final bool highlighted;
  final bool compactDesktop;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  final String? removeTooltip;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final Color bgColor = selected
        ? p.accentSoft
        : (highlighted ? p.sunken : Colors.transparent);
    final double rowMinHeight = touch
        ? context.density.tapTarget
        : (compactDesktop ? GlSize.action : 36.0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: GlSpace.xxs),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(GlRadius.xs),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                button: true,
                selected: selected,
                excludeSemantics: true,
                onTap: onTap,
                label: label,
                child: InkWell(
                  mouseCursor: SystemMouseCursors.click,
                  onTap: onTap,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: rowMinHeight),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: GlSpace.sm,
                        vertical: compactDesktop ? GlSpace.xs : GlSpace.sm,
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              specimen,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: (compactDesktop
                                      ? GlType.body
                                      : GlType.paneTitle)
                                  .copyWith(
                                    height: 1.2,
                                    fontWeight: FontWeight.w500,
                                    color: p.ink,
                                    fontFamily: fontFamily,
                                  ),
                            ),
                          ),
                          const SizedBox(width: GlSpace.sm),
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: GlType.label.copyWith(
                                color: selected ? p.accentText : p.ink2,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          if (selected) ...<Widget>[
                            const SizedBox(width: GlSpace.xs),
                            Icon(
                              Icons.check,
                              size: GlIconSize.md,
                              color: p.accent,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (onRemove != null) ...<Widget>[
              GlIconButton(
                icon: Icons.close,
                tooltip: removeTooltip ?? '',
                size: GlIconSize.sm,
                onPressed: onRemove,
              ),
              const SizedBox(width: GlSpace.xs),
            ],
          ],
        ),
      ),
    );
  }
}
