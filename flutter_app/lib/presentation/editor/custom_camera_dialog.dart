import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../l10n/generated/app_localizations.dart';
import 'editor_controller.dart';

/// Opens the custom camera template creator or editor.
///
/// Desktop presents a centered `GlDialogFrame`; compact/touch viewports open a
/// keyboard-aware native modal bottom sheet.
Future<CustomCameraTemplate?> showCustomCameraDialog(
  BuildContext context,
  GearLabController controller, {
  CustomCameraTemplate? existing,
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  if (context.useTouchSheet) {
    return showModalBottomSheet<CustomCameraTemplate?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) => _CustomCameraEditor(
        controller: controller,
        existing: existing,
        asBottomSheet: true,
      ),
    );
  }
  return showDialog<CustomCameraTemplate?>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) => _CustomCameraEditor(
      controller: controller,
      existing: existing,
      asBottomSheet: false,
    ),
  );
}

class _CustomCameraEditor extends StatefulWidget {
  const _CustomCameraEditor({
    required this.controller,
    required this.asBottomSheet,
    this.existing,
  });

  final GearLabController controller;
  final CustomCameraTemplate? existing;
  final bool asBottomSheet;

  @override
  State<_CustomCameraEditor> createState() => _CustomCameraEditorState();
}

class _CustomCameraEditorState extends State<_CustomCameraEditor> {
  static const Rect _defaultScreenRect = Rect.fromLTWH(0.16, 0.34, 0.50, 0.48);

  late final TextEditingController _modelCtrl;
  late final TextEditingController _brandCtrl;

  String? _pickedSourcePath;
  String? _previewFilePath;
  Uint8List? _cutoutPreviewBytes;
  int? _cutoutWidth;
  int? _cutoutHeight;
  bool _previewingCutout = false;
  int _cutoutReqSeq = 0;
  double _imageAspect = 1.5;
  int? _imageWidth;
  int? _imageHeight;
  bool _hasTransparency = true;
  bool _removeWhiteBg = false;
  bool _hasScreen = true;
  late final ValueNotifier<Rect> _screenRectNotifier;
  late final Rect _initialScreenRect;
  String? _errorText;
  bool _saving = false;
  bool _confirmingDelete = false;
  bool _confirmingDiscard = false;

  @override
  void initState() {
    super.initState();
    final CustomCameraTemplate? existing = widget.existing;
    _modelCtrl = TextEditingController(text: existing?.model ?? '');
    _brandCtrl = TextEditingController(text: existing?.brand ?? '');
    final Rect initialRect = (existing != null && existing.hasScreen)
        ? _normalizeScreenRect(existing.screen)
        : _defaultScreenRect;
    _initialScreenRect = initialRect;
    _screenRectNotifier = ValueNotifier<Rect>(initialRect);
    if (existing != null) {
      _previewFilePath = existing.filePath;
      _imageAspect = existing.aspect;
      _hasScreen = existing.hasScreen;
      _probeExistingFile(existing.filePath);
    }
  }

  bool get _isDirty {
    final CustomCameraTemplate? existing = widget.existing;
    if (existing == null) {
      return _pickedSourcePath != null ||
          _modelCtrl.text.trim().isNotEmpty ||
          _brandCtrl.text.trim().isNotEmpty ||
          !_hasScreen ||
          _screenRectNotifier.value != _initialScreenRect;
    }
    return _pickedSourcePath != null ||
        _modelCtrl.text.trim() != existing.model ||
        _brandCtrl.text.trim() != existing.brand ||
        _hasScreen != existing.hasScreen ||
        (_hasScreen && _screenRectNotifier.value != _initialScreenRect);
  }

