import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/film_edge_renderer.dart';
import '../../domain/models.dart';
import '../../l10n/generated/app_localizations.dart';

/// Returns the localized display name for [category].
String filmStockCategoryLabel(
  AppLocalizations l10n,
  FilmStockCategory category,
) {
  return switch (category) {
    FilmStockCategory.slide => l10n.filmCategorySlide,
    FilmStockCategory.negative => l10n.filmCategoryNegative,
    FilmStockCategory.bw => l10n.filmCategoryBw,
  };
}

/// Pure-vector miniature film packaging thumbnail (`34×22`) shown on the right
/// side of every stock row, plus an outlined amber `CINE` pill for motion-picture
/// stocks. Razor-sharp at all DPIs with zero bitmap asset bloat.
class FilmBoxBadge extends StatelessWidget {
  const FilmBoxBadge({
    super.key,
    required this.spec,
    this.width = 34,
    this.height = 22,
  });

  final FilmStockSpec spec;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    if (spec.layout == FilmBrandLayout.cinema) {
      final Color cineColor = p.warning;
      return ExcludeSemantics(
        child: Container(
          width: width,
          height: height - 2,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(GlRadius.xs),
            border: Border.all(
              color: cineColor.withValues(alpha: 0.85),
              width: 1.0,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'CINE',
                style: GlType.micro.copyWith(
                  color: cineColor,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  height: 1.0,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final Color labelInk = spec.boxDarkInk
        ? GlPalette.light.ink
        : GlPalette.light.raised;
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(GlRadius.xs),
          border: Border.all(
            color: p.isLight
                ? p.ink.withValues(alpha: 0.16)
                : p.lineStrong.withValues(alpha: 0.45),
            width: 0.75,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  flex: 65,
                  child: ColoredBox(color: spec.boxTopColor),
                ),
                SizedBox(
                  height: 2.5,
                  child: ColoredBox(color: spec.boxAccentColor),
                ),
                Expanded(
                  flex: 35,
                  child: ColoredBox(color: spec.boxBottomColor),
                ),
              ],
            ),
            Align(
              alignment: const Alignment(0, -0.35),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    spec.boxLabel,
                    maxLines: 1,
                    style: GlType.micro.copyWith(
                      color: labelInk,
                      fontSize: spec.boxLabel.length >= 5 ? 6.5 : 7.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                      height: 1.0,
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

/// Windows/desktop grouped dropdown selector for the 25 film stocks.
class FilmStockDropdown extends StatelessWidget {
  const FilmStockDropdown({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final FilmStockId selected;
  final ValueChanged<FilmStockId> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final FilmStockSpec active = FilmStockCatalog.of(selected);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double menuWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth.clamp(240.0, 360.0)
            : 288.0;
        return Material(
          color: p.raised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GlRadius.sm),
            side: BorderSide(color: p.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: PopupMenuButton<FilmStockId>(
            initialValue: selected,
            tooltip: l10n.filmPickStockTitle,
            position: PopupMenuPosition.under,
            offset: const Offset(0, GlSpace.xs),
            color: p.raised,
            elevation: 6,
            shadowColor: p.shadow,
            surfaceTintColor: Colors.transparent,
            constraints: BoxConstraints(
              minWidth: menuWidth,
              maxWidth: menuWidth,
              maxHeight: 420,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(GlRadius.md),
              side: BorderSide(color: p.line),
            ),
            onSelected: onSelected,
            itemBuilder: (BuildContext menuContext) {
              final List<PopupMenuEntry<FilmStockId>> entries =
                  <PopupMenuEntry<FilmStockId>>[];
              for (int c = 0; c < FilmStockCategory.values.length; c++) {
                final FilmStockCategory cat = FilmStockCategory.values[c];
                if (c > 0) entries.add(const PopupMenuDivider(height: 8));
                entries.add(
                  PopupMenuItem<FilmStockId>(
                    enabled: false,
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: GlSpace.md),
                    child: Text(
                      filmStockCategoryLabel(l10n, cat),
                      style: GlType.micro.copyWith(
                        color: p.ink3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
                for (final FilmStockSpec spec
                    in FilmStockCatalog.byCategory(cat)) {
                  final bool isSelected = spec.id == selected;
                  entries.add(
                    PopupMenuItem<FilmStockId>(
                      value: spec.id,
                      height: 38,
                      padding: const EdgeInsets.symmetric(
                        horizontal: GlSpace.md,
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              spec.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GlType.label.copyWith(
                                color: isSelected ? p.accentText : p.ink,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (isSelected) ...<Widget>[
                            const SizedBox(width: GlSpace.xs),
                            Icon(Icons.check, size: 14, color: p.accent),
                          ],
                          const SizedBox(width: GlSpace.sm),
                          FilmBoxBadge(spec: spec),
                        ],
                      ),
                    ),
                  );
                }
              }
              return entries;
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 38),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: GlSpace.md,
                  vertical: GlSpace.xs,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        active.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GlType.label.copyWith(
                          color: p.ink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: GlSpace.sm),
                    FilmBoxBadge(spec: active, width: 30, height: 20),
                    const SizedBox(width: GlSpace.xs),
                    Icon(Icons.keyboard_arrow_down, size: 16, color: p.ink2),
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

/// Android / compact Material 3 list-tile trigger that opens [showFilmStockSheet].
class FilmStockMobileTile extends StatelessWidget {
  const FilmStockMobileTile({
    super.key,
    required this.selected,
    required this.formatLabel,
    required this.onSelected,
  });

  final FilmStockId selected;
  final String formatLabel;
  final ValueChanged<FilmStockId> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final FilmStockSpec active = FilmStockCatalog.of(selected);
    final String subtitle =
        '${filmStockCategoryLabel(l10n, active.category)} · $formatLabel';

    void openSheet() => showFilmStockSheet(
      context,
      selected: selected,
      onSelected: onSelected,
    );

    return Semantics(
      button: true,
      onTap: openSheet,
      excludeSemantics: true,
      label: '${l10n.filmStockLabel}: ${active.displayName}, $subtitle',
      child: Material(
        color: p.raised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GlRadius.md),
          side: BorderSide(color: p.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: openSheet,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: GlSpace.md,
                vertical: GlSpace.sm,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          active.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GlType.body.copyWith(
                            color: p.ink,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GlType.caption.copyWith(color: p.ink3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: GlSpace.sm),
                  FilmBoxBadge(spec: active, width: 38, height: 24),
                  const SizedBox(width: GlSpace.xs),
                  Icon(Icons.chevron_right, size: 20, color: p.ink2),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens a Material 3 modal bottom sheet for choosing among all 25 film stocks.
Future<void> showFilmStockSheet(
  BuildContext context, {
  required FilmStockId selected,
  required ValueChanged<FilmStockId> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) {
      final MediaQueryData mq = MediaQuery.of(sheetContext);
      final double avail = math.max(
        180.0,
        mq.size.height - mq.padding.vertical - mq.viewInsets.bottom,
      );
      final double height = avail <= 220.0
          ? avail
          : (avail * 0.84).clamp(220.0, math.min(720.0, avail * 0.96));
      return SizedBox(
        height: height,
        child: _FilmStockSheetBody(
          selected: selected,
          onSelected: (FilmStockId id) {
            onSelected(id);
            Navigator.of(sheetContext).pop();
          },
        ),
      );
    },
  );
}

class _FilmStockSheetBody extends StatefulWidget {
  const _FilmStockSheetBody({
    required this.selected,
    required this.onSelected,
  });

  final FilmStockId selected;
  final ValueChanged<FilmStockId> onSelected;

  @override
  State<_FilmStockSheetBody> createState() => _FilmStockSheetBodyState();
}

class _FilmStockSheetBodyState extends State<_FilmStockSheetBody> {
  final ScrollController _scrollController = ScrollController();
  FilmStockCategory? _filter;

  @override
  void initState() {
    super.initState();
    _filter = FilmStockCatalog.of(widget.selected).category;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final List<FilmStockSpec> list = FilmStockCatalog.byCategory(_filter!);
      final int idx = list.indexWhere(
        (FilmStockSpec s) => s.id == widget.selected,
      );
      if (idx > 3) {
        final double target = ((idx - 2) * 56.0).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        );
        _scrollController.jumpTo(target);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final List<Object> rows = <Object>[];
    if (_filter == null) {
      for (final FilmStockCategory cat in FilmStockCategory.values) {
        rows.add(cat);
        rows.addAll(FilmStockCatalog.byCategory(cat));
      }
    } else {
      rows.addAll(FilmStockCatalog.byCategory(_filter!));
    }

    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(GlRadius.lg),
        ),
        side: BorderSide(color: p.lineStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.only(
          left: safe.left,
          right: safe.right,
          bottom: safe.bottom,
        ),
        child: Column(
          children: <Widget>[
            const GlSheetHandle(bottomMargin: 0),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                GlSpace.lg,
                GlSpace.xs,
                GlSpace.xs,
                GlSpace.xs,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.filmPickStockTitle,
                      style: GlType.section.copyWith(color: p.ink),
                    ),
                  ),
                  GlIconButton(
                    icon: Icons.close,
                    tooltip: l10n.cancel,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                GlSpace.lg,
                0,
                GlSpace.lg,
                GlSpace.md,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: GlSpace.sm,
                  runSpacing: GlSpace.xs,
                  children: <Widget>[
                    GlChoicePill(
                      label: l10n.filmCategoryAll,
                      selected: _filter == null,
                      onTap: () => setState(() => _filter = null),
                    ),
                    for (final FilmStockCategory cat
                        in FilmStockCategory.values)
                      GlChoicePill(
                        label: filmStockCategoryLabel(l10n, cat),
                        selected: _filter == cat,
                        onTap: () => setState(() => _filter = cat),
                      ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: p.line),
            Expanded(
              child: ListView.separated(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(
                  horizontal: GlSpace.md,
                  vertical: GlSpace.sm,
                ),
                itemCount: rows.length,
                separatorBuilder: (BuildContext _, int _) =>
                    const SizedBox(height: GlSpace.xs),
                itemBuilder: (BuildContext context, int index) {
                  final Object row = rows[index];
                  if (row is FilmStockCategory) {
                    return Semantics(
                      header: true,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          GlSpace.xs,
                          index == 0 ? GlSpace.xxs : GlSpace.sm,
                          GlSpace.xs,
                          GlSpace.xxs,
                        ),
                        child: Text(
                          filmStockCategoryLabel(l10n, row),
                          style: GlType.micro.copyWith(
                            color: p.ink3,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  }
                  final FilmStockSpec spec = row as FilmStockSpec;
                  final bool active = spec.id == widget.selected;
                  return Semantics(
                    button: true,
                    selected: active,
                    onTap: () => widget.onSelected(spec.id),
                    excludeSemantics: true,
                    label: spec.displayName,
                    child: Material(
                      color: active ? p.accentSoft : p.raised,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(GlRadius.md),
                        side: BorderSide(
                          color: active ? p.accent : p.lineSoft,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => widget.onSelected(spec.id),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 52),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: GlSpace.md,
                              vertical: GlSpace.sm,
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    spec.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GlType.body.copyWith(
                                      color: active ? p.accentText : p.ink,
                                      fontWeight: active
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                                if (active) ...<Widget>[
                                  const SizedBox(width: GlSpace.sm),
                                  Icon(Icons.check, size: 18, color: p.accent),
                                ],
                                const SizedBox(width: GlSpace.sm),
                                FilmBoxBadge(spec: spec, width: 38, height: 24),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
