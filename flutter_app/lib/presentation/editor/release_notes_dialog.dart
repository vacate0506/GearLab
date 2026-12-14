import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/app_update.dart';
import '../../domain/catalog.dart';
import '../../l10n/generated/app_localizations.dart';

/// Post-upgrade editorial release-notes sheet with a calm GitHub Star option.
class ReleaseNotesDialog extends StatelessWidget {
  const ReleaseNotesDialog({
    super.key,
    required this.hasClickedStar,
    required this.onDismiss,
    required this.onStarGitHub,
    this.asBottomSheet = false,
  });

  final bool hasClickedStar;
  final VoidCallback onDismiss;
  final VoidCallback onStarGitHub;
  final bool asBottomSheet;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool compact = context.isCompactLayout;
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final List<String> highlights = <String>[
      l10n.releaseHighlight1(CameraCatalog.all.length),
      l10n.releaseHighlight2,
      l10n.releaseHighlight3,
      l10n.releaseHighlight4,
    ];

    final Widget footerActions = Wrap(
      alignment: WrapAlignment.end,
      spacing: GlSpace.sm,
      runSpacing: GlSpace.sm,
      children: <Widget>[
        if (hasClickedStar)
          GlButton(
            label: l10n.releaseStartUsing,
            variant: GlButtonVariant.primary,
            onPressed: onDismiss,
          )
        else ...<Widget>[
          GlButton(
            label: l10n.releaseStartUsing,
            variant: GlButtonVariant.secondary,
            onPressed: onDismiss,
          ),
          GlButton(
            label: l10n.releaseGoStar,
            icon: Icons.star_outline_rounded,
            variant: GlButtonVariant.primary,
            onPressed: onStarGitHub,
          ),
        ],
      ],
    );

    final Widget bodyContent = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (asBottomSheet) const GlSheetHandle(),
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
              tooltip: MaterialLocalizations.of(context).closeButtonLabel,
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
          child: footerActions,
        ),
      ],
    );

    if (asBottomSheet) {
      final double maxSheetH = MediaQuery.sizeOf(context).height * 0.78;
      return Material(
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(GlRadius.xl),
          ),
          side: BorderSide(color: p.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            GlSpace.lg + safe.left,
            GlSpace.xs,
            GlSpace.lg + safe.right,
            GlSpace.lg + safe.bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxSheetH),
            child: bodyContent,
          ),
        ),
      );
    }

    return SafeArea(
      child: Dialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: compact ? GlSpace.md : GlSpace.xl * 2,
          vertical: GlSpace.xl,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: GlBreakpoint.narrowModal,
            maxHeight: MediaQuery.sizeOf(context).height * 0.80,
          ),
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
                child: bodyContent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Calm notification dialog presented when the daily first-open update check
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
