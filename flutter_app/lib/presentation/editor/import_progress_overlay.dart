import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'editor_controller.dart';

/// Full-viewport darkroom import progress overlay mirroring
/// [ExportProgressDialog]'s quiet layout grammar:
/// - Left 40x40 Contact-Sheet stacked thumbnail (with live dot for motion photos)
/// - Two-line title/subtitle + 3px hairline accent progress rail
/// - Footer row: tabular count on the left, secondary Cancel button on the right
///
/// Includes anti-flicker hysteresis (suppresses flashes for <120ms imports and
/// keeps the card visible for at least 280ms once shown).
class ImportProgressOverlay extends StatefulWidget {
  const ImportProgressOverlay({
    super.key,
    required this.progressListenable,
    required this.onCancel,
    this.showDelay = const Duration(milliseconds: 120),
    this.minVisibleDuration = const Duration(milliseconds: 280),
  });

  final ValueListenable<ImportProgress?> progressListenable;
  final VoidCallback onCancel;
  final Duration showDelay;
  final Duration minVisibleDuration;

  @override
  State<ImportProgressOverlay> createState() => _ImportProgressOverlayState();
}

class _ImportProgressOverlayState extends State<ImportProgressOverlay> {
  static const double _cardMaxWidth = 304;
  static const double _railHeight = 3;
  static const double _thumbStackSize = 44;
  static const double _thumbFrontSize = 40;
  static const double _thumbBackSize = 38;
  static const double _liveDotSize = 6;

  Timer? _showTimer;
  Timer? _hideTimer;
  DateTime? _shownAt;
  bool _visible = false;
  ImportProgress? _displayProgress;

  @override
  void initState() {
    super.initState();
    widget.progressListenable.addListener(_onProgressChanged);
    _onProgressChanged();
  }

