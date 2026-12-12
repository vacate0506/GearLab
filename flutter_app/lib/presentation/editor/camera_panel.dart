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
/// left brand rail and a 2-column right grid.
Future<void> showCameraPanel(
  BuildContext context,
  GearLabController controller,
) async {
  FocusManager.instance.primaryFocus?.unfocus();
  final String? pickedId;
  if (context.useTouchSheet) {
    pickedId = await showModalBottomSheet<String>(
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
              onSelected: (String id) {
                FocusManager.instance.primaryFocus?.unfocus();
                Navigator.of(sheetContext).pop(id);
              },
            ),
          ),
        );
      },
    );
  } else {
    pickedId = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => CameraPanel(
        controller: controller,
        autofocusSearch: false,
        onSelected: (String id) {
          FocusManager.instance.primaryFocus?.unfocus();
          Navigator.of(dialogContext).pop(id);
        },
      ),
    );
  }
  // Apply camera selection after the modal route has cleanly popped so
  // Windows IME teardown and dialog fade-out never race against stage
  // rebuilds or GPU texture eviction.
  if (pickedId != null) {
    controller.setCamera(pickedId);
  }
}

class CameraPanel extends StatefulWidget {
  const CameraPanel({
    super.key,
    required this.controller,
    this.autofocusSearch = false,
    this.compactSheet = false,
    this.onSelected,
  });

  final GearLabController controller;
  final bool autofocusSearch;
  final bool compactSheet;
  final ValueChanged<String>? onSelected;

  @override
  State<CameraPanel> createState() => _CameraPanelState();
}

class _CameraPanelState extends State<CameraPanel> {
  static const String _recentKey = '__recent';
  static const String _favoriteKey = '__favorites';
  static const String _digitalKey = '__digital';
  static const String _filmKey = '__film';

  static final List<String> _brands = <String>[
    ...<String>{
      for (final CameraTemplate template in CameraCatalog.all) template.brand,
    },
  ];

  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();

  String _category = '';
  String _brand = '';
  String _query = '';
  bool _dismissed = false;

  void _closeDialog() {
    if (_dismissed || !mounted) return;
    if (Navigator.canPop(context)) {
      _dismissed = true;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.maybePop(context);
  }

  @override
  void initState() {
    super.initState();
    if (!widget.autofocusSearch) return;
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

  void _resetScroll() {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  void _setCategory(String value) {
    if (_category == value) return;
    setState(() {
      _category = value;
      if (_brand.isNotEmpty && _brand != _recentKey && _brand != _favoriteKey) {
        final bool exists = _categoryPool(
          value,
        ).any((CameraTemplate t) => t.brand == _brand);
        if (!exists) _brand = '';
      }
    });
    _resetScroll();
  }

  void _setBrand(String value, {bool toggle = false}) {
    final String next = toggle && _brand == value ? '' : value;
    if (_brand == next) return;
    setState(() => _brand = next);
    _resetScroll();
  }

  Iterable<CameraTemplate> _categoryPool(String category) => switch (category) {
    _digitalKey => CameraCatalog.all.where((CameraTemplate t) => !t.isFilm),
    _filmKey => CameraCatalog.all.where((CameraTemplate t) => t.isFilm),
    _ => CameraCatalog.all,
  };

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

  List<CameraTemplate> _filteredItems(
    List<CameraTemplate> pool,
    List<String> recent,
    List<String> favorites,
    AppLocalizations l10n,
  ) {
    final Map<String, CameraTemplate> index = <String, CameraTemplate>{
      for (final CameraTemplate t in pool) t.id: t,
    };
    final Iterable<CameraTemplate> list = switch (_brand) {
      _recentKey => recent.map((String id) => index[id]).whereType<CameraTemplate>(),
      _favoriteKey =>
        favorites.map((String id) => index[id]).whereType<CameraTemplate>(),
      '' => pool,
      _ => pool.where((CameraTemplate t) => t.brand == _brand),
    };
    return searchCameras(list, _query, aliases: _aliases(l10n));
  }

  Widget _buildCategoryControl(AppLocalizations l10n) =>
      GlSegmentedControl<String>(
        value: _category,
        options: <GlSegmentedOption<String>>[
          GlSegmentedOption<String>(value: '', label: l10n.filterAll),
          GlSegmentedOption<String>(
            value: _digitalKey,
            label: l10n.cameraCategoryDigital,
          ),
          GlSegmentedOption<String>(
            value: _filmKey,
            label: l10n.cameraCategoryFilm,
          ),
        ],
        onChanged: _setCategory,
      );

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
        CameraFinish.green => l10n.cameraFinishGreen,
        CameraFinish.white => l10n.cameraFinishWhite,
        CameraFinish.orange => l10n.cameraFinishOrange,
        null => null,
      },
      onTap: () {
        if (_dismissed || !mounted) return;
        final ValueChanged<String>? handler = widget.onSelected;
        final bool willPop = handler != null || Navigator.canPop(context);
        if (willPop) _dismissed = true;
        if (handler != null) {
          handler(template.id);
        } else {
          FocusManager.instance.primaryFocus?.unfocus();
          widget.controller.setCamera(template.id);
          Navigator.maybePop(context);
        }
      },
      onToggleFavorite: () {
        if (_dismissed || !mounted) return;
        widget.controller.toggleFavoriteCamera(template.id);
      },
    );
  }

