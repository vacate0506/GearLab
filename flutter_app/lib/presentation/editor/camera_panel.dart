import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/canvas_utils.dart' show deferDisposeImage;
import '../../domain/catalog.dart';
import '../../domain/models.dart';
import '../../l10n/generated/app_localizations.dart';
import 'camera_search.dart';
import 'custom_camera_dialog.dart';
import 'editor_controller.dart';

/// Builds the localized metallic/color finish badge for multi-finish camera
/// bodies, or `null` when [finish] is absent.
Widget? buildCameraFinishBadge(
  CameraFinish? finish,
  AppLocalizations l10n, {
  bool compact = false,
}) {
  if (finish == null) return null;
  final String label = switch (finish) {
    CameraFinish.black => l10n.cameraFinishBlack,
    CameraFinish.silver => l10n.cameraFinishSilver,
    CameraFinish.green => l10n.cameraFinishGreen,
    CameraFinish.white => l10n.cameraFinishWhite,
    CameraFinish.orange => l10n.cameraFinishOrange,
    CameraFinish.red => l10n.cameraFinishRed,
  };
  final Color? swatchColor = switch (finish) {
    CameraFinish.black || CameraFinish.silver => null,
    CameraFinish.green => GlBackdrops.finishGreen,
    CameraFinish.white => GlBackdrops.finishWhite,
    CameraFinish.orange => GlBackdrops.finishOrange,
    CameraFinish.red => GlBackdrops.finishRed,
  };
  return GlCameraFinishBadge(
    label: label,
    silver: finish == CameraFinish.silver,
    swatchColor: swatchColor,
    compact: compact,
  );
}

final Expando<bool> _cameraPanelOpenByNav = Expando<bool>('cameraPanelOpen');

