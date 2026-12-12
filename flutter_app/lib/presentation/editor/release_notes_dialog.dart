import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/app_update.dart';
import '../../l10n/generated/app_localizations.dart';

/// Post-install / post-upgrade editorial release-notes sheet with a calm
/// GitHub Star invitation (Option A).
class ReleaseNotesDialog extends StatelessWidget {
  const ReleaseNotesDialog({
    super.key,
    required this.hasClickedStar,
    required this.onDismiss,
    required this.onStarGitHub,
  });

  final bool hasClickedStar;
  final VoidCallback onDismiss;
  final VoidCallback onStarGitHub;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool compact = context.isCompactLayout;
    final List<String> highlights = <String>[
      l10n.releaseHighlight1,
      l10n.releaseHighlight2,
      l10n.releaseHighlight3,
    ];

    return SafeArea(
      child: Dialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: compact ? GlSpace.md : GlSpace.xl * 2,
          vertical: GlSpace.xl,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400, maxHeight: 640),
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: GlCropMarks(
                  color: p.lineStrong.withValues(alpha: 0.45),
                  inset: GlSpace.md,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(GlSpace.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: GlSpace.sm,
                            vertical: GlSpace.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: p.sunken,
                            borderRadius: BorderRadius.circular(GlRadius.xs),
                            border: Border.all(color: p.line),
                          ),
                          child: Text(
                            'v$kAppVersion',
                            style: GlType.numeric.copyWith(color: p.ink2),
                          ),
                        ),
                        const SizedBox(width: GlSpace.sm),
                        Expanded(
                          child: Text(
                            l10n.releaseNotesTag,
                            style: GlType.caption.copyWith(color: p.ink3),
                          ),
                        ),
                        GlIconButton(
                          icon: Icons.close,
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).closeButtonLabel,
                          onPressed: onDismiss,
                        ),
                      ],
                    ),
                    const SizedBox(height: GlSpace.md),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text(
                              l10n.releaseNotesTitle(kAppVersion),
                              style: GlType.heading.copyWith(color: p.ink),
                            ),
                            const SizedBox(height: GlSpace.md),
                            for (int i = 0; i < highlights.length; i++) ...<Widget>[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  SizedBox(
                                    width: GlSpace.md,
                                    child: Text(
                                      '·',
                                      style: GlType.body.copyWith(
                                        color: p.ink3,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      highlights[i],
                                      style: GlType.body.copyWith(color: p.ink2),
                                    ),
                                  ),
                                ],
                              ),
                              if (i < highlights.length - 1)
                                const SizedBox(height: GlSpace.xs),
                            ],
                            if (!hasClickedStar) ...<Widget>[
                              const SizedBox(height: GlSpace.lg),
                              Divider(height: 1, thickness: 1, color: p.lineSoft),
                              const SizedBox(height: GlSpace.lg),
                              Text(
                                l10n.releaseStarNote,
                                style: GlType.caption.copyWith(
                                  color: p.ink3,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: GlSpace.lg),
                    Align(
                      alignment: Alignment.centerRight,
                      child: hasClickedStar
                          ? GlButton(
                              label: l10n.releaseStartUsing,
                              variant: GlButtonVariant.primary,
                              onPressed: onDismiss,
                            )
                          : GlButton(
                              label: l10n.releaseGoStar,
                              icon: Icons.star_outline_rounded,
                              variant: GlButtonVariant.primary,
                              onPressed: onStarGitHub,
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

/// Calm notification dialog presented when the 24-hour background update check
/// finds a newer GitHub Release.
class UpdateAvailableDialog extends StatelessWidget {
  const UpdateAvailableDialog({
    super.key,
    required this.result,
    required this.onDownload,
    required this.onRemindLater,
    required this.onIgnoreVersion,
  });

  final AppUpdateResult result;
  final VoidCallback onDownload;
  final VoidCallback onRemindLater;
  final VoidCallback onIgnoreVersion;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final String latest = result.latestVersion ?? '';

    return GlDialogFrame(
      title: l10n.updateDialogTitle(latest),
      description: l10n.currentVersion(result.currentVersion),
      maxWidth: 380,
      onClose: onRemindLater,
      actions: <Widget>[
        GlButton(
          label: l10n.updateIgnoreVersion,
          variant: GlButtonVariant.ghost,
          onPressed: onIgnoreVersion,
        ),
        GlButton(
          label: l10n.updateRemindLater,
          variant: GlButtonVariant.secondary,
          onPressed: onRemindLater,
        ),
        GlButton(
          label: l10n.updateDownload,
          icon: Icons.open_in_new,
          variant: GlButtonVariant.primary,
          onPressed: onDownload,
        ),
      ],
      child: Text(
        l10n.updateDialogBody,
        style: GlType.body.copyWith(color: p.ink2),
      ),
    );
  }
}