  void _requestClose() {
    if (_saving || ModalRoute.of(context)?.isCurrent != true) return;
    if (_confirmingDelete) {
      setState(() => _confirmingDelete = false);
      return;
    }
    if (_confirmingDiscard) {
      setState(() => _confirmingDiscard = false);
      return;
    }
    if (!_isDirty) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _confirmingDiscard = true);
  }

  static Rect _normalizeScreenRect(Rect rect) {
    const double minFrac = _CustomCameraPreviewStageState._minFrac;
    final double w = rect.width.clamp(minFrac, 1.0);
    final double h = rect.height.clamp(minFrac, 1.0);
    final double l = rect.left.clamp(0.0, 1.0 - w);
    final double t = rect.top.clamp(0.0, 1.0 - h);
    return Rect.fromLTWH(l, t, w, h);
  }

  Future<void> _probeExistingFile(String path) async {
    final ({
      int width,
      int height,
      bool hasTransparency,
      bool hasWhiteCorners,
    })?
    info = await widget.controller.probeCustomCameraImage(path);
    if (!mounted || info == null || _pickedSourcePath != null) return;
    setState(() {
      _imageWidth = info.width;
      _imageHeight = info.height;
      _imageAspect = info.width / math.max(1, info.height);
      _hasTransparency = info.hasTransparency;
    });
  }

  @override
  void dispose() {
    _cutoutReqSeq++;
    _screenRectNotifier.dispose();
    _modelCtrl.dispose();
    _brandCtrl.dispose();
    super.dispose();
  }

  double get _effectiveAspect =>
      (_removeWhiteBg &&
          _cutoutPreviewBytes != null &&
          _cutoutWidth != null &&
          _cutoutHeight != null)
      ? (_cutoutWidth! / math.max(1, _cutoutHeight!))
      : _imageAspect;

  Future<void> _requestCutoutPreview(String path) async {
    final int seq = ++_cutoutReqSeq;
    setState(() => _previewingCutout = true);
    final ({Uint8List pngBytes, int width, int height, Rect cropRect})? result =
        await widget.controller.previewCustomCameraCutout(path);
    if (!mounted || seq != _cutoutReqSeq) return;
    setState(() {
      _previewingCutout = false;
      if (result != null) {
        _cutoutPreviewBytes = result.pngBytes;
        _cutoutWidth = result.width;
        _cutoutHeight = result.height;
      }
    });
  }

  void _setRemoveWhiteBg(bool enabled) {
    setState(() => _removeWhiteBg = enabled);
    if (!enabled) {
      _cutoutReqSeq++;
      if (_previewingCutout) {
        setState(() => _previewingCutout = false);
      }
      return;
    }
    final String? src = _pickedSourcePath;
    if (src != null && _cutoutPreviewBytes == null) {
      unawaited(_requestCutoutPreview(src));
    }
  }

  Future<void> _pickImage(AppLocalizations l10n) async {
    final List<String> paths = await widget.controller.platform.pickImagePaths(
      dialogTitle: l10n.customCameraPickImage,
    );
    if (paths.isEmpty || !mounted) return;
    final String path = paths.first;
    final ({
      int width,
      int height,
      bool hasTransparency,
      bool hasWhiteCorners,
    })?
    info = await widget.controller.probeCustomCameraImage(path);
    if (!mounted) return;
    if (info == null) {
      setState(() => _errorText = l10n.customCameraInvalidImage);
      return;
    }
    _cutoutReqSeq++;
    setState(() {
      _errorText = null;
      _pickedSourcePath = path;
      _previewFilePath = path;
      _cutoutPreviewBytes = null;
      _cutoutWidth = null;
      _cutoutHeight = null;
      _previewingCutout = false;
      _imageWidth = info.width;
      _imageHeight = info.height;
      _imageAspect = info.width / math.max(1, info.height);
      _hasTransparency = info.hasTransparency;
      _removeWhiteBg = info.hasWhiteCorners;
      if (_modelCtrl.text.trim().isEmpty) {
        final String base = p
            .basenameWithoutExtension(path)
            .replaceAll(RegExp(r'[_-]+'), ' ')
            .trim();
        if (base.isNotEmpty) {
          _modelCtrl.text = base.length > 36 ? base.substring(0, 36) : base;
        }
      }
    });
    if (info.hasWhiteCorners) {
      unawaited(_requestCutoutPreview(path));
    }
  }

  void _snapScreenAspect(double targetRatio) {
    // Convert desired real-world screen ratio (w/h in pixels) into normalized
    // coordinates on the active camera preview of aspect `_effectiveAspect`.
    final double normRatio = targetRatio / math.max(0.1, _effectiveAspect);
    final Rect current = _screenRectNotifier.value;
    final Offset center = current.center;
    double w = current.width.clamp(0.16, 0.80);
    double h = w / normRatio;
    if (h > 0.80) {
      h = 0.80;
      w = h * normRatio;
    }
    if (w > 0.86) {
      w = 0.86;
      h = w / normRatio;
    }
    w = w.clamp(0.10, 0.92);
    h = h.clamp(0.10, 0.92);
    final double l = (center.dx - w / 2).clamp(0.02, 0.98 - w);
    final double t = (center.dy - h / 2).clamp(0.02, 0.98 - h);
    _screenRectNotifier.value = Rect.fromLTWH(l, t, w, h);
  }

  Future<void> _save(AppLocalizations l10n) async {
    if (_saving || _previewingCutout) return;
    final String model = _modelCtrl.text.trim();
    if (model.isEmpty || _previewFilePath == null) return;
    setState(() {
      _saving = true;
      _errorText = null;
    });
    final ({Uint8List pngBytes, int width, int height})? preCutout =
        (_removeWhiteBg &&
            _cutoutPreviewBytes != null &&
            _cutoutWidth != null &&
            _cutoutHeight != null)
        ? (
            pngBytes: _cutoutPreviewBytes!,
            width: _cutoutWidth!,
            height: _cutoutHeight!,
          )
        : null;
    final CustomCameraTemplate? saved = await widget.controller.saveCustomCamera(
      existing: widget.existing,
      sourceImagePath: _pickedSourcePath,
      removeWhiteBackground: _removeWhiteBg,
      preProcessedCutout: preCutout,
      brand: _brandCtrl.text.trim(),
      model: model,
      screen: _hasScreen ? _screenRectNotifier.value : Rect.zero,
    );
    if (!mounted) return;
    if (saved == null) {
      setState(() {
        _saving = false;
        _errorText = l10n.customCameraInvalidImage;
      });
      return;
    }
    Navigator.of(context).pop(saved);
  }

  void _deleteExisting() {
    final CustomCameraTemplate? existing = widget.existing;
    if (existing == null) return;
    widget.controller.removeCustomCamera(existing.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool canSave =
        !_saving &&
        !_previewingCutout &&
        _previewFilePath != null &&
        _modelCtrl.text.trim().isNotEmpty;
    final ui.Image? samplePhoto =
        widget.controller.selectedPhoto?.previewThumbnail;
    final bool touch = context.density.touch;
    final String dragHint = touch
        ? l10n.customCameraScreenDragHint
        : l10n.customCameraScreenDragHintDesktop;
    final String? saveBlockedReason = _saving || _previewingCutout || canSave
        ? null
        : (_previewFilePath == null
              ? l10n.customCameraNeedImage
              : l10n.customCameraNeedModel);

    final Widget specCard = Container(
      padding: const EdgeInsets.all(GlSpace.md),
      decoration: BoxDecoration(
        color: p.sunken,
        borderRadius: BorderRadius.circular(GlRadius.md),
        border: Border.all(color: p.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.info_outline, size: GlIconSize.md, color: p.ink2),
          const SizedBox(width: GlSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.customCameraSpecTitle,
                  style: GlType.label.copyWith(color: p.ink),
                ),
                const SizedBox(height: GlSpace.xxs),
                Text(
                  l10n.customCameraSpecBody,
                  style: GlType.caption.copyWith(color: p.ink2),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final Widget imagePickerRow = Wrap(
      spacing: GlSpace.sm,
      runSpacing: GlSpace.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        GlButton(
          label: _previewFilePath == null
              ? l10n.customCameraPickImage
              : l10n.customCameraReplaceImage,
          icon: Icons.upload_outlined,
          variant: _previewFilePath == null
              ? GlButtonVariant.primary
              : GlButtonVariant.secondary,
          onPressed: _saving ? null : () => _pickImage(l10n),
        ),
        if (_imageWidth != null && _imageHeight != null)
          Text(
            l10n.customCameraImageInfo(
              _imageWidth!,
              _imageHeight!,
              _hasTransparency
                  ? l10n.customCameraAlphaTransparent
                  : l10n.customCameraAlphaOpaque,
            ),
            style: GlType.numeric.copyWith(color: p.ink3),
          ),
      ],
    );

    final Widget metaFields = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final Widget modelField = GlField(
          label: l10n.customCameraModelLabel,
          child: GlTextField(
            controller: _modelCtrl,
            hint: l10n.customCameraModelHint,
            semanticLabel: l10n.customCameraModelLabel,
            maxLength: 48,
            onChanged: (_) => setState(() {}),
          ),
        );
        final Widget brandField = GlField(
          label: l10n.customCameraBrandLabel,
          child: GlTextField(
            controller: _brandCtrl,
            hint: l10n.customCameraBrandHint,
            semanticLabel: l10n.customCameraBrandLabel,
            maxLength: 32,
          ),
        );
        if (context.isLargeTextScale ||
            box.maxWidth < GlBreakpoint.mobileExportIconOnly) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              modelField,
              const SizedBox(height: GlSpace.sm),
              brandField,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(flex: 3, child: modelField),
            const SizedBox(width: GlSpace.sm),
            Expanded(flex: 2, child: brandField),
          ],
        );
      },
    );

    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        specCard,
        const SizedBox(height: GlSpace.md),
        imagePickerRow,
        if (_errorText != null) ...<Widget>[
          const SizedBox(height: GlSpace.xs),
          Semantics(
            liveRegion: true,
            child: Text(
              _errorText!,
              style: GlType.caption.copyWith(color: p.danger),
            ),
          ),
        ],
        if (_pickedSourcePath != null && !_hasTransparency) ...<Widget>[
          const SizedBox(height: GlSpace.sm),
          GlSwitchRow(
            label: l10n.customCameraRemoveWhiteBg,
            supporting: l10n.customCameraRemoveWhiteBgHint,
            value: _removeWhiteBg,
            onChanged: _setRemoveWhiteBg,
          ),
        ],
        const SizedBox(height: GlSpace.md),
        metaFields,
        const SizedBox(height: GlSpace.md),
        GlSwitchRow(
          label: l10n.customCameraHasScreen,
          supporting: l10n.customCameraHasScreenHint,
          value: _hasScreen,
          onChanged: (bool v) => setState(() => _hasScreen = v),
        ),
        if (_previewFilePath != null) ...<Widget>[
          const SizedBox(height: GlSpace.sm),
          _CustomCameraPreviewStage(
            filePath: _previewFilePath!,
            sourceWidth: _imageWidth,
            sourceHeight: _imageHeight,
            memoryPreviewBytes: _removeWhiteBg ? _cutoutPreviewBytes : null,
            showCheckerboard:
                _hasTransparency ||
                (_removeWhiteBg && _cutoutPreviewBytes != null),
            previewingCutout: _previewingCutout,
            imageAspect: _effectiveAspect,
            hasScreen: _hasScreen,
            screenRectNotifier: _screenRectNotifier,
            samplePhoto: samplePhoto,
            semanticLabel: dragHint,
            zoomInLabel: l10n.customCameraZoomIn,
            zoomResetLabel: l10n.customCameraZoomReset,
            cutoutPreviewingLabel: l10n.customCameraCutoutPreviewing,
          ),
          if (_hasScreen) ...<Widget>[
            const SizedBox(height: GlSpace.xs),
            ExcludeSemantics(
              child: Text(
                dragHint,
                style: GlType.captionSmall.copyWith(color: p.ink3),
              ),
            ),
            const SizedBox(height: GlSpace.sm),
            Wrap(
              spacing: touch ? GlSpace.sm : GlSpace.xs,
              runSpacing: GlSpace.xs,
              children: <Widget>[
                GlCompactPill(
                  label: '3:2',
                  onTap: () => _snapScreenAspect(3.0 / 2.0),
                ),
                GlCompactPill(
                  label: '4:3',
                  onTap: () => _snapScreenAspect(4.0 / 3.0),
                ),
                GlCompactPill(
                  label: '16:9',
                  onTap: () => _snapScreenAspect(16.0 / 9.0),
                ),
                GlCompactPill(
                  label: '9:16',
                  onTap: () => _snapScreenAspect(9.0 / 16.0),
                ),
                GlCompactPill(
                  label: l10n.customCameraResetScreen,
                  icon: Icons.center_focus_weak,
                  outlined: true,
                  onTap: () => _screenRectNotifier.value = _defaultScreenRect,
                ),
              ],
            ),
          ],
        ],
        if (saveBlockedReason != null) ...<Widget>[
          const SizedBox(height: GlSpace.sm),
          Semantics(
            liveRegion: true,
            child: Text(
              saveBlockedReason,
              style: GlType.caption.copyWith(color: p.ink3),
            ),
          ),
        ],
      ],
    );

    final List<Widget> actions = _confirmingDiscard
        ? <Widget>[
            SizedBox(
              width: double.infinity,
              child: Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(GlSpace.md),
                  decoration: BoxDecoration(
                    color: p.sunken,
                    borderRadius: BorderRadius.circular(GlRadius.md),
                    border: Border.all(color: p.lineStrong),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        l10n.customCameraDiscardConfirm,
                        style: GlType.caption.copyWith(color: p.ink),
                      ),
                      const SizedBox(height: GlSpace.sm),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: GlSpace.sm,
                        runSpacing: GlSpace.xs,
                        children: <Widget>[
                          GlButton(
                            label: l10n.customCameraKeepEditing,
                            variant: GlButtonVariant.secondary,
                            onPressed: () =>
                                setState(() => _confirmingDiscard = false),
                          ),
                          GlButton(
                            label: l10n.customCameraDiscard,
                            variant: GlButtonVariant.danger,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ]
        : _confirmingDelete && widget.existing != null
        ? <Widget>[
            SizedBox(
              width: double.infinity,
              child: Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(GlSpace.md),
                  decoration: BoxDecoration(
                    color: p.danger.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(GlRadius.md),
                    border: Border.all(color: p.danger.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        l10n.customCameraDeleteConfirm(widget.existing!.model),
                        style: GlType.caption.copyWith(color: p.ink),
                      ),
                      const SizedBox(height: GlSpace.sm),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: GlSpace.sm,
                        runSpacing: GlSpace.xs,
                        children: <Widget>[
                          GlButton(
                            label: l10n.cancel,
                            variant: GlButtonVariant.ghost,
                            onPressed: () =>
                                setState(() => _confirmingDelete = false),
                          ),
                          GlButton(
                            label: l10n.customCameraDelete,
                            variant: GlButtonVariant.danger,
                            onPressed: _deleteExisting,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ]
        : <Widget>[
            if (widget.existing != null)
              GlButton(
                label: l10n.customCameraDelete,
                icon: Icons.delete_outline,
                variant: GlButtonVariant.ghost,
                onPressed: _saving
                    ? null
                    : () => setState(() {
                        _confirmingDiscard = false;
                        _confirmingDelete = true;
                      }),
              ),
            GlButton(
              label: l10n.cancel,
              variant: GlButtonVariant.ghost,
              onPressed: _saving ? null : _requestClose,
            ),
            GlButton(
              label: l10n.customCameraSave,
              variant: GlButtonVariant.primary,
              busy: _saving,
              onPressed: canSave ? () => _save(l10n) : null,
            ),
          ];

    final String title = widget.existing == null
        ? l10n.customCameraCreateTitle
        : l10n.customCameraEditTitle;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) _requestClose();
      },
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(
            LogicalKeyboardKey.escape,
            includeRepeats: false,
          ): () {
            if (!_saving) _requestClose();
          },
        },
        child: Focus(
          autofocus: !touch,
          child: GlDialogFrame(
            title: title,
            maxWidth: 560,
            asBottomSheet: widget.asBottomSheet,
            showDragHandle: false,
            onClose: _saving ? null : _requestClose,
            actions: actions,
            child: body,
          ),
        ),
      ),
    );
  }
}

