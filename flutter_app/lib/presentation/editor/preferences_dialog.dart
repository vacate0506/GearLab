import 'package:material_ui/material_ui.dart';

import '../../app/app_preferences.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/app_update.dart';
import '../../l10n/generated/app_localizations.dart';
import 'editor_controller.dart';

class PreferencesDialog extends StatefulWidget {
  const PreferencesDialog({
    super.key,
    required this.controller,
    this.asBottomSheet = false,
  });

  final GearLabController controller;
  final bool asBottomSheet;

  @override
  State<PreferencesDialog> createState() => _PreferencesDialogState();
}

class _PreferencesDialogState extends State<PreferencesDialog> {
  bool _checkingUpdate = false;
  AppUpdateResult? _updateResult;

  Future<void> _checkUpdate() async {
    if (_checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    final AppUpdateResult result = await widget.controller
        .checkUpdateManually();
    if (!mounted) return;
    setState(() {
      _checkingUpdate = false;
      _updateResult = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    return GlDialogFrame(
      title: l10n.preferences,
      description: l10n.preferencesNote,
      maxWidth: 400,
      asBottomSheet: widget.asBottomSheet,
      onClose: () => Navigator.pop(context),
      actions: <Widget>[
        GlButton(
          label: l10n.done,
          variant: GlButtonVariant.primary,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: AnimatedBuilder(
        animation: widget.controller.preferences,
        builder: (BuildContext context, Widget? child) {
          final AppPreferences preferences = widget.controller.preferences.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              GlField(
                label: l10n.theme,
                child: GlSegmentedControl<GlThemePreference>(
                  value: preferences.theme,
                  options: <GlSegmentedOption<GlThemePreference>>[
                    GlSegmentedOption<GlThemePreference>(
                      value: GlThemePreference.system,
                      label: l10n.themeSystem,
                    ),
                    GlSegmentedOption<GlThemePreference>(
                      value: GlThemePreference.light,
                      label: l10n.themeLight,
                    ),
                    GlSegmentedOption<GlThemePreference>(
                      value: GlThemePreference.dark,
                      label: l10n.themeDark,
                    ),
                  ],
                  onChanged: widget.controller.setThemePreference,
                ),
              ),
              const SizedBox(height: GlSpace.lg),
              GlField(
                label: l10n.language,
                child: GlSegmentedControl<String?>(
                  value: preferences.localeCode,
                  options: <GlSegmentedOption<String?>>[
                    GlSegmentedOption<String?>(
                      value: null,
                      label: l10n.languageSystem,
                    ),
                    GlSegmentedOption<String?>(
                      value: 'zh',
                      label: l10n.languageZh,
                    ),
                    GlSegmentedOption<String?>(
                      value: 'en',
                      label: l10n.languageEn,
                    ),
                  ],
                  onChanged: widget.controller.setLocaleCode,
                ),
              ),
              const SizedBox(height: GlSpace.lg),
              GlField(
                label: l10n.aboutSection,
                child: Container(
                padding: const EdgeInsets.all(GlSpace.md),
                decoration: BoxDecoration(
                  color: p.sunken,
                  borderRadius: BorderRadius.circular(GlRadius.md),
                  border: Border.all(color: p.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: GlSpace.sm,
                      runSpacing: GlSpace.sm,
                      children: <Widget>[
                        Text(
                          l10n.currentVersion(kAppVersion),
                          style: GlType.label.copyWith(
                            color: p.ink,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const <FontFeature>[GlType.tabular],
                          ),
                        ),
                        GlButton(
                          label: _checkingUpdate
                              ? l10n.checkingUpdate
                              : l10n.checkUpdate,
                          icon: _checkingUpdate ? null : Icons.update,
                          busy: _checkingUpdate,
                          onPressed: _checkingUpdate ? null : _checkUpdate,
                        ),
                      ],
                    ),
                    if (_updateResult != null) ...<Widget>[
                      const SizedBox(height: GlSpace.sm),
                      _UpdateStatusRow(
                        result: _updateResult!,
                        onOpenRelease: () => widget.controller.openExternalUrl(
                          _updateResult!.releaseUrl,
                        ),
                      ),
                    ],
                    const SizedBox(height: GlSpace.md),
                    Divider(height: 1, thickness: 1, color: p.lineSoft),
                    const SizedBox(height: GlSpace.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(top: GlSpace.xxs),
                          child: Icon(
                            Icons.star_border,
                            size: GlIconSize.md,
                            color: p.ink2,
                          ),
                        ),
                        const SizedBox(width: GlSpace.xs),
                        Expanded(
                          child: Text(
                            l10n.githubStarPrompt,
                            style: GlType.caption.copyWith(color: p.ink2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: GlSpace.sm),
                    _GitHubLinkTile(
                      url: kGitHubRepoUrl,
                      onTap: () => widget.controller.openExternalUrl(
                        kGitHubRepoUrl,
                      ),
                    ),
                  ],
                ),
              ),
              ),
              const SizedBox(height: GlSpace.md),
              Text(
                l10n.aboutLocal,
                style: GlType.caption.copyWith(color: p.ink3),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _UpdateStatusRow extends StatelessWidget {
  const _UpdateStatusRow({
    required this.result,
    required this.onOpenRelease,
  });

  final AppUpdateResult result;
  final VoidCallback onOpenRelease;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    switch (result.status) {
      case AppUpdateStatus.available:
        return Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: GlSpace.sm,
          runSpacing: GlSpace.sm,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.new_releases_outlined,
                  size: GlIconSize.md,
                  color: p.accent,
                ),
                const SizedBox(width: GlSpace.xs),
                Flexible(
                  child: Text(
                    l10n.updateAvailable(result.latestVersion ?? ''),
                    style: GlType.caption.copyWith(
                      color: p.accentText,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const <FontFeature>[GlType.tabular],
                    ),
                  ),
                ),
              ],
            ),
            GlButton(
              label: l10n.updateDownload,
              variant: GlButtonVariant.primary,
              onPressed: onOpenRelease,
            ),
          ],
        );
      case AppUpdateStatus.upToDate:
        return Row(
          children: <Widget>[
            Icon(
              Icons.check_circle_outline,
              size: GlIconSize.md,
              color: p.success,
            ),
            const SizedBox(width: GlSpace.xs),
            Expanded(
              child: Text(
                l10n.updateUpToDate,
                style: GlType.caption.copyWith(color: p.success),
              ),
            ),
          ],
        );
      case AppUpdateStatus.failed:
        return Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: GlSpace.sm,
          runSpacing: GlSpace.xs,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.info_outline, size: GlIconSize.md, color: p.warning),
                const SizedBox(width: GlSpace.xs),
                Flexible(
                  child: Text(
                    l10n.updateCheckFailed,
                    style: GlType.caption.copyWith(color: p.ink2),
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: onOpenRelease,
              style: TextButton.styleFrom(
                minimumSize: Size(
                  0,
                  context.density.touch ? 48 : GlSize.dragHandle,
                ),
                padding: const EdgeInsets.symmetric(horizontal: GlSpace.sm),
                tapTargetSize: context.density.touch
                    ? MaterialTapTargetSize.padded
                    : MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.openGitHub,
                style: GlType.caption.copyWith(
                  color: p.accentText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
    }
  }
}

class _GitHubLinkTile extends StatefulWidget {
  const _GitHubLinkTile({required this.url, required this.onTap});

  final String url;
  final VoidCallback onTap;

  @override
  State<_GitHubLinkTile> createState() => _GitHubLinkTileState();
}

class _GitHubLinkTileState extends State<_GitHubLinkTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final BorderRadius radius = BorderRadius.circular(GlRadius.xs);
    return Semantics(
      link: true,
      excludeSemantics: true,
      label: widget.url,
      onTap: widget.onTap,
      child: Material(
        color: p.raised,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: _focused ? p.focus : p.line,
            width: _focused ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          borderRadius: radius,
          onFocusChange: (bool focused) {
            if (_focused != focused) setState(() => _focused = focused);
          },
          onTap: widget.onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: context.density.touch ? 48 : 0,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: GlSpace.md,
                vertical: GlSpace.sm,
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.code, size: GlIconSize.md, color: p.ink2),
                  const SizedBox(width: GlSpace.xs),
                  Expanded(
                    child: Text(
                      widget.url,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.caption.copyWith(
                        color: p.accentText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: GlSpace.xs),
                  Icon(
                    Icons.open_in_new,
                    size: GlIconSize.md,
                    color: p.accentText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