  List<Widget> _buildCameraSlivers({
    required List<CameraTemplate> items,
    required List<String> brands,
    required List<String> favorites,
    required AppLocalizations l10n,
    required bool groupedByBrand,
    required bool showCardBrand,
    required int crossAxisCount,
    required double stageHeight,
    required double sectionGap,
    required double textScale,
  }) {
    final double mainAxisExtent =
        stageHeight + (showCardBrand ? 54.0 : 42.0) * math.max(1.0, textScale);
    final SliverGridDelegateWithFixedCrossAxisCount delegate =
        SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          mainAxisExtent: mainAxisExtent,
          crossAxisSpacing: GlSpace.sm,
          mainAxisSpacing: GlSpace.sm,
        );

    SliverGrid gridFor(List<CameraTemplate> list, bool showBrand) => SliverGrid(
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int i) => _buildCard(
          template: list[i],
          favorites: favorites,
          l10n: l10n,
          showBrand: showBrand,
          stageHeight: stageHeight,
        ),
        childCount: list.length,
      ),
      gridDelegate: delegate,
    );

    if (!groupedByBrand) return <Widget>[gridFor(items, showCardBrand)];

    final List<Widget> slivers = <Widget>[];
    bool first = true;
    for (final String brand in brands) {
      final List<CameraTemplate> group = items
          .where((CameraTemplate item) => item.brand == brand)
          .toList(growable: false);
      if (group.isEmpty) continue;
      slivers.add(
        SliverToBoxAdapter(
          child: _BrandSectionHeader(
            brand: brand,
            count: group.length,
            topPadding: first ? 0 : sectionGap,
          ),
        ),
      );
      slivers.add(gridFor(group, false));
      first = false;
    }
    return slivers;
  }

  ({
    List<String> favorites,
    int recentCount,
    int favoriteCount,
    List<String> availableBrands,
    List<CameraTemplate> items,
    bool groupedByBrand,
    bool showCardBrand,
  })
  _computeViewState(AppLocalizations l10n) {
    final List<String> recent = widget.controller.recentCameras.value;
    final List<String> favorites = widget.controller.favoriteCameras.value;
    final List<CameraTemplate> pool = _categoryPool(
      _category,
    ).toList(growable: false);
    final Set<String> poolIds = <String>{for (final CameraTemplate t in pool) t.id};
    final Set<String> presentBrands = <String>{
      for (final CameraTemplate t in pool) t.brand,
    };
    return (
      favorites: favorites,
      recentCount: recent.where(poolIds.contains).length,
      favoriteCount: favorites.where(poolIds.contains).length,
      availableBrands: _brands.where(presentBrands.contains).toList(growable: false),
      items: _filteredItems(pool, recent, favorites, l10n),
      groupedByBrand: _brand.isEmpty && _query.isEmpty,
      showCardBrand:
          _brand == _recentKey || _brand == _favoriteKey || _query.isNotEmpty,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget body = AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        widget.controller.recentCameras,
        widget.controller.favoriteCameras,
      ]),
      builder: (BuildContext context, Widget? child) {
        if (widget.compactSheet || context.density.touch) {
          return _buildCompactSheet(context);
        }
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) =>
              constraints.maxWidth < GlBreakpoint.compact
              ? _buildCompactSheet(context)
              : _buildDesktopDialog(context),
        );
      },
    );
    return body;
  }

  Widget _buildCompactSheet(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final EdgeInsets pad = MediaQuery.paddingOf(context);
    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final view = _computeViewState(l10n);

    final double railWidth = (92.0 * textScale).clamp(92.0, 128.0);

    return Material(
      color: p.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(GlRadius.xl),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints sheetBounds) {
          final bool tightHeight = sheetBounds.maxHeight < 220;
          final double sheetWidth = sheetBounds.maxWidth.isFinite
              ? sheetBounds.maxWidth
              : MediaQuery.sizeOf(context).width;
          final double availGridW = sheetWidth - pad.horizontal - railWidth;
          final int compactCols = availGridW >= GlBreakpoint.compact
              ? 4
              : (availGridW >= GlBreakpoint.contactGrid4 ? 3 : 2);
          final List<Widget> slivers = _buildCameraSlivers(
            items: view.items,
            brands: view.availableBrands,
            favorites: view.favorites,
            l10n: l10n,
            groupedByBrand: view.groupedByBrand,
            showCardBrand: view.showCardBrand,
            crossAxisCount: compactCols,
            stageHeight: 64,
            sectionGap: GlSpace.md,
            textScale: textScale,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (!tightHeight) ...<Widget>[
                const GlSheetHandle(),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    14 + pad.left,
                    2,
                    10 + pad.right,
                    6,
                  ),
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
                          borderRadius: BorderRadius.circular(GlRadius.pill),
                        ),
                        child: Text(
                          view.items.length.toString(),
                          style: GlType.numericSmall.copyWith(color: p.ink3),
                        ),
                      ),
                      const Spacer(),
                      GlIconButton(
                        icon: Icons.close,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonLabel,
                        onPressed: _closeDialog,
                      ),
                    ],
                  ),
                ),
              ],
              Padding(
                padding: EdgeInsets.fromLTRB(
                  12 + pad.left,
                  tightHeight ? 8 : 0,
                  12 + pad.right,
                  0,
                ),
                child: GlTextField(
                  controller: _search,
                  focusNode: _searchFocus,
                  hint: l10n.cameraSearchHint,
                  semanticLabel: l10n.cameraSearchHint,
                  onChanged: (String v) => setState(() => _query = v.trim()),
                ),
              ),
              if (!tightHeight) ...<Widget>[
                const SizedBox(height: 8),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    12 + pad.left,
                    0,
                    12 + pad.right,
                    0,
                  ),
                  child: _buildCategoryControl(l10n),
                ),
              ],
              const SizedBox(height: 8),
              Divider(height: 1, thickness: 1, color: p.lineSoft),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: pad.left, right: pad.right),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Container(
                        width: railWidth,
                        decoration: BoxDecoration(
                          color: p.sunken,
                          border: Border(right: BorderSide(color: p.lineSoft)),
                        ),
                        child: ListView(
                          padding: EdgeInsets.only(
                            top: 4,
                            bottom: 28 + pad.bottom,
                          ),
                          children: <Widget>[
                            _BrandRailItem(
                              label: l10n.filterAll,
                              selected: _brand.isEmpty,
                              onTap: () => _setBrand(''),
                            ),
                            if (view.recentCount > 0)
                              _BrandRailItem(
                                label: l10n.filterRecent,
                                icon: Icons.history,
                                selected: _brand == _recentKey,
                                onTap: () => _setBrand(_recentKey),
                              ),
                            if (view.favoriteCount > 0)
                              _BrandRailItem(
                                label: l10n.filterFavorites,
                                icon: Icons.star_rounded,
                                selected: _brand == _favoriteKey,
                                onTap: () => _setBrand(_favoriteKey),
                              ),
                            for (final String brand in view.availableBrands)
                              _BrandRailItem(
                                label: brand,
                                selected: _brand == brand,
                                onTap: () => _setBrand(brand),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: view.items.isEmpty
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
                                      28 + pad.bottom,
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
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDesktopDialog(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final view = _computeViewState(l10n);

    Widget filterPill(String label, String key, {IconData? icon}) =>
        GlCompactPill(
          label: label,
          selected: _brand == key,
          outlined: true,
          icon: icon,
          iconSize: 12,
          onTap: () => _setBrand(key, toggle: true),
        );

    return GlDialogFrame(
      title: l10n.sectionCamera,
      description: l10n.cameraPanelNote,
      maxWidth: 640,
      scrollable: false,
      onClose: _closeDialog,
      actions: <Widget>[
        GlButton(
          label: l10n.done,
          onPressed: _closeDialog,
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlTextField(
            controller: _search,
            focusNode: _searchFocus,
            hint: l10n.cameraSearchHint,
            semanticLabel: l10n.cameraSearchHint,
            onChanged: (String v) => setState(() => _query = v.trim()),
          ),
          const SizedBox(height: GlSpace.md),
          Row(
            children: <Widget>[
              Expanded(child: _buildCategoryControl(l10n)),
              if (view.favoriteCount > 0) ...<Widget>[
                const SizedBox(width: GlSpace.sm),
                filterPill(
                  '${l10n.filterFavorites} ${view.favoriteCount}',
                  _favoriteKey,
                  icon: Icons.star_rounded,
                ),
              ],
              if (view.recentCount > 0) ...<Widget>[
                const SizedBox(width: GlSpace.xs + 2),
                filterPill(
                  '${l10n.filterRecent} ${view.recentCount}',
                  _recentKey,
                  icon: Icons.history,
                ),
              ],
            ],
          ),
          const SizedBox(height: GlSpace.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 96),
            child: SingleChildScrollView(
              child: Wrap(
                spacing: GlSpace.xs + 2,
                runSpacing: GlSpace.xs + 2,
                children: <Widget>[
                  for (final String brand in view.availableBrands)
                    filterPill(brand, brand),
                ],
              ),
            ),
          ),
          const SizedBox(height: GlSpace.md),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: (MediaQuery.sizeOf(context).height * 0.54).clamp(
                  260.0,
                  400.0,
                ),
              ),
              child: view.items.isEmpty
                  ? Center(
                      child: Text(
                        l10n.noCameraMatch,
                        style: GlType.caption.copyWith(color: p.ink3),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints bounds) {
                        final bool compactGrid =
                            bounds.maxWidth < GlBreakpoint.narrowModal;
                        final List<Widget> slivers = <Widget>[
                          ..._buildCameraSlivers(
                            items: view.items,
                            brands: _brands,
                            favorites: view.favorites,
                            l10n: l10n,
                            groupedByBrand: view.groupedByBrand,
                            showCardBrand: view.showCardBrand,
                            crossAxisCount: compactGrid ? 2 : 4,
                            stageHeight: compactGrid ? 62 : 66,
                            sectionGap: GlSpace.lg,
                            textScale: MediaQuery.textScalerOf(context).scale(1.0),
                          ),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: GlSpace.xs),
                          ),
                        ];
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
          ),
        ],
      ),
    );
  }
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
      onTap: onTap,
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
                    style: GlType.captionSmall.copyWith(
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
            style: GlType.captionSmall.copyWith(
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
              style: GlType.numericSmall.copyWith(color: p.ink3),
            ),
          ),
          const SizedBox(width: GlSpace.sm),
          Expanded(child: Container(height: 1, color: p.lineSoft)),
        ],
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
  bool _starFocused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final bool showStar = _hover || _starFocused || widget.favorite || touch;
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
                swatchColor: switch (widget.template.finish) {
                  CameraFinish.green => GlBackdrops.finishGreen,
                  CameraFinish.white => GlBackdrops.finishWhite,
                  CameraFinish.orange => GlBackdrops.finishOrange,
                  _ => null,
                },
              ),
        trailingOverlay: AnimatedOpacity(
          opacity: showStar
              ? (widget.favorite || _hover || _starFocused ? 1.0 : 0.68)
              : 0.0,
          duration: context.glDuration(GlDuration.fast),
          child: IgnorePointer(
            ignoring: !showStar,
            child: Semantics(
              button: true,
              selected: widget.favorite,
              excludeSemantics: true,
              onTap: widget.onToggleFavorite,
              label: widget.favoriteTooltip,
              child: Tooltip(
                message: widget.favoriteTooltip,
                waitDuration: const Duration(milliseconds: 400),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onFocusChange: (bool value) =>
                        setState(() => _starFocused = value),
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
