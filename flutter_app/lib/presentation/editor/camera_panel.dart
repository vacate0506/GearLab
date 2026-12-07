import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/catalog.dart';
import '../../domain/models.dart';
import '../../l10n/generated/app_localizations.dart';
import 'camera_search.dart';
import 'editor_controller.dart';

/// Opens the full camera body picker.
///
/// Desktop uses a wide centered modal with a 4-column brand-grouped grid.
/// Touch / compact viewports open a 90%-height bottom sheet with a vertical
/// left brand rail and a 2-column right grid so the entire catalog stays
/// comfortably browsable without clipping the bottom row.
Future<void> showCameraPanel(
  BuildContext context,
  GearLabController controller,
) {
  final bool compact = context.isCompactLayout;
  if (compact) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        final double screenHeight = MediaQuery.sizeOf(sheetContext).height;
        final double keyboardInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
        final double avail = math.max(0.0, screenHeight - keyboardInset);
        final double target = avail * (keyboardInset > 0 ? 0.94 : 0.90);
        final double sheetHeight = avail <= 220.0
            ? avail
            : target.clamp(220.0, avail * 0.96);
        return Padding(
          padding: EdgeInsets.only(bottom: keyboardInset),
          child: SizedBox(
            height: sheetHeight,
            child: CameraPanel(
              controller: controller,
              autofocusSearch: false,
              compactSheet: true,
            ),
          ),
        );
      },
    );
  }
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) => CameraPanel(
      controller: controller,
      autofocusSearch: !context.isTouchPlatform,
    ),
  );
}

class CameraPanel extends StatefulWidget {
  const CameraPanel({
    super.key,
    required this.controller,
    this.autofocusSearch = true,
    this.compactSheet = false,
  });

  final GearLabController controller;
  final bool autofocusSearch;
  final bool compactSheet;

  @override
  State<CameraPanel> createState() => _CameraPanelState();
}

class _CameraPanelState extends State<CameraPanel> {
  static const String _recentKey = '__recent';
  static const String _favoriteKey = '__favorites';
  static const String _digitalKey = '__digital';
  static const String _filmKey = '__film';

  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();

  // Desktop modal separates category (All / Digital / Film) from brand /
  // personal bucket filters to avoid an unstructured 19-chip wall.
  String _desktopCategory = '';
  String _filter = '';

  // Compact / Android sheet splits category (top segmented bar) and brand
  // selection (left vertical rail) so both stay one tap away.
  String _compactCategory = '';
  String _compactBrand = '';

  String _query = '';

  @override
  void initState() {
    super.initState();
    if (!widget.autofocusSearch) return;
    // Land in the search box so a query can be typed straight away.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchFocus.dispose();
    _search.dispose();
    super.dispose();
  }

