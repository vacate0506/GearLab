import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../l10n/generated/app_localizations.dart';

/// Pointer, touch, and keyboard reorder callbacks wired from
/// [ReorderableFieldList] into each [ReorderableFieldRow].
class FieldDragCallbacks {
  const FieldDragCallbacks({
    required this.onHandleDragDown,
    required this.onHandleDragStart,
    required this.onHandleDragUpdate,
    required this.onHandleDragEnd,
    required this.onHandleDragCancel,
    required this.onBodyLongPressStart,
    required this.onBodyLongPressMoveUpdate,
    required this.onBodyLongPressEnd,
    required this.onBodyLongPressCancel,
    this.onKeyboardMoveUp,
    this.onKeyboardMoveDown,
  });

  final GestureDragDownCallback onHandleDragDown;
  final GestureDragStartCallback onHandleDragStart;
  final GestureDragUpdateCallback onHandleDragUpdate;
  final GestureDragEndCallback onHandleDragEnd;
  final GestureDragCancelCallback onHandleDragCancel;
  final GestureLongPressStartCallback onBodyLongPressStart;
  final GestureLongPressMoveUpdateCallback onBodyLongPressMoveUpdate;
  final GestureLongPressEndCallback onBodyLongPressEnd;
  final VoidCallback onBodyLongPressCancel;
  final VoidCallback? onKeyboardMoveUp;
  final VoidCallback? onKeyboardMoveDown;
}

typedef ReorderableFieldItemBuilder = Widget Function(
  BuildContext context,
  int index, {
  required FieldDragCallbacks drag,
  required bool isDragging,
});

/// Direct, zero-conflict vertical drag-reorder container shared by Camera and
/// Watermark field lists across both desktop pointer and Android touch layouts.
///
/// Avoids nested [ReorderableListView] gesture-arena conflicts with outer
/// inspector [ListView] / bottom-sheet [SingleChildScrollView] scrollables,
/// tracks pointer positions relative to the stack so collapsing inline editors
/// above the dragged row never shifts the lifted card off-cursor, and supports
/// keyboard `ArrowUp`/`ArrowDown` reordering on focused desktop drag handles.
class ReorderableFieldList extends StatefulWidget {
  const ReorderableFieldList({
    super.key,
    required this.itemCount,
    required this.onReorder,
    required this.itemBuilder,
    this.onDragStarted,
  });

  final int itemCount;
  final void Function(int oldIndex, int newIndex) onReorder;
  final ReorderableFieldItemBuilder itemBuilder;

  /// Optional callback invoked when a drag begins (for example, to collapse an
  /// open desktop inline text editor before rows reorder).
  final VoidCallback? onDragStarted;

  @override
  State<ReorderableFieldList> createState() => _ReorderableFieldListState();
}

class _ReorderableFieldListState extends State<ReorderableFieldList> {
  final GlobalKey _stackKey = GlobalKey();
  final List<GlobalKey> _rowKeys = <GlobalKey>[];
  int? _draggingIndex;
  int? _targetIndex;
  double? _pendingGrabOffsetInRow;
  double _grabOffsetInRow = 0;
  double _dragDy = 0;
  double _draggedHeight = GlSize.fieldRow;
  List<double> _rowHeights = const <double>[];
  List<double> _rowTops = const <double>[];