/// Opens the full camera body picker.
///
/// Desktop uses a wide centered modal with a 4-column brand-grouped grid.
/// Touch / compact viewports open a 90%-height bottom sheet with a vertical
/// left brand rail and a 2-column right grid.
Future<void> showCameraPanel(
  BuildContext context,
  GearLabController controller,
) async {
  final NavigatorState nav = Navigator.of(context);
  if (_cameraPanelOpenByNav[nav] == true) return;
  _cameraPanelOpenByNav[nav] = true;
  FocusManager.instance.primaryFocus?.unfocus();
  String? pickedId;
  try {
    if (context.useTouchSheet) {
      pickedId = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (BuildContext sheetContext) {
          final double screenHeight = MediaQuery.sizeOf(sheetContext).height;
          final double keyboardInset = MediaQuery.viewInsetsOf(
            sheetContext,
          ).bottom;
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
  } finally {
    _cameraPanelOpenByNav[nav] = false;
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
  static const String _droneKey = '__drone';
  static const String _customKey = '__custom';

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
      final List<CameraTemplate> pool = _categoryPool(
        value,
      ).toList(growable: false);
      final Set<String> poolIds = <String>{
        for (final CameraTemplate t in pool) t.id,
      };
      if (_brand == _recentKey) {
        if (!widget.controller.recentCameras.value.any(poolIds.contains)) {
          _brand = '';
        }
      } else if (_brand == _favoriteKey) {
        if (!widget.controller.favoriteCameras.value.any(poolIds.contains)) {
          _brand = '';
        }
      } else if (_brand.isNotEmpty) {
        final bool exists = pool.any((CameraTemplate t) => t.brand == _brand);
        if (!exists) _brand = '';
      }
    });
    _resetScroll();
  }

  void _setBrand(String value) {
    if (_brand == value) return;
    setState(() => _brand = value);
    _resetScroll();
  }

  Iterable<CameraTemplate> _categoryPool(String category) => switch (category) {
    _digitalKey => CameraCatalog.all.where(
      (CameraTemplate t) => t.category == CameraCategory.digital,
    ),
    _filmKey => CameraCatalog.all.where(
      (CameraTemplate t) => t.category == CameraCategory.film,
    ),
    _droneKey => CameraCatalog.all.where(
      (CameraTemplate t) => t.category == CameraCategory.drone,
    ),
    _customKey => CameraCatalog.custom,
    _ => CameraCatalog.available,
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
    'SIGMA': l10n.cameraAliasSigma,
    'DJI': l10n.cameraAliasDji,
  };

  List<CameraTemplate> _filteredItems(
    List<CameraTemplate> pool,
    String activeBrand,
    List<String> recent,
    List<String> favorites,
    AppLocalizations l10n,
  ) {
    final Map<String, CameraTemplate> index = <String, CameraTemplate>{
      for (final CameraTemplate t in pool) t.id: t,
    };
    final Iterable<CameraTemplate> list = switch (activeBrand) {
      _recentKey => recent.map((String id) => index[id]).whereType<CameraTemplate>(),
      _favoriteKey =>
        favorites.map((String id) => index[id]).whereType<CameraTemplate>(),
      '' => pool,
      _ => pool.where((CameraTemplate t) => t.brand == activeBrand),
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
          if (CameraCatalog.hasDrones)
            GlSegmentedOption<String>(
              value: _droneKey,
              label: l10n.cameraCategoryDrone,
            ),
          GlSegmentedOption<String>(
            value: _customKey,
            label: l10n.cameraCategoryCustom,
          ),
        ],
        onChanged: _setCategory,
      );

  Future<void> _openCustomCameraEditor({CustomCameraTemplate? existing}) async {
    final CustomCameraTemplate? saved = await showCustomCameraDialog(
      context,
      widget.controller,
      existing: existing,
    );
    if (saved != null && mounted) {
      setState(() {
        _category = _customKey;
        _brand = '';
      });
    }
  }

  Widget _buildCard({
    required CameraTemplate template,
    required List<String> favorites,
    required AppLocalizations l10n,
    required bool showBrand,
    required double stageHeight,
  }) {
    final bool isFavorite = favorites.contains(template.id);
    final CustomCameraTemplate? customEntry = template.isCustom
        ? widget.controller.findCustomCamera(template.id)
        : null;
    return _PanelCard(
      template: template,
      favorite: isFavorite,
      selected: widget.controller.currentStyle.cameraId == template.id,
      showBrand: showBrand,
      stageHeight: stageHeight,
      favoriteTooltip: isFavorite
          ? l10n.unfavoriteCamera
          : l10n.favoriteCamera,
      finishBadge: buildCameraFinishBadge(template.finish, l10n),
      editTooltip: customEntry == null ? null : l10n.customCameraEditTooltip,
      onEdit: customEntry == null
          ? null
          : () => _openCustomCameraEditor(existing: customEntry),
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
        stageHeight + (showCardBrand ? 56.0 : 44.0) * math.max(1.0, textScale);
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
        addAutomaticKeepAlives: false,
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
    String activeBrand,
    List<String> favorites,
    int recentCount,
    int favoriteCount,
    List<String> availableBrands,
    List<CameraTemplate> categoryItems,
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
    final List<String> availableBrands = <String>[
      ...<String>{
        for (final String b in _brands)
          if (presentBrands.contains(b)) b,
        for (final CameraTemplate t in pool)
          if (!_brands.contains(t.brand) && presentBrands.contains(t.brand))
            t.brand,
      },
    ];
    final int recentCount = recent.where(poolIds.contains).length;
    final int favoriteCount = favorites.where(poolIds.contains).length;
    String activeBrand = _brand;
    if (activeBrand == _recentKey && recentCount == 0) {
      activeBrand = '';
    } else if (activeBrand == _favoriteKey && favoriteCount == 0) {
      activeBrand = '';
    } else if (activeBrand.isNotEmpty &&
        activeBrand != _recentKey &&
        activeBrand != _favoriteKey &&
        !availableBrands.contains(activeBrand)) {
      activeBrand = '';
    }
    return (
      activeBrand: activeBrand,
      favorites: favorites,
      recentCount: recentCount,
      favoriteCount: favoriteCount,
      availableBrands: availableBrands,
      categoryItems: pool,
      items: _filteredItems(pool, activeBrand, recent, favorites, l10n),
      groupedByBrand: activeBrand.isEmpty && _query.isEmpty,
      showCardBrand:
          activeBrand == _recentKey ||
          activeBrand == _favoriteKey ||
          _query.isNotEmpty,
    );
  }

  Widget _buildEmptyGridContent(AppLocalizations l10n, GlPalette p) {
    if (_category == _customKey &&
        _query.isEmpty &&
        CameraCatalog.custom.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(GlSpace.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.add_photo_alternate_outlined, size: 28, color: p.ink3),
              const SizedBox(height: GlSpace.sm),
              Text(
                l10n.customCameraEmptyTitle,
                style: GlType.bodyStrong.copyWith(color: p.ink),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: GlSpace.xs),
              Text(
                l10n.customCameraEmptyHint,
                style: GlType.caption.copyWith(color: p.ink3),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: GlSpace.md),
              GlButton(
                label: l10n.customCameraAdd,
                icon: Icons.add,
                variant: GlButtonVariant.primary,
                onPressed: () => _openCustomCameraEditor(),
              ),
            ],
          ),
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(GlSpace.lg),
        child: Text(
          l10n.noCameraMatch,
          style: GlType.caption.copyWith(color: p.ink3),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget body = AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        widget.controller.recentCameras,
        widget.controller.favoriteCameras,
        widget.controller.customCameras,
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
              if (!tightHeight)
                Padding(
                  padding: EdgeInsets.only(left: pad.left, right: pad.right),
                  child: GlSheetHeader(
                    title: l10n.sectionCamera,
                    meta: view.items.length.toString(),
                    horizontalPadding: GlSpace.md,
                    actions: <Widget>[
                      GlCompactPill(
                        label: l10n.customCameraAddShort,
                        icon: Icons.add,
                        outlined: true,
                        onTap: () => _openCustomCameraEditor(),
                      ),
                    ],
                    onClose: _closeDialog,
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  GlSpace.md + pad.left,
                  tightHeight ? GlSpace.sm : 0,
                  GlSpace.md + pad.right,
                  0,
                ),
                child: GlTextField(
                  controller: _search,
                  focusNode: _searchFocus,
                  hint: l10n.cameraSearchHint,
                  semanticLabel: l10n.cameraSearchHint,
                  clearable: true,
                  clearTooltip: l10n.clearSearch,
                  onChanged: (String v) => setState(() => _query = v.trim()),
                ),
              ),
              if (!tightHeight) ...<Widget>[
                const SizedBox(height: GlSpace.sm),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    GlSpace.md + pad.left,
                    0,
                    GlSpace.md + pad.right,
                    0,
                  ),
                  child: _buildCategoryControl(l10n),
                ),
              ],
              const SizedBox(height: GlSpace.sm),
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
                            top: GlSpace.xs,
                            bottom: GlSpace.xl + pad.bottom,
                          ),
                          children: <Widget>[
                            _BrandRailItem(
                              label: l10n.filterAll,
                              selected: view.activeBrand.isEmpty,
                              onTap: () => _setBrand(''),
                            ),
                            if (view.favoriteCount > 0)
                              _BrandRailItem(
                                label: l10n.filterFavorites,
                                icon: view.activeBrand == _favoriteKey
                                    ? Icons.star
                                    : Icons.star_border,
                                selected: view.activeBrand == _favoriteKey,
                                onTap: () => _setBrand(_favoriteKey),
                              ),
                            if (view.recentCount > 0)
                              _BrandRailItem(
                                label: l10n.filterRecent,
                                icon: Icons.history,
                                selected: view.activeBrand == _recentKey,
                                onTap: () => _setBrand(_recentKey),
                              ),
                            if (view.availableBrands.isNotEmpty)
                              Divider(
                                height: GlSpace.sm,
                                thickness: 1,
                                color: p.lineSoft,
                              ),
                            for (final String brand in view.availableBrands)
                              _BrandRailItem(
                                label: brand,
                                selected: view.activeBrand == brand,
                                onTap: () => _setBrand(brand),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: view.items.isEmpty
                            ? _buildEmptyGridContent(l10n, p)
                            : CustomScrollView(
                                controller: _scrollController,
                                scrollCacheExtent:
                                    const ScrollCacheExtent.pixels(80),
                                slivers: <Widget>[
                                  SliverPadding(
                                    padding: EdgeInsets.fromLTRB(
                                      GlSpace.sm,
                                      GlSpace.sm,
                                      GlSpace.sm,
                                      GlSpace.xl + pad.bottom,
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
    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final view = _computeViewState(l10n);
    final double railWidth = (124.0 * textScale).clamp(124.0, 168.0);
    final Map<String, int> brandCounts = <String, int>{};
    for (final CameraTemplate t in view.categoryItems) {
      brandCounts[t.brand] = (brandCounts[t.brand] ?? 0) + 1;
    }

    return GlDialogFrame(
      title: l10n.sectionCamera,
      description: l10n.cameraPanelNote,
      maxWidth: 760,
      scrollable: false,
      onClose: _closeDialog,
      actions: <Widget>[
        GlButton(
          label: l10n.customCameraAdd,
          icon: Icons.add,
          variant: GlButtonVariant.secondary,
          onPressed: () => _openCustomCameraEditor(),
        ),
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
            clearable: true,
            clearTooltip: l10n.clearSearch,
            onChanged: (String v) => setState(() => _query = v.trim()),
          ),
          const SizedBox(height: GlSpace.sm),
          _buildCategoryControl(l10n),
          const SizedBox(height: GlSpace.md),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: (MediaQuery.sizeOf(context).height * 0.56).clamp(
                  260.0,
                  420.0,
                ),
              ),
              child: Container(
                foregroundDecoration: BoxDecoration(
                  border: Border.all(color: p.lineSoft),
                  borderRadius: BorderRadius.circular(GlRadius.md),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(GlRadius.md),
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
                          padding: const EdgeInsets.symmetric(
                            vertical: GlSpace.xs,
                          ),
                          children: <Widget>[
                            _BrandRailItem(
                              label: l10n.filterAll,
                              count: view.categoryItems.length,
                              alignLeft: true,
                              selected: view.activeBrand.isEmpty,
                              onTap: () => _setBrand(''),
                            ),
                            if (view.favoriteCount > 0)
                              _BrandRailItem(
                                label: l10n.filterFavorites,
                                count: view.favoriteCount,
                                alignLeft: true,
                                icon: view.activeBrand == _favoriteKey
                                    ? Icons.star
                                    : Icons.star_border,
                                selected: view.activeBrand == _favoriteKey,
                                onTap: () => _setBrand(_favoriteKey),
                              ),
                            if (view.recentCount > 0)
                              _BrandRailItem(
                                label: l10n.filterRecent,
                                count: view.recentCount,
                                alignLeft: true,
                                icon: Icons.history,
                                selected: view.activeBrand == _recentKey,
                                onTap: () => _setBrand(_recentKey),
                              ),
                            if (view.availableBrands.isNotEmpty)
                              Divider(
                                height: GlSpace.sm,
                                thickness: 1,
                                color: p.lineSoft,
                              ),
                            for (final String brand in view.availableBrands)
                              _BrandRailItem(
                                label: brand,
                                count: brandCounts[brand],
                                alignLeft: true,
                                selected: view.activeBrand == brand,
                                onTap: () => _setBrand(brand),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: view.items.isEmpty
                            ? _buildEmptyGridContent(l10n, p)
                            : LayoutBuilder(
                                builder: (
                                  BuildContext context,
                                  BoxConstraints bounds,
                                ) {
                                  final bool compactGrid =
                                      bounds.maxWidth < GlBreakpoint.narrowModal;
                                  final List<Widget> slivers = <Widget>[
                                    ..._buildCameraSlivers(
                                      items: view.items,
                                      brands: view.availableBrands,
                                      favorites: view.favorites,
                                      l10n: l10n,
                                      groupedByBrand: view.groupedByBrand,
                                      showCardBrand: view.showCardBrand,
                                      crossAxisCount: compactGrid ? 2 : 4,
                                      stageHeight: compactGrid ? 60 : 64,
                                      sectionGap: GlSpace.lg,
                                      textScale: textScale,
                                    ),
                                    const SliverToBoxAdapter(
                                      child: SizedBox(height: GlSpace.xs),
                                    ),
                                  ];
                                  return Scrollbar(
                                    controller: _scrollController,
                                    thumbVisibility: !touch,
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        GlSpace.md,
                                        GlSpace.md,
                                        GlSpace.md,
                                        0,
                                      ),
                                      child: ScrollConfiguration(
                                        behavior: ScrollConfiguration.of(
                                          context,
                                        ).copyWith(scrollbars: false),
                                        child: CustomScrollView(
                                          controller: _scrollController,
                                          scrollCacheExtent:
                                              const ScrollCacheExtent.pixels(
                                                80,
                                              ),
                                          slivers: slivers,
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandRailItem extends StatefulWidget {
  const _BrandRailItem({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.count,
    this.alignLeft = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final int? count;
  final bool alignLeft;

  @override
  State<_BrandRailItem> createState() => _BrandRailItemState();
}

class _BrandRailItemState extends State<_BrandRailItem> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final GlPalette p = context.gl;
    final bool touch = context.density.touch;
    final String semanticText = widget.count != null
        ? '${widget.label} (${widget.count})'
        : widget.label;
    return Semantics(
      button: true,
      selected: widget.selected,
      onTap: widget.onTap,
      excludeSemantics: true,
      label: semanticText,
      child: Material(
        color: widget.selected ? p.surface : Colors.transparent,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onFocusChange: (bool value) {
            if (_focused != value) setState(() => _focused = value);
          },
          onTap: widget.onTap,
          child: Container(
            constraints: BoxConstraints(
              minHeight: touch ? context.density.tapTarget : GlSize.action,
            ),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: _focused
                      ? p.focus
                      : (widget.selected ? p.accent : Colors.transparent),
                  width: 2,
                ),
              ),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: widget.alignLeft ? GlSpace.sm : GlSpace.xs,
              vertical: touch ? GlSpace.sm : GlSpace.xs,
            ),
            child: Row(
              mainAxisAlignment: widget.alignLeft
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              mainAxisSize: widget.alignLeft
                  ? MainAxisSize.max
                  : MainAxisSize.min,
              children: <Widget>[
                if (widget.icon != null) ...<Widget>[
                  Icon(
                    widget.icon,
                    size: GlIconSize.sm,
                    color: widget.selected ? p.accentText : p.ink3,
                  ),
                  const SizedBox(width: GlSpace.xs),
                ],
                if (widget.alignLeft)
                  Expanded(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GlType.captionSmall.copyWith(
                        color: widget.selected ? p.accentText : p.ink2,
                        fontWeight: widget.selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GlType.captionSmall.copyWith(
                        color: widget.selected ? p.accentText : p.ink2,
                        fontWeight: widget.selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                if (widget.count != null) ...<Widget>[
                  const SizedBox(width: GlSpace.xs),
                  Text(
                    '${widget.count}',
                    style: GlType.numericSmall.copyWith(
                      color: widget.selected ? p.accentText : p.ink3,
                    ),
                  ),
                ],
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
    return Semantics(
      header: true,
      child: Padding(
        padding: EdgeInsets.only(top: topPadding, bottom: GlSpace.sm),
        child: Row(
          children: <Widget>[
            Text(
              brand,
              style: GlType.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: p.ink2,
              ),
            ),
            const SizedBox(width: GlSpace.sm),
            Text(
              count.toString(),
              style: GlType.numericSmall.copyWith(color: p.ink3),
            ),
            const SizedBox(width: GlSpace.sm),
            Expanded(child: Container(height: 1, color: p.lineSoft)),
          ],
        ),
      ),
    );
  }
}

/// Camera body card backed by [CameraCatalog.loadThumb] so picker strips and
/// modals decode 180px WebP thumbnails serially on a bounded LRU cache instead
/// of firing dozens of concurrent native WebP decodes on a single frame.
class SerializedCameraCard extends StatefulWidget {
  const SerializedCameraCard({
    super.key,
    required this.template,
    required this.selected,
    required this.onTap,
    this.onLongPress,
    this.width = GlSize.cameraCard,
    this.stageHeight = 52,
    this.showBrand = true,
    this.finishBadge,
    this.leadingOverlay,
    this.trailingOverlay,
  });

  final CameraTemplate template;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final double? width;
  final double stageHeight;
  final bool showBrand;
  final Widget? finishBadge;
  final Widget? leadingOverlay;
  final Widget? trailingOverlay;

  @override
  State<SerializedCameraCard> createState() => _SerializedCameraCardState();
}

class _SerializedCameraCardState extends State<SerializedCameraCard> {
  String _retainedId = '';
  String? _retainedCustomPath;
  ui.Image? _ownedThumb;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _acquire(widget.template, retainNew: true);
  }

  @override
  void didUpdateWidget(covariant SerializedCameraCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool idChanged = oldWidget.template.id != widget.template.id;
    final bool pathChanged =
        oldWidget.template.customFilePath != widget.template.customFilePath;
    if (idChanged || pathChanged) {
      final String prevId = _retainedId;
      _acquire(widget.template, retainNew: idChanged);
      if (idChanged && prevId.isNotEmpty) {
        CameraCatalog.releaseThumb(prevId);
      }
    }
  }

  @override
  void dispose() {
    _replaceOwnedThumb(null);
    if (_retainedId.isNotEmpty) {
      CameraCatalog.releaseThumb(_retainedId);
      _retainedId = '';
    }
    super.dispose();
  }

  void _replaceOwnedThumb(ui.Image? source) {
    final ui.Image? prev = _ownedThumb;
    _ownedThumb = source?.clone();
    deferDisposeImage(prev);
  }

  void _acquire(CameraTemplate template, {required bool retainNew}) {
    _retainedId = template.id;
    _retainedCustomPath = template.customFilePath;
    if (retainNew) {
      CameraCatalog.retainThumb(template.id);
    }
    final ui.Image? cached = CameraCatalog.thumbs[template.id];
    if (cached != null) {
      _loading = false;
      _replaceOwnedThumb(cached);
      return;
    }
    _loading = true;
    _replaceOwnedThumb(null);
    final String requestedId = template.id;
    final String? requestedPath = template.customFilePath;
    unawaited(
      CameraCatalog.loadThumb(requestedId).then((ui.Image? loaded) {
        if (!mounted) return;
        if (_retainedId != requestedId ||
            _retainedCustomPath != requestedPath) {
          return;
        }
        final ui.Image? live = loaded != null
            ? CameraCatalog.thumbs[requestedId]
            : null;
        setState(() {
          _loading = false;
          if (live != null) {
            _replaceOwnedThumb(live);
          }
        });
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlCameraCard(
      image: _ownedThumb,
      loading: _loading,
      brand: widget.template.brand,
      model: widget.template.model,
      selected: widget.selected,
      width: widget.width,
      stageHeight: widget.stageHeight,
      showBrand: widget.showBrand,
      finishBadge: widget.finishBadge,
      leadingOverlay: widget.leadingOverlay,
      trailingOverlay: widget.trailingOverlay,
      onLongPress: widget.onLongPress,
      onTap: widget.onTap,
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
    required this.finishBadge,
    required this.onTap,
    required this.onToggleFavorite,
    this.editTooltip,
    this.onEdit,
  });

  final CameraTemplate template;
  final bool selected;
  final bool favorite;
  final bool showBrand;
  final double stageHeight;
  final String favoriteTooltip;
  final Widget? finishBadge;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final String? editTooltip;
  final VoidCallback? onEdit;

  @override
  State<_PanelCard> createState() => _PanelCardState();
}

class _PanelCardState extends State<_PanelCard> {
  bool _hover = false;
  bool _starFocused = false;

  @override
  Widget build(BuildContext context) {
    final bool touch = context.density.touch;
    final bool showStar = _hover || _starFocused || widget.favorite || touch;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: SerializedCameraCard(
        template: widget.template,
        selected: widget.selected,
        width: double.infinity,
        stageHeight: widget.stageHeight,
        showBrand: widget.showBrand,
        finishBadge: widget.finishBadge,
        leadingOverlay: widget.onEdit == null
            ? null
            : GlCardOverlayButton(
                icon: Icons.edit_outlined,
                tooltip: widget.editTooltip ?? '',
                alignment: Alignment.topLeft,
                opacity: (_hover || touch) ? 1.0 : 0.72,
                onTap: widget.onEdit!,
              ),
        trailingOverlay: showStar
            ? GlCardOverlayButton(
                icon: widget.favorite ? Icons.star : Icons.star_border,
                tooltip: widget.favoriteTooltip,
                alignment: Alignment.topRight,
                selected: widget.favorite,
                active: widget.favorite,
                opacity: (widget.favorite || _hover || _starFocused)
                    ? 1.0
                    : 0.68,
                onFocusChange: (bool value) =>
                    setState(() => _starFocused = value),
                onTap: widget.onToggleFavorite,
              )
            : null,
        onTap: widget.onTap,
      ),
    );
  }
}