  void _setDesktopCategory(String value) {
    if (_desktopCategory == value) return;
    setState(() {
      _desktopCategory = value;
      if (_filter.isNotEmpty &&
          _filter != _recentKey &&
          _filter != _favoriteKey) {
        final bool exists = _categoryPool(
          value,
        ).any((CameraTemplate t) => t.brand == _filter);
        if (!exists) _filter = '';
      }
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _setFilter(String value) {
    final String next = _filter == value ? '' : value;
    setState(() => _filter = next);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _setCompactCategory(String value) {
    if (_compactCategory == value) return;
    setState(() {
      _compactCategory = value;
      // Reset brand filter if the previously selected brand is absent from the
      // new category (e.g. switching from LUMIX to Film cameras).
      if (_compactBrand.isNotEmpty &&
          _compactBrand != _recentKey &&
          _compactBrand != _favoriteKey) {
        final bool existsInCategory = _categoryPool(
          value,
        ).any((CameraTemplate t) => t.brand == _compactBrand);
        if (!existsInCategory) {
          _compactBrand = '';
        }
      }
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _setCompactBrand(String value) {
    if (_compactBrand == value) return;
    setState(() => _compactBrand = value);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Iterable<CameraTemplate> _categoryPool(String category) {
    switch (category) {
      case _digitalKey:
        return CameraCatalog.all.where((CameraTemplate t) => !t.isFilm);
      case _filmKey:
        return CameraCatalog.all.where((CameraTemplate t) => t.isFilm);
      default:
        return CameraCatalog.all;
    }
  }

  Map<String, String> _aliases(AppLocalizations l10n) => <String, String>{
    'FUJIFILM': l10n.cameraAliasFujifilm,
    'NIKON': l10n.cameraAliasNikon,
    'CANON': l10n.cameraAliasCanon,
    'SONY': l10n.cameraAliasSony,
    'LUMIX': l10n.cameraAliasLumix,
    'RICOH': l10n.cameraAliasRicoh,
    'OLYMPUS': l10n.cameraAliasOlympus,
    'OM SYSTEM': l10n.cameraAliasOmSystem,
    'CONTAX': l10n.cameraAliasContax,
    'LEICA': l10n.cameraAliasLeica,
    'PENTAX': l10n.cameraAliasPentax,
    'ROLLEI': l10n.cameraAliasRollei,
    'HASSELBLAD': l10n.cameraAliasHasselblad,
    'MINOLTA': l10n.cameraAliasMinolta,
  };

  List<CameraTemplate> _desktopItems(
    List<String> recent,
    List<String> favorites,
    AppLocalizations l10n,
  ) {
    final List<CameraTemplate> pool = _categoryPool(
      _desktopCategory,
    ).toList(growable: false);
    final Map<String, CameraTemplate> index = <String, CameraTemplate>{
      for (final CameraTemplate template in pool) template.id: template,
    };
    Iterable<CameraTemplate> list;
    switch (_filter) {
      case _recentKey:
        list = recent.map((String id) => index[id]).whereType<CameraTemplate>();
      case _favoriteKey:
        list = favorites
            .map((String id) => index[id])
            .whereType<CameraTemplate>();
      case '':
        list = pool;
      default:
        list = pool.where(
          (CameraTemplate template) => template.brand == _filter,
        );
    }
    return searchCameras(list, _query, aliases: _aliases(l10n));
  }

  List<CameraTemplate> _compactItems(
    List<CameraTemplate> categoryItems,
    List<String> recent,
    List<String> favorites,
    AppLocalizations l10n,
  ) {
    final Map<String, CameraTemplate> index = <String, CameraTemplate>{
      for (final CameraTemplate template in categoryItems) template.id: template,
    };
    Iterable<CameraTemplate> list;
    switch (_compactBrand) {
      case _recentKey:
        list = recent.map((String id) => index[id]).whereType<CameraTemplate>();
      case _favoriteKey:
        list = favorites
            .map((String id) => index[id])
            .whereType<CameraTemplate>();
      case '':
        list = categoryItems;
      default:
        list = categoryItems.where(
          (CameraTemplate template) => template.brand == _compactBrand,
        );
    }
    return searchCameras(list, _query, aliases: _aliases(l10n));
  }

  Widget _buildCard({
    required CameraTemplate template,
    required List<String> favorites,
    required AppLocalizations l10n,
    required bool showBrand,
    required double stageHeight,
  }) {
    final bool isFavorite = favorites.contains(template.id);
    return _PanelCard(
      template: template,
      favorite: isFavorite,
      selected: widget.controller.currentStyle.cameraId == template.id,
      showBrand: showBrand,
      stageHeight: stageHeight,
      favoriteTooltip: isFavorite
          ? l10n.unfavoriteCamera
          : l10n.favoriteCamera,
      finishLabel: switch (template.finish) {
        CameraFinish.black => l10n.cameraFinishBlack,
        CameraFinish.silver => l10n.cameraFinishSilver,
        null => null,
      },
      onTap: () {
        widget.controller.setCamera(template.id);
        Navigator.pop(context);
      },
      onToggleFavorite: () =>
          widget.controller.toggleFavoriteCamera(template.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compactSheet) {
      return _buildCompactSheet(context);
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth < GlBreakpoint.compact) {
          return _buildCompactSheet(context);
        }
        return _buildDesktopDialog(context);
      },
    );
  }

  Widget _buildCompactSheet(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        widget.controller.recentCameras,
        widget.controller.favoriteCameras,
      ]),
      builder: (BuildContext context, Widget? child) {
        final List<String> recent = widget.controller.recentCameras.value;
        final List<String> favorites = widget.controller.favoriteCameras.value;
        final List<CameraTemplate> categoryItems = _categoryPool(
          _compactCategory,
        ).toList(growable: false);
        final Set<String> categoryIds = <String>{
          for (final CameraTemplate item in categoryItems) item.id,
        };
        final int recentCount = recent
            .where((String id) => categoryIds.contains(id))
            .length;
        final int favoriteCount = favorites
            .where((String id) => categoryIds.contains(id))
            .length;

        final Map<String, int> brandCounts = <String, int>{};
        for (final CameraTemplate item in categoryItems) {
          brandCounts[item.brand] = (brandCounts[item.brand] ?? 0) + 1;
        }
        final List<String> availableBrands = _brands
            .where((String brand) => (brandCounts[brand] ?? 0) > 0)
            .toList(growable: false);

        final List<CameraTemplate> items = _compactItems(
          categoryItems,
          recent,
          favorites,
          l10n,
        );
        final bool groupedByBrand = _compactBrand.isEmpty && _query.isEmpty;
        final bool showCardBrand =
            _compactBrand == _recentKey ||
            _compactBrand == _favoriteKey ||
            _query.isNotEmpty;

        const double stageHeight = 64;
        final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final double textBudget =
            (showCardBrand ? 54.0 : 42.0) * math.max(1.0, textScale);
        final double mainAxisExtent = stageHeight + textBudget;
        final SliverGridDelegateWithFixedCrossAxisCount gridDelegate =
            SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: mainAxisExtent,
              crossAxisSpacing: GlSpace.sm,
              mainAxisSpacing: GlSpace.sm,
            );

        final List<Widget> slivers = <Widget>[];
        if (groupedByBrand) {
          bool firstSection = true;
          for (final String brand in availableBrands) {
            final List<CameraTemplate> group = items
                .where((CameraTemplate item) => item.brand == brand)
                .toList(growable: false);
            if (group.isEmpty) continue;
            slivers.add(
              SliverToBoxAdapter(
                child: _BrandSectionHeader(
                  brand: brand,
                  count: group.length,
                  topPadding: firstSection ? 0 : GlSpace.md,
                ),
              ),
            );
            slivers.add(
              SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (BuildContext context, int index) {
                    return _buildCard(
                      template: group[index],
                      favorites: favorites,
                      l10n: l10n,
                      showBrand: false,
                      stageHeight: stageHeight,
                    );
                  },
                  childCount: group.length,
                ),
                gridDelegate: gridDelegate,
              ),
            );
            firstSection = false;
          }
        } else {
          slivers.add(
            SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (BuildContext context, int index) {
                  return _buildCard(
                    template: items[index],
                    favorites: favorites,
                    l10n: l10n,
                    showBrand: showCardBrand,
                    stageHeight: stageHeight,
                  );
                },
                childCount: items.length,
              ),
              gridDelegate: gridDelegate,
            ),
          );
        }

        return Material(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(GlRadius.lg + 4),
          ),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints sheetBounds) {
              final bool tightHeight = sheetBounds.maxHeight < 220;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (!tightHeight) ...<Widget>[
                    // Top drag grabber
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(top: 8, bottom: 4),
                        decoration: BoxDecoration(
                          color: p.lineStrong,
                          borderRadius: BorderRadius.circular(GlRadius.pill),
                        ),
                      ),
                    ),
                    // Compact single-line header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 2, 10, 6),
                      child: Row(
                        children: <Widget>[
                          Text(
                            l10n.sectionCamera,
                            style: GlType.paneTitle.copyWith(color: p.ink),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: p.sunken,
                              borderRadius: BorderRadius.circular(
                                GlRadius.pill,
                              ),
                            ),
                            child: Text(
                              items.length.toString(),
                              style: GlType.numeric.copyWith(
                                fontSize: 11,
                                color: p.ink3,
                              ),
                            ),
                          ),
                          const Spacer(),
                          GlIconButton(
                            icon: Icons.close,
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).closeButtonLabel,
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                  // Search box
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      12,
                      tightHeight ? 8 : 0,
                      12,
                      0,
                    ),
                    child: GlTextField(
                      controller: _search,
                      focusNode: _searchFocus,
                      hint: l10n.cameraSearchHint,
                      semanticLabel: l10n.cameraSearchHint,
                      onChanged: (String value) =>
                          setState(() => _query = value.trim()),
                    ),
                  ),
                  if (!tightHeight) ...<Widget>[
                    const SizedBox(height: 8),
                    // Top 3-way category segmented bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: GlSegmentedControl<String>(
                        value: _compactCategory,
                        options: <GlSegmentedOption<String>>[
                          GlSegmentedOption<String>(
                            value: '',
                            label: l10n.filterAll,
                          ),
                          GlSegmentedOption<String>(
                            value: _digitalKey,
                            label: l10n.cameraCategoryDigital,
                          ),
                          GlSegmentedOption<String>(
                            value: _filmKey,
                            label: l10n.cameraCategoryFilm,
                          ),
                        ],
                        onChanged: _setCompactCategory,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Divider(height: 1, thickness: 1, color: p.lineSoft),
                  // Split body: Left vertical brand rail + Right 2-column grid
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Container(
                          width: 82,
                          decoration: BoxDecoration(
                            color: p.sunken,
                            border: Border(right: BorderSide(color: p.lineSoft)),
                          ),
                          child: ListView(
                            padding: EdgeInsets.only(
                              top: 4,
                              bottom: 28 + bottomInset,
                            ),
                            children: <Widget>[
                              _BrandRailItem(
                                label: l10n.filterAll,
                                selected: _compactBrand.isEmpty,
                                onTap: () => _setCompactBrand(''),
                              ),
                              if (recentCount > 0)
                                _BrandRailItem(
                                  label: l10n.filterRecent,
                                  icon: Icons.history,
                                  selected: _compactBrand == _recentKey,
                                  onTap: () => _setCompactBrand(_recentKey),
                                ),
                              if (favoriteCount > 0)
                                _BrandRailItem(
                                  label: l10n.filterFavorites,
                                  icon: Icons.star_rounded,
                                  selected: _compactBrand == _favoriteKey,
                                  onTap: () => _setCompactBrand(_favoriteKey),
                                ),
                              for (final String brand in availableBrands)
                                _BrandRailItem(
                                  label: brand,
                                  selected: _compactBrand == brand,
                                  onTap: () => _setCompactBrand(brand),
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: items.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(GlSpace.lg),
                                    child: Text(
                                      l10n.noCameraMatch,
                                      style: GlType.caption.copyWith(
                                        color: p.ink3,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                )
                              : CustomScrollView(
                                  controller: _scrollController,
                                  slivers: <Widget>[
                                    SliverPadding(
                                      padding: EdgeInsets.fromLTRB(
                                        8,
                                        8,
                                        8,
                                        28 + bottomInset,
                                      ),
                                      sliver: SliverMainAxisGroup(
                                        slivers: slivers,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildDesktopDialog(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool touch = context.isTouchPlatform;
    return GlDialogFrame(
      title: l10n.sectionCamera,
      description: l10n.cameraPanelNote,
      maxWidth: 640,
      onClose: () => Navigator.pop(context),
      actions: <Widget>[
        GlButton(
          label: l10n.done,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          widget.controller.recentCameras,
          widget.controller.favoriteCameras,
        ]),
        builder: (BuildContext context, Widget? child) {
          final List<String> recent = widget.controller.recentCameras.value;
          final List<String> favorites =
              widget.controller.favoriteCameras.value;
          final List<CameraTemplate> pool = _categoryPool(
            _desktopCategory,
          ).toList(growable: false);
          final Set<String> poolIds = <String>{
            for (final CameraTemplate item in pool) item.id,
          };
          final int favoriteCount = favorites
              .where((String id) => poolIds.contains(id))
              .length;
          final int recentCount = recent
              .where((String id) => poolIds.contains(id))
              .length;
          final List<String> availableBrands = _brands
              .where(
                (String brand) =>
                    pool.any((CameraTemplate item) => item.brand == brand),
              )
              .toList(growable: false);
          final List<CameraTemplate> items = _desktopItems(
            recent,
            favorites,
            l10n,
          );
          final bool groupedByBrand = _filter.isEmpty && _query.isEmpty;
          final bool showCardBrand =
              _filter == _recentKey ||
              _filter == _favoriteKey ||
              _query.isNotEmpty;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              GlTextField(
                controller: _search,
                focusNode: _searchFocus,
                hint: l10n.cameraSearchHint,
                onChanged: (String value) =>
                    setState(() => _query = value.trim()),
              ),
              const SizedBox(height: GlSpace.md),
              Row(
                children: <Widget>[
                  Expanded(
                    child: GlSegmentedControl<String>(
                      value: _desktopCategory,
                      options: <GlSegmentedOption<String>>[
                        GlSegmentedOption<String>(
                          value: '',
                          label: l10n.filterAll,
                        ),
                        GlSegmentedOption<String>(
                          value: _digitalKey,
                          label: l10n.cameraCategoryDigital,
                        ),
                        GlSegmentedOption<String>(
                          value: _filmKey,
                          label: l10n.cameraCategoryFilm,
                        ),
                      ],
                      onChanged: _setDesktopCategory,
                    ),
                  ),
                  if (favoriteCount > 0) ...<Widget>[
                    const SizedBox(width: GlSpace.sm),
                    _FilterChip(
                      label: '${l10n.filterFavorites} $favoriteCount',
                      icon: Icons.star_rounded,
                      selected: _filter == _favoriteKey,
                      onTap: () => _setFilter(_favoriteKey),
                    ),
                  ],
                  if (recentCount > 0) ...<Widget>[
                    const SizedBox(width: GlSpace.xs + 2),
                    _FilterChip(
                      label: '${l10n.filterRecent} $recentCount',
                      icon: Icons.history,
                      selected: _filter == _recentKey,
                      onTap: () => _setFilter(_recentKey),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: GlSpace.sm),
              Wrap(
                spacing: GlSpace.xs + 2,
                runSpacing: GlSpace.xs + 2,
                children: <Widget>[
                  for (final String brand in availableBrands)
                    _FilterChip(
                      label: brand,
                      selected: _filter == brand,
                      onTap: () => _setFilter(brand),
                    ),
                ],
              ),
              const SizedBox(height: GlSpace.md),
              SizedBox(
                height: (MediaQuery.sizeOf(context).height * 0.54).clamp(
                  260.0,
                  400.0,
                ),
                child: items.isEmpty
                    ? Center(
                        child: Text(
                          l10n.noCameraMatch,
                          style: GlType.caption.copyWith(color: p.ink3),
                        ),
                      )
                    : LayoutBuilder(
                        builder:
                            (BuildContext context, BoxConstraints constraints) {
                              final bool compactGrid =
                                  constraints.maxWidth <
                                  GlBreakpoint.narrowModal;
                              final int crossAxisCount = compactGrid ? 2 : 4;
                              final double stageHeight = compactGrid ? 62 : 66;
                              final double textScale =
                                  MediaQuery.textScalerOf(context).scale(1.0);
                              final double mainAxisExtent =
                                  stageHeight +
                                  (showCardBrand ? 54.0 : 42.0) *
                                      math.max(1.0, textScale);

                              final SliverGridDelegateWithFixedCrossAxisCount
                              gridDelegate =
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: crossAxisCount,
                                    mainAxisExtent: mainAxisExtent,
                                    crossAxisSpacing: GlSpace.sm,
                                    mainAxisSpacing: GlSpace.sm,
                                  );

                              final List<Widget> slivers = <Widget>[];
                              if (groupedByBrand) {
                                bool firstSection = true;
                                for (final String brand in _brands) {
                                  final List<CameraTemplate> group = items
                                      .where(
                                        (CameraTemplate item) =>
                                            item.brand == brand,
                                      )
                                      .toList(growable: false);
                                  if (group.isEmpty) continue;
                                  slivers.add(
                                    SliverToBoxAdapter(
                                      child: _BrandSectionHeader(
                                        brand: brand,
                                        count: group.length,
                                        topPadding: firstSection
                                            ? 0
                                            : GlSpace.lg,
                                      ),
                                    ),
                                  );
                                  slivers.add(
                                    SliverGrid(
                                      delegate: SliverChildBuilderDelegate(
                                        (BuildContext context, int index) {
                                          return _buildCard(
                                            template: group[index],
                                            favorites: favorites,
                                            l10n: l10n,
                                            showBrand: false,
                                            stageHeight: stageHeight,
                                          );
                                        },
                                        childCount: group.length,
                                      ),
                                      gridDelegate: gridDelegate,
                                    ),
                                  );
                                  firstSection = false;
                                }
                              } else {
                                slivers.add(
                                  SliverGrid(
                                    delegate: SliverChildBuilderDelegate(
                                      (BuildContext context, int index) {
                                        return _buildCard(
                                          template: items[index],
                                          favorites: favorites,
                                          l10n: l10n,
                                          showBrand: showCardBrand,
                                          stageHeight: stageHeight,
                                        );
                                      },
                                      childCount: items.length,
                                    ),
                                    gridDelegate: gridDelegate,
                                  ),
                                );
                              }
                              slivers.add(
                                const SliverToBoxAdapter(
                                  child: SizedBox(height: GlSpace.xs),
                                ),
                              );

                              return Scrollbar(
                                controller: _scrollController,
                                thumbVisibility: !touch,
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: touch ? 0 : GlSpace.md,
                                  ),
                                  child: ScrollConfiguration(
                                    behavior: ScrollConfiguration.of(
                                      context,
                                    ).copyWith(scrollbars: false),
                                    child: CustomScrollView(
                                      controller: _scrollController,
                                      slivers: slivers,
                                    ),
                                  ),
                                ),
                              );
                            },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  static final List<String> _brands = <String>[
    ...<String>{
      for (final CameraTemplate template in CameraCatalog.all) template.brand,
    },
  ];
}

class _BrandRailItem extends StatelessWidget {
  const _BrandRailItem({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: label,
      child: Material(
        color: selected ? p.surface : Colors.transparent,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(
              minHeight: context.density.touch ? 48 : 42,
            ),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: selected ? p.accent : Colors.transparent,
                  width: 3,
                ),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(
                    icon,
                    size: 11,
                    color: selected ? p.accentText : p.ink3,
                  ),
                  const SizedBox(width: 2),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GlType.caption.copyWith(
                      fontSize: 10.5,
                      color: selected ? p.accentText : p.ink2,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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

class _BrandSectionHeader extends StatelessWidget {
  const _BrandSectionHeader({
    required this.brand,
    required this.count,
    required this.topPadding,
  });

  final String brand;
  final int count;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    return Padding(
      padding: EdgeInsets.only(top: topPadding, bottom: GlSpace.sm),
      child: Row(
        children: <Widget>[
          Text(
            brand,
            style: GlType.label.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: p.ink2,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: p.sunken,
              borderRadius: BorderRadius.circular(GlRadius.xs),
            ),
            child: Text(
              count.toString(),
              style: GlType.numeric.copyWith(fontSize: 10.5, color: p.ink3),
            ),
          ),
          const SizedBox(width: GlSpace.sm),
          Expanded(child: Container(height: 1, color: p.lineSoft)),
        ],
      ),
    );
  }
}

class _FilterChip extends StatefulWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  State<_FilterChip> createState() => _FilterChipState();
}

class _FilterChipState extends State<_FilterChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final Color border = widget.selected
        ? p.accent
        : (_hover ? p.lineStrong : p.line);
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Material(
          color: widget.selected ? p.accentSoft : p.raised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GlRadius.pill),
            side: BorderSide(color: border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(GlRadius.pill),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: touch ? 48 : 26),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: touch ? 12 : 10,
                  vertical: touch ? 8 : 3,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (widget.icon != null) ...<Widget>[
                      Icon(
                        widget.icon,
                        size: 12,
                        color: widget.selected ? p.accentText : p.ink3,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      widget.label,
                      style: GlType.caption.copyWith(
                        color: widget.selected ? p.accentText : p.ink2,
                        fontWeight: widget.selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PanelCard extends StatefulWidget {
  const _PanelCard({
    required this.template,
    required this.selected,
    required this.favorite,
    required this.showBrand,
    required this.stageHeight,
    required this.favoriteTooltip,
    required this.finishLabel,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final CameraTemplate template;
  final bool selected;
  final bool favorite;
  final bool showBrand;
  final double stageHeight;
  final String favoriteTooltip;
  final String? finishLabel;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  State<_PanelCard> createState() => _PanelCardState();
}

class _PanelCardState extends State<_PanelCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.isTouchPlatform;
    final bool showStar = _hover || widget.favorite || touch;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GlCameraCard(
        assetPath: widget.template.asset,
        brand: widget.template.brand,
        model: widget.template.model,
        selected: widget.selected,
        width: double.infinity,
        stageHeight: widget.stageHeight,
        showBrand: widget.showBrand,
        finishBadge: widget.finishLabel == null
            ? null
            : GlCameraFinishBadge(
                label: widget.finishLabel!,
                silver: widget.template.finish == CameraFinish.silver,
              ),
        trailingOverlay: AnimatedOpacity(
          opacity: showStar
              ? (widget.favorite || _hover ? 1.0 : 0.68)
              : 0.0,
          duration: context.glDuration(GlDuration.fast),
          child: IgnorePointer(
            ignoring: !showStar,
            child: Semantics(
              button: true,
              selected: widget.favorite,
              label: widget.favoriteTooltip,
              child: Tooltip(
                message: widget.favoriteTooltip,
                waitDuration: const Duration(milliseconds: 400),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onToggleFavorite,
                    child: SizedBox(
                      width: touch ? 48 : 24,
                      height: touch ? 48 : 24,
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          width: touch ? 24 : 20,
                          height: touch ? 24 : 20,
                          decoration: BoxDecoration(
                            color: p.raised.withValues(alpha: 0.94),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: widget.favorite ? p.accent : p.line,
                            ),
                          ),
                          child: Icon(
                            widget.favorite
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            size: touch ? 15 : 13,
                            color: widget.favorite ? p.accent : p.ink3,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        onTap: widget.onTap,
      ),
    );
  }
}