  @override
  void didUpdateWidget(covariant ReorderableFieldList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_draggingIndex != null && _draggingIndex! >= widget.itemCount) {
      _draggingIndex = null;
      _targetIndex = null;
      _pendingGrabOffsetInRow = null;
      _dragDy = 0;
    }
  }

  void _syncRowKeys() {
    while (_rowKeys.length < widget.itemCount) {
      _rowKeys.add(GlobalKey());
    }
    if (_rowKeys.length > widget.itemCount) {
      _rowKeys.removeRange(widget.itemCount, _rowKeys.length);
    }
  }

  double _defaultRowHeight() =>
      context.density.touch ? GlSize.fieldRowTouch : GlSize.fieldRow;

  void _measureAllRows() {
    final double fallback = _defaultRowHeight();
    final List<double> heights = <double>[];
    final List<double> tops = <double>[];
    double y = 0;
    for (int i = 0; i < widget.itemCount; i++) {
      double h = fallback;
      if (i < _rowKeys.length) {
        final RenderObject? ro = _rowKeys[i].currentContext?.findRenderObject();
        if (ro is RenderBox && ro.hasSize && ro.size.height > 16) {
          h = ro.size.height;
        }
      }
      tops.add(y);
      heights.add(h);
      y += h;
    }
    _rowHeights = heights;
    _rowTops = tops;
  }

  double? _stackLocalY(Offset globalPosition) {
    final RenderObject? ro = _stackKey.currentContext?.findRenderObject();
    if (ro is RenderBox && ro.hasSize) {
      return ro.globalToLocal(globalPosition).dy;
    }
    return null;
  }

  double _grabOffsetForRow(int index, Offset globalPosition) {
    if (index >= 0 && index < _rowKeys.length) {
      final RenderObject? ro = _rowKeys[index].currentContext
          ?.findRenderObject();
      if (ro is RenderBox && ro.hasSize && ro.size.height > 16) {
        return ro
            .globalToLocal(globalPosition)
            .dy
            .clamp(0.0, ro.size.height)
            .toDouble();
      }
    }
    return _defaultRowHeight() * 0.5;
  }

  double _clampDy(int originIndex, double rawDy) {
    if (_rowHeights.isEmpty || originIndex >= _rowTops.length) return 0;
    final double totalHeight = _rowTops.last + _rowHeights.last;
    final double originTop = _rowTops[originIndex];
    final double draggedH = _rowHeights[originIndex];
    final double minDy = -originTop;
    final double maxDy = totalHeight - draggedH - originTop;
    if (maxDy <= minDy) return 0;
    return rawDy.clamp(minDy, maxDy).toDouble();
  }

  int _computeTargetIndex(int originIndex, double clampedDy) {
    if (_rowHeights.isEmpty || originIndex >= _rowTops.length) {
      return originIndex;
    }
    final double draggedTop = _rowTops[originIndex] + clampedDy;
    final double draggedBottom = draggedTop + _rowHeights[originIndex];
    int target = originIndex;
    if (clampedDy > 0) {
      for (int i = originIndex + 1; i < widget.itemCount; i++) {
        final double slotMid = _rowTops[i] + _rowHeights[i] * 0.5;
        if (draggedBottom >= slotMid) {
          target = i;
        } else {
          break;
        }
      }
    } else if (clampedDy < 0) {
      for (int i = originIndex - 1; i >= 0; i--) {
        final double slotMid = _rowTops[i] + _rowHeights[i] * 0.5;
        if (draggedTop <= slotMid) {
          target = i;
        } else {
          break;
        }
      }
    }
    return target.clamp(0, widget.itemCount - 1).toInt();
  }

  void _beginDrag(int index, Offset globalPosition) {
    if (index < 0 || index >= widget.itemCount) return;
    widget.onDragStarted?.call();
    _measureAllRows();
    final double grabOffset =
        _pendingGrabOffsetInRow ?? _grabOffsetForRow(index, globalPosition);
    _pendingGrabOffsetInRow = null;
    final double? localY = _stackLocalY(globalPosition);
    final double originTop = index < _rowTops.length ? _rowTops[index] : 0;
    final double rawDy = localY == null
        ? 0.0
        : (localY - grabOffset) - originTop;
    final double clamped = _clampDy(index, rawDy);
    final int initialTarget = _computeTargetIndex(index, clamped);
    if (context.density.touch) {
      HapticFeedback.lightImpact();
    }
    setState(() {
      _draggingIndex = index;
      _targetIndex = initialTarget;
      _grabOffsetInRow = grabOffset;
      _draggedHeight = index < _rowHeights.length
          ? _rowHeights[index]
          : _defaultRowHeight();
      _dragDy = clamped;
    });
  }

  void _updateDrag(Offset globalPosition) {
    final int? origin = _draggingIndex;
    if (origin == null || origin >= widget.itemCount) return;
    _measureAllRows();
    final double? localY = _stackLocalY(globalPosition);
    if (localY == null || origin >= _rowTops.length) return;
    final double rawDy = (localY - _grabOffsetInRow) - _rowTops[origin];
    final double clamped = _clampDy(origin, rawDy);
    final int nextTarget = _computeTargetIndex(origin, clamped);
    if (nextTarget != _targetIndex && context.density.touch) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _draggedHeight = origin < _rowHeights.length
          ? _rowHeights[origin]
          : _draggedHeight;
      _dragDy = clamped;
      _targetIndex = nextTarget;
    });
  }

  void _finishDrag({required bool commit}) {
    final int? from = _draggingIndex;
    final int? to = _targetIndex;
    _pendingGrabOffsetInRow = null;
    if (from == null) return;
    setState(() {
      _draggingIndex = null;
      _targetIndex = null;
      _dragDy = 0;
    });
    if (commit && to != null && from != to) {
      widget.onReorder(from, to);
    }
  }

  FieldDragCallbacks _callbacksFor(int index) {
    return FieldDragCallbacks(
      onHandleDragDown: (DragDownDetails d) {
        _pendingGrabOffsetInRow = _grabOffsetForRow(index, d.globalPosition);
        widget.onDragStarted?.call();
      },
      onHandleDragStart: (DragStartDetails d) {
        _beginDrag(index, d.globalPosition);
      },
      onHandleDragUpdate: (DragUpdateDetails d) {
        _updateDrag(d.globalPosition);
      },
      onHandleDragEnd: (_) => _finishDrag(commit: true),
      onHandleDragCancel: () => _finishDrag(commit: false),
      onBodyLongPressStart: (LongPressStartDetails d) {
        _pendingGrabOffsetInRow = _grabOffsetForRow(index, d.globalPosition);
        _beginDrag(index, d.globalPosition);
      },
      onBodyLongPressMoveUpdate: (LongPressMoveUpdateDetails d) {
        _updateDrag(d.globalPosition);
      },
      onBodyLongPressEnd: (_) => _finishDrag(commit: true),
      onBodyLongPressCancel: () => _finishDrag(commit: false),
      onKeyboardMoveUp: index > 0
          ? () => widget.onReorder(index, index - 1)
          : null,
      onKeyboardMoveDown: index < widget.itemCount - 1
          ? () => widget.onReorder(index, index + 1)
          : null,
    );
  }

  double _slotShiftFor(int index) {
    final int? from = _draggingIndex;
    final int? to = _targetIndex;
    if (from == null || to == null || index == from) return 0;
    if (from < to && index > from && index <= to) return -_draggedHeight;
    if (from > to && index >= to && index < from) return _draggedHeight;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    _syncRowKeys();
    final GlPalette p = context.gl;
    final Duration animDuration = context.glDuration(GlDuration.fast);
    final int? dragging = _draggingIndex;
    final double proxyTop =
        (dragging != null && dragging < _rowTops.length
            ? _rowTops[dragging]
            : (dragging ?? 0) * _draggedHeight) +
        _dragDy;

    return MouseRegion(
      cursor: dragging != null
          ? SystemMouseCursors.grabbing
          : MouseCursor.defer,
      child: Stack(
        key: _stackKey,
        clipBehavior: Clip.none,
        children: <Widget>[
          IgnorePointer(
            ignoring: dragging != null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < widget.itemCount; i++)
                  AnimatedContainer(
                    key: _rowKeys[i],
                    duration: dragging == null ? Duration.zero : animDuration,
                    curve: GlCurve.standard,
                    transform: Matrix4.translationValues(
                      0,
                      _slotShiftFor(i),
                      0,
                    ),
                    child: Opacity(
                      opacity: dragging == i ? 0.0 : 1.0,
                      child: widget.itemBuilder(
                        context,
                        i,
                        drag: _callbacksFor(i),
                        isDragging: false,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (dragging != null && dragging < widget.itemCount)
            Positioned(
              top: proxyTop,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Material(
                  color: p.raised,
                  elevation: 6,
                  shadowColor: p.shadow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(GlRadius.md),
                    side: BorderSide(color: p.accent, width: 1.2),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: widget.itemBuilder(
                    context,
                    dragging,
                    drag: _callbacksFor(dragging),
                    isDragging: true,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Compact editable and optionally drag-reorderable field row designed to live
/// inside a [GlGroupedCard] for both Camera and Watermark inspectors.
class ReorderableFieldRow extends StatelessWidget {
  const ReorderableFieldRow({
    super.key,
    required this.label,
    required this.previewText,
    required this.hasValue,
    required this.enabled,
    required this.rank,
    this.editedBadge,
    this.showDividerTop = false,
    this.drag,
    this.dragHandleTooltip,
    required this.editable,
    required this.editing,
    required this.editTooltip,
    required this.onActivateEdit,
    required this.onToggleEnabled,
    this.switchSemanticLabel,
    this.editor,
  });

  final String label;
  final String previewText;
  final bool hasValue;
  final bool enabled;
  final int rank;
  final String? editedBadge;
  final bool showDividerTop;
  final FieldDragCallbacks? drag;
  final String? dragHandleTooltip;
  final bool editable;
  final bool editing;
  final String editTooltip;
  final VoidCallback? onActivateEdit;
  final ValueChanged<bool> onToggleEnabled;
  final String? switchSemanticLabel;
  final Widget? editor;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final bool useSheet = context.useTouchSheet;
    final double minRowHeight = touch
        ? GlSize.fieldRowTouch
        : GlSize.fieldRow;
    final double handleWidth = touch
        ? context.density.tapTarget
        : GlSize.dragHandle;
    final String rowSemanticLabel = <String>[
      label,
      if (rank > 0) '#$rank',
      ?editedBadge,
      previewText,
    ].join(', ');

    final Widget rowBody = Semantics(
      button: editable,
      onTap: editable ? onActivateEdit : null,
      excludeSemantics: true,
      label: rowSemanticLabel,
      child: InkWell(
        mouseCursor: editable
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onTap: editable ? onActivateEdit : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minRowHeight),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              drag != null ? GlSpace.xxs : GlSpace.md,
              GlSpace.xs,
              GlSpace.xs,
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
                          if (editedBadge != null) ...<Widget>[
                            const SizedBox(width: GlSpace.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: GlSpace.xs,
                                vertical: GlSpace.xxs,
                              ),
                              decoration: BoxDecoration(
                                color: p.sunken,
                                borderRadius: BorderRadius.circular(
                                  GlRadius.xs,
                                ),
                              ),
                              child: Text(
                                editedBadge!,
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
                    ],
                  ),
                ),
                if (useSheet && editable) ...<Widget>[
                  const SizedBox(width: GlSpace.sm),
                  Icon(
                    Icons.edit_outlined,
                    size: 16,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (drag != null)
                _DragHandleControl(
                  drag: drag!,
                  touch: touch,
                  width: handleWidth,
                  height: minRowHeight,
                  tooltip: dragHandleTooltip,
                ),
              Expanded(
                child: drag != null && !editing
                    ? GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onLongPressStart: drag!.onBodyLongPressStart,
                        onLongPressMoveUpdate: drag!.onBodyLongPressMoveUpdate,
                        onLongPressEnd: drag!.onBodyLongPressEnd,
                        onLongPressCancel: drag!.onBodyLongPressCancel,
                        child: rowBody,
                      )
                    : rowBody,
              ),
              if (!useSheet && editable)
                Padding(
                  padding: const EdgeInsets.only(right: GlSpace.xs),
                  child: FieldMiniIconButton(
                    icon: editing ? Icons.check : Icons.edit_outlined,
                    tooltip: editTooltip,
                    active: editing,
                    onPressed: onActivateEdit,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(right: GlSpace.sm),
                child: GlInlineSwitch(
                  semanticLabel: switchSemanticLabel ?? label,
                  value: enabled,
                  onChanged: onToggleEnabled,
                ),
              ),
            ],
          ),
          if (editor != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                GlSpace.md,
                0,
                GlSpace.md,
                GlSpace.sm,
              ),
              child: editor!,
            ),
        ],
      ),
    );
  }
}

class _DragHandleControl extends StatefulWidget {
  const _DragHandleControl({
    required this.drag,
    required this.touch,
    required this.width,
    required this.height,
    this.tooltip,
  });

  final FieldDragCallbacks drag;
  final bool touch;
  final double width;
  final double height;
  final String? tooltip;

  @override
  State<_DragHandleControl> createState() => _DragHandleControlState();
}

class _DragHandleControlState extends State<_DragHandleControl> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final Widget glyph = SizedBox(
      width: widget.width,
      height: widget.height,
      child: Center(
        child: DecoratedBox(
          decoration: _focused
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(GlRadius.xs),
                  border: Border.all(color: p.focus, width: 1.5),
                )
              : const BoxDecoration(),
          child: Padding(
            padding: const EdgeInsets.all(GlSpace.xxs),
            child: Icon(
              Icons.drag_indicator,
              size: widget.touch ? 20 : 16,
              color: _focused
                  ? p.accent
                  : (widget.touch ? p.ink3 : p.lineStrong),
            ),
          ),
        ),
      ),
    );

    final Widget gesture = MouseRegion(
      cursor: SystemMouseCursors.grab,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragDown: widget.drag.onHandleDragDown,
        onVerticalDragStart: widget.drag.onHandleDragStart,
        onVerticalDragUpdate: widget.drag.onHandleDragUpdate,
        onVerticalDragEnd: widget.drag.onHandleDragEnd,
        onVerticalDragCancel: widget.drag.onHandleDragCancel,
        child: glyph,
      ),
    );

    // On touch layouts, TalkBack users reorder via FieldQuickEditSheet's
    // explicit Move Up / Move Down buttons rather than an unactivatable grip.
    if (widget.touch) {
      return ExcludeSemantics(child: gesture);
    }

    final String? tooltipText = widget.tooltip == null
        ? null
        : '${widget.tooltip!} (↑ / ↓)';

    final Widget focusable = Focus(
      onFocusChange: (bool focused) {
        if (_focused != focused) setState(() => _focused = focused);
      },
      onKeyEvent: (FocusNode node, KeyEvent event) {
        if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
          return KeyEventResult.ignored;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowUp &&
            widget.drag.onKeyboardMoveUp != null) {
          widget.drag.onKeyboardMoveUp!();
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowDown &&
            widget.drag.onKeyboardMoveDown != null) {
          widget.drag.onKeyboardMoveDown!();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Semantics(
        label: tooltipText,
        child: gesture,
      ),
    );

    return tooltipText != null
        ? Tooltip(message: tooltipText, child: focusable)
        : focusable;
  }
}

/// Compact 24×24 pointer action button for desktop field row edit / restore.
class FieldMiniIconButton extends StatelessWidget {
  const FieldMiniIconButton({
    super.key,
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
    final bool enabled = onPressed != null;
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
              width: GlSize.miniAction,
              height: GlSize.miniAction,
              child: Icon(
                icon,
                size: 13,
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

/// Keyboard-docked bottom quick-edit sheet shared by Camera and Watermark
/// touch layouts, supporting live editing, optional order adjustment, and EXIF
/// reset.
class FieldQuickEditSheet extends StatefulWidget {
  const FieldQuickEditSheet({
    super.key,
    required this.listenable,
    required this.fieldLabel,
    required this.fieldHint,
    required this.initialValue,
    required this.onChanged,
    required this.isOverridden,
    required this.noteBuilder,
    this.maxLength = 120,
    this.showReorderControls = false,
    this.canMoveUp,
    this.canMoveDown,
    this.onMoveUp,
    this.onMoveDown,
    this.onRestoreExif,
  });

  final Listenable listenable;
  final String fieldLabel;
  final String fieldHint;
  final String initialValue;
  final int maxLength;
  final ValueChanged<String> onChanged;
  final bool Function() isOverridden;
  final String Function(AppLocalizations l10n) noteBuilder;
  final bool showReorderControls;
  final bool Function()? canMoveUp;
  final bool Function()? canMoveDown;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final String Function()? onRestoreExif;

  static Future<void> show(
    BuildContext context, {
    required Listenable listenable,
    required String fieldLabel,
    required String fieldHint,
    required String initialValue,
    required ValueChanged<String> onChanged,
    required bool Function() isOverridden,
    required String Function(AppLocalizations l10n) noteBuilder,
    int maxLength = 120,
    bool showReorderControls = false,
    bool Function()? canMoveUp,
    bool Function()? canMoveDown,
    VoidCallback? onMoveUp,
    VoidCallback? onMoveDown,
    String Function()? onRestoreExif,
  }) {
    final GlPalette p = context.gl;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      barrierColor: p.scrim.withValues(alpha: 0.34),
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(GlRadius.xl),
        ),
        side: BorderSide(color: p.line),
      ),
      builder: (BuildContext _) => FieldQuickEditSheet(
        listenable: listenable,
        fieldLabel: fieldLabel,
        fieldHint: fieldHint,
        initialValue: initialValue,
        maxLength: maxLength,
        onChanged: onChanged,
        isOverridden: isOverridden,
        noteBuilder: noteBuilder,
        showReorderControls: showReorderControls,
        canMoveUp: canMoveUp,
        canMoveDown: canMoveDown,
        onMoveUp: onMoveUp,
        onMoveDown: onMoveDown,
        onRestoreExif: onRestoreExif,
      ),
    );
  }

  @override
  State<FieldQuickEditSheet> createState() => _FieldQuickEditSheetState();
}

class _FieldQuickEditSheetState extends State<FieldQuickEditSheet> {
  late final TextEditingController _textController;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialValue);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focusNode.requestFocus();
      _textController.selection = TextSelection.collapsed(
        offset: _textController.text.length,
      );
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _applyText(String value) {
    widget.onChanged(value);
    setState(() {});
  }

  void _restore() {
    final String Function()? handler = widget.onRestoreExif;
    if (handler == null) return;
    final String restored = handler();
    _textController.value = TextEditingValue(
      text: restored,
      selection: TextSelection.collapsed(offset: restored.length),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final EdgeInsets viewInsets = MediaQuery.viewInsetsOf(context);
    final EdgeInsets pad = MediaQuery.paddingOf(context);

    return AnimatedBuilder(
      animation: widget.listenable,
      builder: (BuildContext context, Widget? _) {
        final bool overridden = widget.isOverridden();
        final bool canUp = widget.showReorderControls &&
            (widget.canMoveUp?.call() ?? false);
        final bool canDown = widget.showReorderControls &&
            (widget.canMoveDown?.call() ?? false);
        final String noteText = widget.noteBuilder(l10n);

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            GlSpace.lg + pad.left,
            0,
            GlSpace.lg + pad.right,
            viewInsets.bottom + pad.bottom + GlSpace.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const GlSheetHandle(),
              const SizedBox(height: GlSpace.xs),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.watermarkEditTitle(widget.fieldLabel),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.section.copyWith(color: p.ink),
                    ),
                  ),
                  const SizedBox(width: GlSpace.sm),
                  GlButton(
                    label: l10n.done,
                    variant: GlButtonVariant.primary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: GlSpace.md),
              Row(
                children: <Widget>[
                  Expanded(
                    child: GlTextField(
                      controller: _textController,
                      focusNode: _focusNode,
                      hint: widget.fieldHint,
                      semanticLabel: widget.fieldLabel,
                      maxLength: widget.maxLength,
                      textInputAction: TextInputAction.done,
                      onChanged: _applyText,
                      onSubmitted: (_) => Navigator.of(context).pop(),
                    ),
                  ),
                  if (_textController.text.isNotEmpty) ...<Widget>[
                    const SizedBox(width: GlSpace.xs),
                    GlIconButton(
                      icon: Icons.close,
                      tooltip: l10n.watermarkClearText,
                      size: 18,
                      onPressed: () {
                        _textController.clear();
                        _applyText('');
                        _focusNode.requestFocus();
                      },
                    ),
                  ],
                ],
              ),
              if (widget.showReorderControls ||
                  (overridden && widget.onRestoreExif != null)) ...<Widget>[
                const SizedBox(height: GlSpace.sm),
                Wrap(
                  spacing: GlSpace.xs,
                  runSpacing: GlSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    if (widget.showReorderControls) ...<Widget>[
                      GlIconButton(
                        icon: Icons.arrow_upward,
                        tooltip: l10n.watermarkMoveUp,
                        size: 18,
                        onPressed: canUp ? widget.onMoveUp : null,
                      ),
                      GlIconButton(
                        icon: Icons.arrow_downward,
                        tooltip: l10n.watermarkMoveDown,
                        size: 18,
                        onPressed: canDown ? widget.onMoveDown : null,
                      ),
                    ],
                    if (overridden && widget.onRestoreExif != null)
                      GlCompactPill(
                        label: l10n.watermarkResetExif,
                        outlined: true,
                        onTap: _restore,
                      ),
                  ],
                ),
              ],
              if (noteText.isNotEmpty) ...<Widget>[
                const SizedBox(height: GlSpace.sm),
                Text(
                  noteText,
                  style: GlType.caption.copyWith(color: p.ink3),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