  @override
  void didUpdateWidget(covariant ImportProgressOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progressListenable != widget.progressListenable) {
      oldWidget.progressListenable.removeListener(_onProgressChanged);
      widget.progressListenable.addListener(_onProgressChanged);
      _onProgressChanged();
    }
  }

  @override
  void dispose() {
    widget.progressListenable.removeListener(_onProgressChanged);
    _showTimer?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  void _onProgressChanged() {
    final ImportProgress? next = widget.progressListenable.value;
    if (next != null) {
      _hideTimer?.cancel();
      _hideTimer = null;
      _displayProgress = next;
      if (_visible) {
        if (mounted) setState(() {});
        return;
      }
      if (widget.showDelay <= Duration.zero) {
        _visible = true;
        _shownAt = DateTime.now();
        if (mounted) setState(() {});
        return;
      }
      _showTimer ??= Timer(widget.showDelay, () {
        _showTimer = null;
        if (!mounted || widget.progressListenable.value == null) return;
        setState(() {
          _visible = true;
          _shownAt = DateTime.now();
          _displayProgress = widget.progressListenable.value;
        });
      });
      return;
    }

    _showTimer?.cancel();
    _showTimer = null;
    if (!_visible) {
      _displayProgress = null;
      return;
    }
    final Duration elapsed = _shownAt == null
        ? widget.minVisibleDuration
        : DateTime.now().difference(_shownAt!);
    final Duration remaining = widget.minVisibleDuration - elapsed;
    if (remaining <= Duration.zero) {
      setState(() {
        _visible = false;
        _shownAt = null;
        _displayProgress = null;
      });
      return;
    }
    _hideTimer?.cancel();
    _hideTimer = Timer(remaining, () {
      _hideTimer = null;
      if (!mounted || widget.progressListenable.value != null) return;
      setState(() {
        _visible = false;
        _shownAt = null;
        _displayProgress = null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final ImportProgress? active = widget.progressListenable.value;
    final ImportProgress? data = active ?? _displayProgress;
    final bool interceptBack = active != null;

    if (!_visible || data == null) {
      if (!interceptBack) return const SizedBox.shrink();
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (bool didPop, Object? _) {
          if (!didPop && !active.cancelling) {
            widget.onCancel();
          }
        },
        child: const SizedBox.shrink(),
      );
    }

    final GlPalette p = context.gl;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool cancelling = data.cancelling;
    final bool reading = data.phase == ImportPhase.reading;

    final String title = cancelling
        ? l10n.importCancellingTitle
        : (reading ? l10n.importReadingTitle : l10n.importProcessingTitle);
    final String subtitle = cancelling
        ? l10n.importCancellingSubtitle
        : (reading
              ? l10n.importReadingSubtitle
              : (data.currentFile.isEmpty
                    ? l10n.importReadingSubtitle
                    : l10n.importProcessingFile(data.currentFile)));
    final String countText = reading
        ? l10n.importCountTotal(data.total)
        : l10n.importProgressCount(data.done, data.total);

    final Color scrimColor = p.isLight
        ? p.scrim.withValues(alpha: 0.34)
        : p.scrim.withValues(alpha: 0.56);
    final Color railTrack = p.isLight ? p.sunken : p.line;
    final Color railFill = cancelling ? p.lineStrong : p.accent;
    final double? railValue = cancelling
        ? (data.value ?? 0.44)
        : data.value;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop && !cancelling) {
          widget.onCancel();
        }
      },
      child: AnimatedOpacity(
        duration: context.glDuration(GlDuration.fast),
        curve: GlCurve.standard,
        opacity: _visible ? 1.0 : 0.0,
        child: Stack(
            children: <Widget>[
              ModalBarrier(dismissible: false, color: scrimColor),
              SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(GlSpace.xl),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: _cardMaxWidth),
                      child: Material(
                        color: p.raised,
                        elevation: p.isLight ? 12 : 16,
                        shadowColor: p.shadow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(GlRadius.lg),
                          side: BorderSide(color: p.line),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(GlSpace.lg),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  _ContactSheetThumbStack(
                                    thumbBytes: data.previewThumb,
                                    stacked: data.total > 1,
                                    hasMotion: data.hasMotion,
                                    muted: cancelling,
                                  ),
                                  const SizedBox(width: GlSpace.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GlType.bodyStrong.copyWith(
                                            color: p.ink,
                                          ),
                                        ),
                                        const SizedBox(height: GlSpace.xxs),
                                        Text(
                                          subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GlType.caption.copyWith(
                                            color: p.ink3,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: GlSpace.md),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  GlRadius.pill,
                                ),
                                child: LinearProgressIndicator(
                                  value: railValue,
                                  minHeight: _railHeight,
                                  backgroundColor: railTrack,
                                  color: railFill,
                                ),
                              ),
                              const SizedBox(height: GlSpace.md),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Semantics(
                                      liveRegion: true,
                                      label: '$title $countText',
                                      excludeSemantics: true,
                                      child: Text(
                                        countText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GlType.numeric.copyWith(
                                          color: p.ink2,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: GlSpace.md),
                                  GlButton(
                                    label: cancelling
                                        ? l10n.importCancellingAction
                                        : l10n.cancel,
                                    variant: GlButtonVariant.secondary,
                                    busy: cancelling,
                                    onPressed: cancelling
                                        ? null
                                        : widget.onCancel,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
    );
  }
}

class _ContactSheetThumbStack extends StatelessWidget {
  const _ContactSheetThumbStack({
    required this.thumbBytes,
    required this.stacked,
    required this.hasMotion,
    required this.muted,
  });

  final Uint8List? thumbBytes;
  final bool stacked;
  final bool hasMotion;
  final bool muted;

  static const ColorFilter _mutedFilter = ColorFilter.matrix(<double>[
    0.52, 0.36, 0.12, 0, 0,
    0.20, 0.68, 0.12, 0, 0,
    0.20, 0.36, 0.44, 0, 0,
    0, 0, 0, 0.78, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final Widget thumbContent = thumbBytes != null
        ? Image.memory(
            thumbBytes!,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            filterQuality: FilterQuality.low,
          )
        : Center(
            child: Icon(
              Icons.photo_library_outlined,
              size: GlIconSize.lg,
              color: p.ink3,
            ),
          );

    final Widget front = Container(
      width: _ImportProgressOverlayState._thumbFrontSize,
      height: _ImportProgressOverlayState._thumbFrontSize,
      decoration: BoxDecoration(
        color: p.sunken,
        borderRadius: BorderRadius.circular(GlRadius.sm),
        border: Border.all(color: p.line),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(GlRadius.sm - 1),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            muted
                ? ColorFiltered(colorFilter: _mutedFilter, child: thumbContent)
                : thumbContent,
            if (hasMotion && !muted)
              Positioned(
                left: GlSpace.xs,
                bottom: GlSpace.xs,
                child: Container(
                  width: _ImportProgressOverlayState._liveDotSize,
                  height: _ImportProgressOverlayState._liveDotSize,
                  decoration: BoxDecoration(
                    color: p.accent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: p.scrim,
                      width: 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return SizedBox(
      width: _ImportProgressOverlayState._thumbStackSize,
      height: _ImportProgressOverlayState._thumbStackSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          if (stacked)
            Positioned(
              top: 0,
              left: GlSpace.xs,
              child: Container(
                width: _ImportProgressOverlayState._thumbBackSize,
                height: _ImportProgressOverlayState._thumbBackSize,
                decoration: BoxDecoration(
                  color: p.sunken,
                  borderRadius: BorderRadius.circular(GlRadius.sm),
                  border: Border.all(color: p.line),
                ),
              ),
            ),
          Positioned(
            left: stacked ? 0 : GlSpace.xxs,
            bottom: stacked ? 0 : GlSpace.xxs,
            child: front,
          ),
        ],
      ),
    );
  }
}