enum _CropHandle {
  none,
  move,
  panStage,
  topLeft,
  topRight,
  bottomLeft,
  bottomRight,
  left,
  right,
  top,
  bottom,
}

/// Pan recognizer that claims pointers immediately (0 px slop) when the pointer
/// lands on the crop frame / 8 handles (or anywhere inside the stage while 2×
/// zoomed for viewport panning); touches outside at 1× never enter the arena so
/// parent scroll views stay completely unobstructed.
class _CropBoxPanRecognizer extends PanGestureRecognizer {
  _CropBoxPanRecognizer({
    required this.canClaimPointer,
    super.debugOwner,
  });

  bool Function(Offset globalPosition) canClaimPointer;

  @override
  bool isPointerAllowed(PointerEvent event) {
    if (event is PointerDownEvent && !canClaimPointer(event.position)) {
      return false;
    }
    return super.isPointerAllowed(event);
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _CustomCameraPreviewStage extends StatefulWidget {
  const _CustomCameraPreviewStage({
    required this.filePath,
    this.sourceWidth,
    this.sourceHeight,
    this.memoryPreviewBytes,
    required this.showCheckerboard,
    required this.previewingCutout,
    required this.imageAspect,
    required this.hasScreen,
    required this.screenRectNotifier,
    required this.semanticLabel,
    required this.zoomInLabel,
    required this.zoomResetLabel,
    required this.cutoutPreviewingLabel,
    this.samplePhoto,
  });

  final String filePath;
  final int? sourceWidth;
  final int? sourceHeight;
  final Uint8List? memoryPreviewBytes;
  final bool showCheckerboard;
  final bool previewingCutout;
  final double imageAspect;
  final bool hasScreen;
  final ValueNotifier<Rect> screenRectNotifier;
  final String semanticLabel;
  final String zoomInLabel;
  final String zoomResetLabel;
  final String cutoutPreviewingLabel;
  final ui.Image? samplePhoto;

  @override
  State<_CustomCameraPreviewStage> createState() =>
      _CustomCameraPreviewStageState();
}

class _CustomCameraPreviewStageState extends State<_CustomCameraPreviewStage> {
  static const double _minFrac = 0.08;
  static const double _zoomScale = 2.0;

  final GlobalKey _stageKey = GlobalKey();
  final FocusNode _focusNode = FocusNode(debugLabel: 'CustomCameraCropStage');
  _CropHandle _activeHandle = _CropHandle.none;
  _CropHandle _hoverHandle = _CropHandle.none;
  bool _focused = false;
  Offset _dragStartStage = Offset.zero;
  Rect _dragStartRect = Rect.zero;
  Rect _dragImgBounds = Rect.zero;
  Offset _dragStartZoomFocus = const Offset(0.5, 0.5);
  Rect _lastImgBounds = Rect.zero;
  bool _zoomed = false;
  Offset _zoomFocus = const Offset(0.5, 0.5);

  Rect get _currentRect => widget.screenRectNotifier.value;

  @override
  void initState() {
    super.initState();
    widget.screenRectNotifier.addListener(_onExternalRectChanged);
  }

  @override
  void dispose() {
    widget.screenRectNotifier.removeListener(_onExternalRectChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _onExternalRectChanged() {
    if (_zoomed && _activeHandle == _CropHandle.none && mounted) {
      setState(() => _zoomFocus = _currentRect.center);
    }
  }

  @override
  void didUpdateWidget(covariant _CustomCameraPreviewStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.screenRectNotifier != widget.screenRectNotifier) {
      oldWidget.screenRectNotifier.removeListener(_onExternalRectChanged);
      widget.screenRectNotifier.addListener(_onExternalRectChanged);
    }
    if (oldWidget.filePath != widget.filePath ||
        oldWidget.memoryPreviewBytes != widget.memoryPreviewBytes ||
        (!widget.hasScreen && oldWidget.hasScreen)) {
      _zoomed = false;
      _activeHandle = _CropHandle.none;
      _hoverHandle = _CropHandle.none;
    }
  }

  Offset? _toStageLocal(Offset globalPosition) {
    final RenderBox? box =
        _stageKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.globalToLocal(globalPosition);
  }

  Rect _pxScreenFor(Rect imgBounds, Rect normRect) => Rect.fromLTWH(
    imgBounds.left + normRect.left * imgBounds.width,
    imgBounds.top + normRect.top * imgBounds.height,
    normRect.width * imgBounds.width,
    normRect.height * imgBounds.height,
  );

  _CropHandle _hitTest(Offset stageLocal, Rect imgBounds, bool touch) {
    if (imgBounds.width <= 1 || imgBounds.height <= 1) {
      return _CropHandle.none;
    }
    final Rect pxRect = _pxScreenFor(imgBounds, _currentRect);

    // 1. Corners first — always pick the strictly nearest corner within radius
    // so narrow/small frames never mis-hit adjacent corners or fall back to move.
    final double cornerRadius = touch ? 28.0 : 16.0;
    final List<(_CropHandle, Offset)> corners = <(_CropHandle, Offset)>[
      (_CropHandle.topLeft, pxRect.topLeft),
      (_CropHandle.topRight, pxRect.topRight),
      (_CropHandle.bottomLeft, pxRect.bottomLeft),
      (_CropHandle.bottomRight, pxRect.bottomRight),
    ];
    _CropHandle bestCorner = _CropHandle.none;
    double bestCornerDist = cornerRadius;
    for (final (_CropHandle handle, Offset pt) in corners) {
      final double d = (stageLocal - pt).distance;
      if (d <= bestCornerDist) {
        bestCornerDist = d;
        bestCorner = handle;
      }
    }
    if (bestCorner != _CropHandle.none) return bestCorner;

    // 2. Edges second — allow independent single-side alignment (Left / Right /
    // Top / Bottom) with nearest-edge arbitration.
    final double edgeBand = touch ? 22.0 : 12.0;
    final double edgePad = touch ? 8.0 : 4.0;
    _CropHandle bestEdge = _CropHandle.none;
    double bestEdgeDist = edgeBand;

    void checkEdge(_CropHandle handle, double perpDist, bool withinSpan) {
      if (withinSpan && perpDist <= bestEdgeDist) {
        bestEdgeDist = perpDist;
        bestEdge = handle;
      }
    }

    final bool inY =
        stageLocal.dy >= pxRect.top - edgePad &&
        stageLocal.dy <= pxRect.bottom + edgePad;
    final bool inX =
        stageLocal.dx >= pxRect.left - edgePad &&
        stageLocal.dx <= pxRect.right + edgePad;
    checkEdge(_CropHandle.left, (stageLocal.dx - pxRect.left).abs(), inY);
    checkEdge(_CropHandle.right, (stageLocal.dx - pxRect.right).abs(), inY);
    checkEdge(_CropHandle.top, (stageLocal.dy - pxRect.top).abs(), inX);
    checkEdge(_CropHandle.bottom, (stageLocal.dy - pxRect.bottom).abs(), inX);
    if (bestEdge != _CropHandle.none) return bestEdge;

    // 3. Interior — move whole screen frame without changing dimensions.
    if (pxRect.contains(stageLocal)) return _CropHandle.move;

    // 4. When 2× zoomed in, dragging outside the frame pans the zoomed viewport
    // so every corner of large-LCD bodies stays reachable.
    if (_zoomed) return _CropHandle.panStage;
    return _CropHandle.none;
  }

  MouseCursor _cursorFor(_CropHandle handle) => switch (handle) {
    _CropHandle.topLeft ||
    _CropHandle.bottomRight => SystemMouseCursors.resizeUpLeftDownRight,
    _CropHandle.topRight ||
    _CropHandle.bottomLeft => SystemMouseCursors.resizeUpRightDownLeft,
    _CropHandle.left || _CropHandle.right => SystemMouseCursors.resizeLeftRight,
    _CropHandle.top || _CropHandle.bottom => SystemMouseCursors.resizeUpDown,
    _CropHandle.move || _CropHandle.panStage =>
      (_activeHandle == _CropHandle.move ||
              _activeHandle == _CropHandle.panStage)
          ? SystemMouseCursors.grabbing
          : SystemMouseCursors.grab,
    _CropHandle.none => SystemMouseCursors.basic,
  };

  bool _canClaimPointer(Offset globalPosition, bool touch) {
    if (!widget.hasScreen) return false;
    final Offset? local = _toStageLocal(globalPosition);
    if (local == null) return false;
    return _hitTest(local, _lastImgBounds, touch) != _CropHandle.none;
  }

  void _beginDrag(Offset globalPosition, bool touch) {
    final Offset? local = _toStageLocal(globalPosition);
    if (local == null) return;
    final _CropHandle hit = _hitTest(local, _lastImgBounds, touch);
    if (hit == _CropHandle.none) return;
    if (!touch && !_focusNode.hasFocus) {
      _focusNode.requestFocus();
    }
    setState(() {
      _activeHandle = hit;
      _hoverHandle = hit;
    });
    _dragStartStage = local;
    _dragStartRect = _currentRect;
    _dragImgBounds = _lastImgBounds;
    _dragStartZoomFocus = _zoomFocus;
  }

  void _updateDrag(Offset globalPosition) {
    if (_activeHandle == _CropHandle.none ||
        _dragImgBounds.width <= 1 ||
        _dragImgBounds.height <= 1) {
      return;
    }
    final Offset? local = _toStageLocal(globalPosition);
    if (local == null) return;
    final double dx = (local.dx - _dragStartStage.dx) / _dragImgBounds.width;
    final double dy = (local.dy - _dragStartStage.dy) / _dragImgBounds.height;

    if (_activeHandle == _CropHandle.panStage) {
      setState(() {
        _zoomFocus = Offset(
          (_dragStartZoomFocus.dx - dx).clamp(0.0, 1.0),
          (_dragStartZoomFocus.dy - dy).clamp(0.0, 1.0),
        );
      });
      return;
    }

    final Rect s = _dragStartRect;
    double l = s.left;
    double t = s.top;
    double r = s.right;
    double b = s.bottom;

    switch (_activeHandle) {
      case _CropHandle.move:
        final double nl = (s.left + dx).clamp(0.0, math.max(0.0, 1.0 - s.width));
        final double nt = (s.top + dy).clamp(0.0, math.max(0.0, 1.0 - s.height));
        widget.screenRectNotifier.value = Rect.fromLTWH(
          nl,
          nt,
          s.width,
          s.height,
        );
        return;
      case _CropHandle.topLeft:
        l = (s.left + dx).clamp(0.0, math.max(0.0, s.right - _minFrac));
        t = (s.top + dy).clamp(0.0, math.max(0.0, s.bottom - _minFrac));
      case _CropHandle.topRight:
        r = (s.right + dx).clamp(math.min(1.0, s.left + _minFrac), 1.0);
        t = (s.top + dy).clamp(0.0, math.max(0.0, s.bottom - _minFrac));
      case _CropHandle.bottomLeft:
        l = (s.left + dx).clamp(0.0, math.max(0.0, s.right - _minFrac));
        b = (s.bottom + dy).clamp(math.min(1.0, s.top + _minFrac), 1.0);
      case _CropHandle.bottomRight:
        r = (s.right + dx).clamp(math.min(1.0, s.left + _minFrac), 1.0);
        b = (s.bottom + dy).clamp(math.min(1.0, s.top + _minFrac), 1.0);
      case _CropHandle.left:
        l = (s.left + dx).clamp(0.0, math.max(0.0, s.right - _minFrac));
      case _CropHandle.right:
        r = (s.right + dx).clamp(math.min(1.0, s.left + _minFrac), 1.0);
      case _CropHandle.top:
        t = (s.top + dy).clamp(0.0, math.max(0.0, s.bottom - _minFrac));
      case _CropHandle.bottom:
        b = (s.bottom + dy).clamp(math.min(1.0, s.top + _minFrac), 1.0);
      case _CropHandle.none:
      case _CropHandle.panStage:
        return;
    }
    widget.screenRectNotifier.value = Rect.fromLTRB(l, t, r, b);
  }

  void _endDrag() {
    if (_activeHandle != _CropHandle.none) {
      setState(() => _activeHandle = _CropHandle.none);
    }
  }

  void _nudgeRect({double dx = 0, double dy = 0, bool resize = false}) {
    if (!widget.hasScreen) return;
    final Rect s = _currentRect;
    if (resize) {
      final double nw = (s.width + dx).clamp(_minFrac, 1.0 - s.left);
      final double nh = (s.height + dy).clamp(_minFrac, 1.0 - s.top);
      widget.screenRectNotifier.value = Rect.fromLTWH(s.left, s.top, nw, nh);
      return;
    }
    final double nl = (s.left + dx).clamp(0.0, math.max(0.0, 1.0 - s.width));
    final double nt = (s.top + dy).clamp(0.0, math.max(0.0, 1.0 - s.height));
    widget.screenRectNotifier.value = Rect.fromLTWH(nl, nt, s.width, s.height);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!widget.hasScreen ||
        (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }
    final HardwareKeyboard hw = HardwareKeyboard.instance;
    final double step = hw.isShiftPressed ? 0.05 : 0.01;
    final bool resize = hw.isAltPressed;
    final LogicalKeyboardKey key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _nudgeRect(dx: -step, resize: resize);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _nudgeRect(dx: step, resize: resize);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _nudgeRect(dy: -step, resize: resize);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _nudgeRect(dy: step, resize: resize);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _toggleZoom() {
    setState(() {
      if (_zoomed) {
        _zoomed = false;
      } else {
        _zoomed = true;
        _zoomFocus = _currentRect.center;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final bool dragging =
        _activeHandle != _CropHandle.none &&
        _activeHandle != _CropHandle.panStage;
    final double stageHeight = math.min(
      touch ? 260.0 : 300.0,
      math.max(180.0, MediaQuery.sizeOf(context).height * 0.42),
    );
    final int maxEdgeCap =
        (960 * MediaQuery.devicePixelRatioOf(context)).round().clamp(960, 1920);
    int? fileCacheWidth;
    int? fileCacheHeight;
    final int? srcW = widget.sourceWidth;
    final int? srcH = widget.sourceHeight;
    if (srcW != null && srcH != null) {
      if (srcW >= srcH && srcW > maxEdgeCap) {
        fileCacheWidth = maxEdgeCap;
      } else if (srcH > srcW && srcH > maxEdgeCap) {
        fileCacheHeight = maxEdgeCap;
      }
    } else if (widget.imageAspect >= 1.0) {
      fileCacheWidth = maxEdgeCap;
    } else {
      fileCacheHeight = maxEdgeCap;
    }

    final Widget bodyImage = widget.memoryPreviewBytes != null
        ? Image.memory(
            widget.memoryPreviewBytes!,
            fit: BoxFit.fill,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
          )
        : Image.file(
            File(widget.filePath),
            cacheWidth: fileCacheWidth,
            cacheHeight: fileCacheHeight,
            fit: BoxFit.fill,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            errorBuilder: (BuildContext context, Object _, StackTrace? _) =>
                Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    size: 28,
                    color: p.ink3,
                  ),
                ),
          );

    return Focus(
      focusNode: _focusNode,
      canRequestFocus: widget.hasScreen,
      onFocusChange: (bool value) {
        if (_focused != value) setState(() => _focused = value);
      },
      onKeyEvent: _handleKeyEvent,
      child: Container(
        key: _stageKey,
        height: stageHeight,
        decoration: BoxDecoration(
          color: p.canvas,
          borderRadius: BorderRadius.circular(GlRadius.md),
          border: Border.all(
            color: _focused ? p.focus : p.line,
            width: _focused ? 2.0 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) {
            const double pad = GlSpace.md;
            final double availW = math.max(1.0, box.maxWidth - pad * 2);
            final double availH = math.max(1.0, box.maxHeight - pad * 2);
            final double aspect = widget.imageAspect.clamp(0.15, 4.0);
            double baseW = availW;
            double baseH = baseW / aspect;
            if (baseH > availH) {
              baseH = availH;
              baseW = baseH * aspect;
            }
            final double scale = _zoomed ? _zoomScale : 1.0;
            final double drawW = baseW * scale;
            final double drawH = baseH * scale;
            final Rect imgBounds = _zoomed
                ? Rect.fromLTWH(
                    box.maxWidth / 2 - _zoomFocus.dx * drawW,
                    box.maxHeight / 2 - _zoomFocus.dy * drawH,
                    drawW,
                    drawH,
                  )
                : Rect.fromLTWH(
                    (box.maxWidth - drawW) / 2,
                    (box.maxHeight - drawH) / 2,
                    drawW,
                    drawH,
                  );
            _lastImgBounds = imgBounds;

            final _CropHandle cursorHandle =
                _activeHandle != _CropHandle.none ? _activeHandle : _hoverHandle;

            final Widget staticBackdrop = RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  if (widget.showCheckerboard)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _CheckerboardPainter(
                            light: p.canvas,
                            dark: p.sunken,
                          ),
                        ),
                      ),
                    ),
                  Positioned.fromRect(rect: imgBounds, child: bodyImage),
                ],
              ),
            );

            return RepaintBoundary(
              child: ValueListenableBuilder<Rect>(
                valueListenable: widget.screenRectNotifier,
                child: staticBackdrop,
                builder: (BuildContext context, Rect normRect, Widget? staticLayer) {
                  final Rect pxScreen = _pxScreenFor(imgBounds, normRect);
                  final Widget stageContent = Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Positioned.fill(child: staticLayer!),
                      if (widget.hasScreen) ...<Widget>[
                        Positioned.fromRect(
                          rect: pxScreen,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(GlRadius.xs),
                            child: widget.samplePhoto != null
                                ? RawImage(
                                    image: widget.samplePhoto,
                                    fit: BoxFit.cover,
                                    opacity: AlwaysStoppedAnimation<double>(
                                      dragging ? 0.22 : 0.56,
                                    ),
                                  )
                                : DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: p.accent.withValues(
                                        alpha: dragging ? 0.10 : 0.18,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _ScreenFramePainter(
                              rect: pxScreen,
                              scrimColor: p.scrim.withValues(alpha: 0.34),
                              accent: p.accent,
                              handleFill: p.raised,
                              activeHandle: cursorHandle,
                              showGuides: dragging,
                              touch: touch,
                            ),
                          ),
                        ),
                        // Full-stage stationary gesture layer: claims pointers
                        // strictly on the crop frame / 8 handles at pointer-down
                        // (0 px slop), or anywhere when 2× zoomed to pan viewport.
                        Positioned.fill(
                          child: MouseRegion(
                            cursor: _cursorFor(cursorHandle),
                            onHover: (PointerHoverEvent e) {
                              if (_activeHandle != _CropHandle.none) return;
                              final _CropHandle next = _hitTest(
                                e.localPosition,
                                imgBounds,
                                touch,
                              );
                              if (next != _hoverHandle) {
                                setState(() => _hoverHandle = next);
                              }
                            },
                            onExit: (_) {
                              if (_activeHandle == _CropHandle.none &&
                                  _hoverHandle != _CropHandle.none) {
                                setState(() => _hoverHandle = _CropHandle.none);
                              }
                            },
                            child: RawGestureDetector(
                              behavior: HitTestBehavior.translucent,
                              gestures: <Type, GestureRecognizerFactory>{
                                _CropBoxPanRecognizer:
                                    GestureRecognizerFactoryWithHandlers<
                                      _CropBoxPanRecognizer
                                    >(
                                      () => _CropBoxPanRecognizer(
                                        canClaimPointer: (Offset global) =>
                                            _canClaimPointer(global, touch),
                                        debugOwner: this,
                                      ),
                                      (_CropBoxPanRecognizer instance) {
                                        instance.canClaimPointer =
                                            (Offset global) => _canClaimPointer(
                                              global,
                                              touch,
                                            );
                                        instance.onDown = (DragDownDetails d) =>
                                            _beginDrag(d.globalPosition, touch);
                                        instance.onUpdate =
                                            (DragUpdateDetails d) =>
                                                _updateDrag(d.globalPosition);
                                        instance.onEnd = (_) => _endDrag();
                                        instance.onCancel = _endDrag;
                                      },
                                    ),
                              },
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ),
                        Positioned(
                          left: GlSpace.sm,
                          top: GlSpace.sm,
                          child: IgnorePointer(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: GlSpace.sm,
                                vertical: GlSpace.xxs,
                              ),
                              decoration: BoxDecoration(
                                color: p.raised.withValues(alpha: 0.90),
                                borderRadius: BorderRadius.circular(
                                  GlRadius.xs,
                                ),
                                border: Border.all(color: p.line),
                              ),
                              child: Text(
                                '${(normRect.width * 100).round()}% × ${(normRect.height * 100).round()}%',
                                style: GlType.numericSmall.copyWith(
                                  color: p.ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: GlSpace.sm,
                          top: GlSpace.sm,
                          child: GlCompactPill(
                            label: _zoomed
                                ? widget.zoomResetLabel
                                : widget.zoomInLabel,
                            icon: _zoomed ? Icons.zoom_out : Icons.zoom_in,
                            selected: _zoomed,
                            outlined: true,
                            onTap: _toggleZoom,
                          ),
                        ),
                      ],
                      if (widget.previewingCutout)
                        Positioned(
                          left: GlSpace.sm,
                          bottom: GlSpace.sm,
                          child: IgnorePointer(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: GlSpace.sm,
                                vertical: GlSpace.xxs,
                              ),
                              decoration: BoxDecoration(
                                color: p.raised.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(
                                  GlRadius.xs,
                                ),
                                border: Border.all(color: p.line),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  SizedBox(
                                    width: GlSpace.md,
                                    height: GlSpace.md,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.6,
                                      color: p.accent,
                                    ),
                                  ),
                                  const SizedBox(width: GlSpace.xs),
                                  Text(
                                    widget.cutoutPreviewingLabel,
                                    style: GlType.micro.copyWith(color: p.ink),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  );

                  return Semantics(
                    focusable: widget.hasScreen,
                    label: widget.hasScreen ? widget.semanticLabel : null,
                    value: widget.hasScreen
                        ? l10n.customCameraScreenSemantics(
                            (normRect.left * 100).round(),
                            (normRect.top * 100).round(),
                            (normRect.width * 100).round(),
                            (normRect.height * 100).round(),
                          )
                        : null,
                    customSemanticsActions: widget.hasScreen
                        ? <CustomSemanticsAction, VoidCallback>{
                            CustomSemanticsAction(
                              label: l10n.customCameraActionMoveLeft,
                            ): () => _nudgeRect(dx: -0.02),
                            CustomSemanticsAction(
                              label: l10n.customCameraActionMoveRight,
                            ): () => _nudgeRect(dx: 0.02),
                            CustomSemanticsAction(
                              label: l10n.customCameraActionMoveUp,
                            ): () => _nudgeRect(dy: -0.02),
                            CustomSemanticsAction(
                              label: l10n.customCameraActionMoveDown,
                            ): () => _nudgeRect(dy: 0.02),
                          }
                        : null,
                    child: stageContent,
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

class _CheckerboardPainter extends CustomPainter {
  const _CheckerboardPainter({required this.light, required this.dark});

  final Color light;
  final Color dark;

  @override
  void paint(Canvas canvas, Size size) {
    const double tile = 10.0;
    final Paint darkPaint = Paint()..color = dark;
    canvas.drawRect(Offset.zero & size, Paint()..color = light);
    final int cols = (size.width / tile).ceil();
    final int rows = (size.height / tile).ceil();
    for (int y = 0; y < rows; y++) {
      for (int x = (y.isEven ? 0 : 1); x < cols; x += 2) {
        canvas.drawRect(
          Rect.fromLTWH(x * tile, y * tile, tile, tile),
          darkPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CheckerboardPainter oldDelegate) =>
      oldDelegate.light != light || oldDelegate.dark != dark;
}

class _ScreenFramePainter extends CustomPainter {
  const _ScreenFramePainter({
    required this.rect,
    required this.scrimColor,
    required this.accent,
    required this.handleFill,
    required this.activeHandle,
    required this.showGuides,
    required this.touch,
  });

  final Rect rect;
  final Color scrimColor;
  final Color accent;
  final Color handleFill;
  final _CropHandle activeHandle;
  final bool showGuides;
  final bool touch;

  @override
  void paint(Canvas canvas, Size size) {
    // O(1) even-odd hole path avoids Path.combine boolean intersections during
    // 60-120 Hz drags while dimming everything outside the framed LCD window.
    final Path outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(rect);
    canvas.drawPath(outside, Paint()..color = scrimColor);

    if (showGuides && rect.width > 24 && rect.height > 24) {
      final Paint guide = Paint()
        ..color = handleFill.withValues(alpha: 0.65)
        ..strokeWidth = 1.0;
      final double dx = rect.width / 3;
      final double dy = rect.height / 3;
      for (int i = 1; i <= 2; i++) {
        canvas.drawLine(
          Offset(rect.left + dx * i, rect.top),
          Offset(rect.left + dx * i, rect.bottom),
          guide,
        );
        canvas.drawLine(
          Offset(rect.left, rect.top + dy * i),
          Offset(rect.right, rect.top + dy * i),
          guide,
        );
      }
    }

    final Paint border = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRect(rect, border);

    // 4 edge midpoint pill handles (for single-side alignment).
    final double barLen = math.min(
      touch ? 22.0 : 18.0,
      math.max(8.0, math.min(rect.width, rect.height) * 0.34),
    );
    final double barThick = touch ? 5.0 : 4.0;
    final Paint fill = Paint()..color = handleFill;
    final Paint ring = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    void drawEdgeBar(_CropHandle handle, Offset center, bool horizontal) {
      final bool active = activeHandle == handle;
      final double len = active ? barLen + 4.0 : barLen;
      final double thick = active ? barThick + 1.5 : barThick;
      final RRect pill = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center,
          width: horizontal ? len : thick,
          height: horizontal ? thick : len,
        ),
        Radius.circular(thick),
      );
      canvas.drawRRect(pill, active ? (Paint()..color = accent) : fill);
      canvas.drawRRect(pill, ring);
    }

    drawEdgeBar(
      _CropHandle.top,
      Offset(rect.center.dx, rect.top),
      true,
    );
    drawEdgeBar(
      _CropHandle.bottom,
      Offset(rect.center.dx, rect.bottom),
      true,
    );
    drawEdgeBar(
      _CropHandle.left,
      Offset(rect.left, rect.center.dy),
      false,
    );
    drawEdgeBar(
      _CropHandle.right,
      Offset(rect.right, rect.center.dy),
      false,
    );

    // 4 corner circular handles.
    final double baseR = touch ? 7.5 : 5.5;
    for (final (_CropHandle handle, Offset corner) in <(_CropHandle, Offset)>[
      (_CropHandle.topLeft, rect.topLeft),
      (_CropHandle.topRight, rect.topRight),
      (_CropHandle.bottomLeft, rect.bottomLeft),
      (_CropHandle.bottomRight, rect.bottomRight),
    ]) {
      final bool active = activeHandle == handle;
      final double r = active ? baseR + 1.5 : baseR;
      canvas.drawCircle(corner, r, active ? (Paint()..color = accent) : fill);
      canvas.drawCircle(corner, r, ring);
    }
  }

  @override
  bool shouldRepaint(covariant _ScreenFramePainter oldDelegate) =>
      oldDelegate.rect != rect ||
      oldDelegate.scrimColor != scrimColor ||
      oldDelegate.accent != accent ||
      oldDelegate.handleFill != handleFill ||
      oldDelegate.activeHandle != activeHandle ||
      oldDelegate.showGuides != showGuides ||
      oldDelegate.touch != touch;
}
