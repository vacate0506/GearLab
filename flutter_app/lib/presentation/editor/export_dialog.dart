import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/app_update.dart';
import '../../domain/models.dart';
import '../../l10n/generated/app_localizations.dart';
import 'editor_controller.dart';

enum _ExportStage { configure, exporting, result }

class ExportDialog extends StatefulWidget {
  const ExportDialog({
    super.key,
    required this.controller,
    this.initialScope,
    this.executeInline = false,
    this.asBottomSheet = false,
  });

  final GearLabController controller;

  /// Preselected scope. Defaults to [ExportScope.all] when photos exist.
  final ExportScope? initialScope;

  /// When true, runs the export progress and result states inside this same
  /// modal dialog route (avoiding rapid consecutive showDialog pop/push cycles
  /// that trigger a Flutter Windows accessibility bridge crash).
  final bool executeInline;

  /// When true, renders as a touch-friendly bottom sheet instead of a centered
  /// dialog box.
  final bool asBottomSheet;

  @override
  State<ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<ExportDialog> {
  late ExportScope _scope;
  int _width = 2160;
  double _quality = 90;
  bool _preserveMotion = true;
  bool _keepMotionAudio = false;
  bool _pickingFolder = false;
  _ExportStage _stage = _ExportStage.configure;
  ExportResult? _result;

  @override
  void initState() {
    super.initState();
    _width = widget.controller.exportWidth;
    _quality = widget.controller.exportQuality.toDouble();
    _preserveMotion = widget.controller.exportPreserveMotion;
    _keepMotionAudio = widget.controller.exportKeepMotionAudio;
    _scope = widget.initialScope ??
        (widget.controller.photos.isEmpty
            ? ExportScope.current
            : widget.controller.exportScope);
  }

  Future<void> _pickFolder(AppLocalizations l10n) async {
    if (_pickingFolder) return;
    setState(() => _pickingFolder = true);
    try {
      await widget.controller.chooseExportFolder(
        dialogTitle: l10n.exportPickFolderTitle,
      );
    } finally {
      if (mounted) setState(() => _pickingFolder = false);
    }
  }

  Future<void> _startExport() async {
    if (_stage == _ExportStage.exporting || widget.controller.busy) return;
    widget.controller.saveExportSettings(
      width: _width,
      quality: _quality.round(),
      scope: widget.controller.currentStyle.mode == ComposeMode.collage
          ? null
          : _scope,
      preserveMotionPhoto: _preserveMotion,
      keepMotionAudio: _keepMotionAudio,
    );
    final ExportOptions options = ExportOptions(
      scope: _scope,
      width: _width,
      format: ExportFormat.jpg,
      quality: _quality.round(),
      folder: widget.controller.exportFolder,
      preserveMotionPhoto: _preserveMotion,
      keepMotionAudio: _keepMotionAudio,
    );
    if (!widget.executeInline) {
      Navigator.pop(context, options);
      return;
    }
    setState(() => _stage = _ExportStage.exporting);
    // Yield once so the progress stage paints before export work begins.
    await Future<void>.microtask(() {});
    if (!mounted) return;
    final ExportResult result = await widget.controller.export(options);
    if (!mounted) return;
    setState(() {
      _result = result;
      _stage = _ExportStage.result;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_stage == _ExportStage.exporting) {
      return ExportProgressDialog(
        controller: widget.controller,
        asBottomSheet: widget.asBottomSheet,
      );
    }
    if (_stage == _ExportStage.result && _result != null) {
      return ExportResultDialog(
        result: _result!,
        controller: widget.controller,
        asBottomSheet: widget.asBottomSheet,
        onRetry: _startExport,
      );
    }
    return _buildConfigureStage(context);
  }

  Widget _buildConfigureStage(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final GearLabController controller = widget.controller;
    return GlDialogFrame(
      title: l10n.exportTitle,
      description: controller.platform.usesGallery ? null : l10n.exportSubtitle,
      maxWidth: 540,
      asBottomSheet: widget.asBottomSheet,
      showDragHandle: false,
      onClose: () => Navigator.pop(context),
      actions: <Widget>[
        GlButton(
          label: l10n.cancel,
          onPressed: () => Navigator.pop(context),
        ),
        GlButton(
          label: l10n.startExport,
          icon: Icons.download_outlined,
          variant: GlButtonVariant.primary,
          onPressed: _pickingFolder ? null : _startExport,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (controller.currentStyle.mode != ComposeMode.collage) ...<Widget>[
            GlField(
              label: l10n.scope,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: GlChoiceTile(
                      label: l10n.scopeCurrent,
                      selected: _scope == ExportScope.current,
                      onTap: () => setState(() => _scope = ExportScope.current),
                    ),
                  ),
                  const SizedBox(width: GlSpace.sm),
                  Expanded(
                    child: GlChoiceTile(
                      label: controller.photos.length == 1
                          ? l10n.scopeAllOne
                          : l10n.scopeAll(controller.photos.length),
                      selected: _scope == ExportScope.all,
                      onTap: controller.photos.isEmpty
                          ? () {}
                          : () => setState(() => _scope = ExportScope.all),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: GlSpace.lg),
          ],
          GlField(
            label: l10n.outputSize,
            child: Row(
              children: <Widget>[
                for (final (int i, (int w, String label)) in <(int, String)>[
                  (1440, l10n.size1440),
                  (2160, l10n.size2160),
                  (4096, l10n.size4096),
                ].indexed) ...<Widget>[
                  if (i > 0) const SizedBox(width: GlSpace.sm),
                  Expanded(
                    child: GlChoiceTile(
                      value: '$w',
                      label: label,
                      selected: _width == w,
                      onTap: () => setState(() => _width = w),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: GlSpace.lg),
          GlSliderRow(
            label: l10n.quality,
            value: _quality,
            min: 60,
            max: 100,
            divisions: 40,
            valueLabel: _quality.round().toString(),
            supporting: controller.platform.usesGallery ? null : l10n.qualityHint,
            onChanged: (double value) => setState(() => _quality = value),
          ),
          if (controller.activeCollageSupportsMotionExport) ...<Widget>[
            const SizedBox(height: GlSpace.md),
            GlSwitchRow(
              label: l10n.motionExportToggle,
              value: _preserveMotion,
              onChanged: (bool value) => setState(() => _preserveMotion = value),
            ),
            if (_preserveMotion &&
                controller.activeCollageHasMotionAudio) ...<Widget>[
              const SizedBox(height: GlSpace.xs),
              GlSwitchRow(
                label: l10n.motionKeepAudio,
                value: _keepMotionAudio,
                onChanged: (bool value) =>
                    setState(() => _keepMotionAudio = value),
              ),
              const SizedBox(height: GlSpace.xxs),
              Text(
                l10n.motionAudioHint,
                style: GlType.caption.copyWith(color: p.ink3),
              ),
            ],
          ] else if (controller.activeCollageHasMotionPhoto) ...<Widget>[
            const SizedBox(height: GlSpace.md),
            Text(
              l10n.motionLongStripNote,
              style: GlType.caption.copyWith(color: p.ink3),
            ),
          ],
          const SizedBox(height: GlSpace.lg),
          if (controller.platform.usesGallery)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: GlSpace.xxs),
                  child: Icon(
                    Icons.photo_library_outlined,
                    size: GlIconSize.md,
                    color: p.ink3,
                  ),
                ),
                const SizedBox(width: GlSpace.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.galleryFolder,
                        style: GlType.label.copyWith(color: p.ink2),
                      ),
                      const SizedBox(height: GlSpace.xxs),
                      Text(
                        l10n.galleryNote,
                        style: GlType.caption.copyWith(color: p.ink3),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else
            GlField(
              label: l10n.saveTo,
              child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Tooltip(
                          message: controller.exportFolder,
                          child: Container(
                            constraints: BoxConstraints(
                              minHeight: context.density.controlHeight,
                            ),
                            decoration: BoxDecoration(
                              color: p.sunken,
                              borderRadius: BorderRadius.circular(GlRadius.sm),
                              border: Border.all(color: p.line),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                mouseCursor: _pickingFolder
                                    ? SystemMouseCursors.basic
                                    : SystemMouseCursors.click,
                                borderRadius: BorderRadius.circular(
                                  GlRadius.sm,
                                ),
                                onTap: _pickingFolder
                                    ? null
                                    : () => _pickFolder(l10n),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: GlSpace.md,
                                    vertical: GlSpace.xs,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.folder_outlined,
                                        size: GlIconSize.md,
                                        color: p.ink3,
                                      ),
                                      const SizedBox(width: GlSpace.sm),
                                      Expanded(
                                        child: Text(
                                          controller.exportFolder,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GlType.caption.copyWith(
                                            color: p.ink2,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: GlSpace.sm),
                      GlButton(
                        label: l10n.exportChangeFolder,
                        busy: _pickingFolder,
                        onPressed: () => _pickFolder(l10n),
                      ),
                    ],
                  ),
            ),
        ],
      ),
    );
  }
}

class ExportProgressDialog extends StatelessWidget {
  const ExportProgressDialog({
    super.key,
    required this.controller,
    this.asBottomSheet = false,
  });

  final GearLabController controller;
  final bool asBottomSheet;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final Widget body = AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        controller.exportProgress,
        controller,
      ]),
      builder: (BuildContext context, Widget? child) {
        final ExportProgress progress = controller.progress;
        final bool cancelling = controller.exportCancelling;
        final String phaseLabel = cancelling
            ? l10n.cancellingExport
            : l10n.exporting;
        final String progressText = l10n.exportProgress(
          progress.done,
          progress.total,
        );
        return Semantics(
          liveRegion: true,
          container: true,
          label: '$phaseLabel, $progressText',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(phaseLabel, style: GlType.heading.copyWith(color: p.ink)),
              const SizedBox(height: GlSpace.lg),
              LinearProgressIndicator(
                value: (progress.total <= 0 || progress.done <= 0)
                    ? null
                    : progress.value,
                minHeight: 4,
                backgroundColor: p.sunken,
                color: p.accent,
              ),
              const SizedBox(height: GlSpace.md),
              Text(
                progress.currentFile.isEmpty
                    ? (progress.total == 0 ? l10n.preparingExport : '')
                    : progress.currentFile,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GlType.caption.copyWith(color: p.ink2),
              ),
              const SizedBox(height: GlSpace.xs),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      progressText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.numeric.copyWith(color: p.ink3),
                    ),
                  ),
                  const SizedBox(width: GlSpace.sm),
                  GlButton(
                    label: cancelling
                        ? l10n.cancellingExport
                        : l10n.cancelExport,
                    busy: cancelling,
                    onPressed: cancelling ? null : controller.cancelExport,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
    return PopScope(
      canPop: false,
      child: asBottomSheet
          ? Material(
              color: p.surface,
              shape: RoundedRectangleBorder(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(GlRadius.xl),
                ),
                side: BorderSide(color: p.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  GlSpace.lg + MediaQuery.paddingOf(context).left,
                  GlSpace.lg,
                  GlSpace.lg + MediaQuery.paddingOf(context).right,
                  GlSpace.xl + MediaQuery.paddingOf(context).bottom,
                ),
                child: body,
              ),
            )
          : Dialog(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(GlSpace.xl),
                  child: body,
                ),
              ),
            ),
    );
  }
}

class ExportResultDialog extends StatefulWidget {
  const ExportResultDialog({
    super.key,
    required this.result,
    required this.controller,
    this.asBottomSheet = false,
    this.onRetry,
  });

  final ExportResult result;
  final GearLabController controller;
  final bool asBottomSheet;
  final VoidCallback? onRetry;

  @override
  State<ExportResultDialog> createState() => _ExportResultDialogState();

  static String _localizeExportError(AppLocalizations l10n, String raw) {
    if (raw == 'export already in progress') {
      return l10n.exportErrorInProgress;
    }
    if (raw == 'no photos') {
      return l10n.emptyExport;
    }
    if (raw.startsWith('create folder:')) {
      return l10n.exportErrorCreateFolder;
    }
    const String gallerySuffix = ': gallery save failed';
    if (raw.endsWith(gallerySuffix)) {
      final String name = raw.substring(0, raw.length - gallerySuffix.length);
      return '$name: ${l10n.exportErrorGallerySave}';
    }
    if (raw.contains('TimeoutException')) {
      return l10n.exportErrorTimeout;
    }
    if (raw.contains('FileSystemException')) {
      return l10n.exportErrorStorage;
    }
    final int sep = raw.indexOf(': ');
    if (sep > 0) {
      final String prefix = raw.substring(0, sep);
      final String detail = raw.substring(sep + 2);
      if (detail.contains('Exception') ||
          detail.contains('Error') ||
          detail.contains('Bad state')) {
        return '$prefix: ${l10n.exportErrorUnknown}';
      }
    } else if (raw.contains('Exception') ||
        raw.contains('Error') ||
        raw.contains('Bad state')) {
      return l10n.exportErrorUnknown;
    }
    return raw;
  }
}

class _ExportResultDialogState extends State<ExportResultDialog> {
  bool _openFolderFailed = false;
  bool _starredNow = false;
  bool _dismissedStarNow = false;

  @override
  void didUpdateWidget(covariant ExportResultDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result != widget.result) {
      _openFolderFailed = false;
      _starredNow = false;
      _dismissedStarNow = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final ExportResult result = widget.result;
    final GearLabController controller = widget.controller;
    final bool hasErrors = result.errors.isNotEmpty;
    final bool cancelled = result.cancelled;
    final bool hasOutput = result.files.isNotEmpty || result.gallerySaved > 0;
    final bool allFailed = !cancelled && hasErrors && !hasOutput;
    final bool partialFailed = !cancelled && hasErrors && hasOutput;
    final String title = cancelled
        ? l10n.exportCancelled
        : allFailed
        ? l10n.exportFailedTitle
        : partialFailed
        ? l10n.exportPartialTitle
        : l10n.exportDone;
    final String bodyText = cancelled
        ? (result.files.isEmpty
              ? l10n.exportCancelledNone
              : l10n.exportCancelledBody(result.files.length))
        : allFailed
        ? l10n.exportAllFailedBody(result.errors.length)
        : partialFailed
        ? l10n.exportPartialBody(
            result.files.isNotEmpty ? result.files.length : result.gallerySaved,
            result.errors.length,
          )
        : result.files.length == 1
        ? l10n.exportDoneBodyOne
        : l10n.exportDoneBody(result.files.length);
    final bool showStarInvite =
        !cancelled &&
        !hasErrors &&
        hasOutput &&
        !controller.hasClickedGitHubStar &&
        !controller.hasDismissedExportStarInvite &&
        !_starredNow &&
        !_dismissedStarNow;

    return GlDialogFrame(
      title: title,
      description: controller.platform.usesGallery
          ? l10n.galleryFolder
          : result.folder,
      maxWidth: 460,
      asBottomSheet: widget.asBottomSheet,
      showDragHandle: false,
      onClose: () => Navigator.pop(context),
      actions: <Widget>[
        if (hasErrors && widget.onRetry != null)
          GlButton(
            label: l10n.retry,
            icon: Icons.refresh,
            variant: GlButtonVariant.secondary,
            onPressed: widget.onRetry,
          ),
        if (controller.platform.supportsOpenFolder &&
            result.folder.isNotEmpty &&
            hasOutput)
          GlButton(
            label: l10n.exportOpenFolder,
            icon: Icons.folder_open_outlined,
            onPressed: () async {
              final bool opened = await controller.openExportFolder(
                result.folder,
              );
              if (!mounted) return;
              if (!opened) {
                setState(() => _openFolderFailed = true);
              } else if (_openFolderFailed) {
                setState(() => _openFolderFailed = false);
              }
            },
          ),
        if (controller.platform.supportsShare && result.files.isNotEmpty)
          GlButton(
            label: l10n.exportShare,
            icon: Icons.share_outlined,
            onPressed: () async {
              await controller.shareFiles(result.files);
            },
          ),
        GlButton(
          label: l10n.exportClose,
          variant: GlButtonVariant.primary,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                cancelled
                    ? Icons.stop_circle_outlined
                    : allFailed
                    ? Icons.error_outline
                    : partialFailed
                    ? Icons.warning_amber_outlined
                    : Icons.check_circle_outline,
                size: GlIconSize.lg,
                color: allFailed
                    ? p.danger
                    : (cancelled || partialFailed ? p.warning : p.success),
              ),
              const SizedBox(width: GlSpace.sm),
              Expanded(
                child: Text(
                  bodyText,
                  style: GlType.body.copyWith(color: p.ink2),
                ),
              ),
            ],
          ),
          if (controller.platform.usesGallery && result.gallerySaved > 0) ...<Widget>[
            const SizedBox(height: GlSpace.sm),
            Text(
              l10n.exportGallerySaved,
              style: GlType.caption.copyWith(color: p.ink3),
            ),
          ],
          if (result.notice != null) ...<Widget>[
            const SizedBox(height: GlSpace.sm),
            Text(
              l10n.exportFolderFallback(result.notice!),
              style: GlType.caption.copyWith(color: p.warning),
            ),
          ],
          if (_openFolderFailed) ...<Widget>[
            const SizedBox(height: GlSpace.sm),
            Text(
              l10n.exportOpenFolderFailed,
              style: GlType.caption.copyWith(color: p.danger),
            ),
          ],
          if (hasErrors) ...<Widget>[
            const SizedBox(height: GlSpace.md),
            for (final String error in result.errors.take(4))
              Padding(
                padding: const EdgeInsets.only(bottom: GlSpace.xs),
                child: Text(
                  ExportResultDialog._localizeExportError(l10n, error),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GlType.caption.copyWith(color: p.danger),
                ),
              ),
            if (result.errors.length > 4)
              Text(
                l10n.exportMoreErrors(result.errors.length - 4),
                style: GlType.caption.copyWith(color: p.ink3),
              ),
          ],
          if (showStarInvite) ...<Widget>[
            const SizedBox(height: GlSpace.lg),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: GlSpace.md,
                vertical: GlSpace.sm,
              ),
              decoration: BoxDecoration(
                color: p.accentSoft,
                borderRadius: BorderRadius.circular(GlRadius.md),
                border: Border.all(color: p.accent.withValues(alpha: 0.28)),
              ),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  const double minInlineWidth = 280;
                  final bool stackVertically =
                      context.isLargeTextScale ||
                      box.maxWidth < minInlineWidth;
                  final Widget starButton = GlButton(
                    label: l10n.exportStarAction,
                    icon: Icons.open_in_new,
                    variant: GlButtonVariant.secondary,
                    onPressed: () {
                      setState(() => _starredNow = true);
                      controller.markReleasePromptSeen(clickedStar: true);
                      unawaited(controller.openExternalUrl(kGitHubRepoUrl));
                    },
                  );
                  final Widget dismissButton = GlIconButton(
                    icon: Icons.close,
                    tooltip: l10n.exportStarDismiss,
                    size: GlIconSize.md,
                    onPressed: () {
                      setState(() => _dismissedStarNow = true);
                      controller.dismissExportStarInvite();
                    },
                  );
                  final Widget messageRow = Row(
                    children: <Widget>[
                      Icon(
                        Icons.star_border,
                        size: GlIconSize.md,
                        color: p.accentText,
                      ),
                      const SizedBox(width: GlSpace.sm),
                      Expanded(
                        child: Text(
                          l10n.exportStarInvite,
                          style: GlType.caption.copyWith(color: p.ink),
                        ),
                      ),
                    ],
                  );
                  if (stackVertically) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(child: messageRow),
                            dismissButton,
                          ],
                        ),
                        const SizedBox(height: GlSpace.sm),
                        Align(
                          alignment: Alignment.centerRight,
                          child: starButton,
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: <Widget>[
                      Expanded(child: messageRow),
                      const SizedBox(width: GlSpace.sm),
                      starButton,
                      const SizedBox(width: GlSpace.xxs),
                      dismissButton,
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
