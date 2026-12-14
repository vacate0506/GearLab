part of 'editor_page.dart';

class _InspectorPane extends StatefulWidget {
  const _InspectorPane({
    required this.controller,
    required this.wmCustomController,
    required this.wmCustomFocus,
    required this.collageHeaderController,
    required this.collageHeaderFocus,
    required this.onToggleSyncAll,
    required this.onReset,
    required this.onExport,
  });

  final GearLabController controller;
  final TextEditingController wmCustomController;
  final FocusNode wmCustomFocus;
  final TextEditingController collageHeaderController;
  final FocusNode collageHeaderFocus;
  final VoidCallback onToggleSyncAll;
  final VoidCallback onReset;
  final ValueChanged<ExportScope?> onExport;

  @override
  State<_InspectorPane> createState() => _InspectorPaneState();
}

class _InspectorPaneState extends State<_InspectorPane> {
  final ScrollController _scrollController = ScrollController();
  ComposeMode? _lastMode;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final ComposeMode mode = widget.controller.currentStyle.mode;
    if (_lastMode != null && _lastMode != mode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      });
    }
    _lastMode = mode;
    final bool hasScreen = widget.controller.template.hasScreen;
    final bool touch = context.density.touch;
    final String paneTitle = switch (mode) {
      ComposeMode.camera => l10n.modeCameraShort,
      ComposeMode.watermark => l10n.stageFooterWatermark,
      ComposeMode.film => l10n.filmSectionEdge,
      ComposeMode.collage => l10n.stageFooterCollage,
    };
    return Material(
      color: p.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: p.line)),
        ),
        child: Column(
        children: <Widget>[
          Container(
            constraints: BoxConstraints(
              minHeight: touch ? context.density.tapTarget : GlSize.paneHeader,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: GlSpace.lg,
              vertical: GlSpace.xs,
            ),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.lineSoft)),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    paneTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GlType.paneTitle.copyWith(color: p.ink),
                  ),
                ),
                if (mode != ComposeMode.collage) ...<Widget>[
                  const SizedBox(width: GlSpace.sm),
                  GlCompactPill(
                    label: l10n.syncAll,
                    icon: Icons.link,
                    selected: widget.controller.syncAll,
                    toggled: true,
                    neutralActive: true,
                    onTap: widget.onToggleSyncAll,
                  ),
                ],
                const SizedBox(width: GlSpace.xs),
                GlIconButton(
                  icon: Icons.restart_alt,
                  tooltip: l10n.reset,
                  size: 17,
                  onPressed: widget.onReset,
                ),
              ],
            ),
          ),
          Expanded(
            child: Scrollbar(
              controller: _scrollController,
              thumbVisibility: true,
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(
                  context,
                ).copyWith(scrollbars: false),
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.only(bottom: GlSpace.lg),
                  children: switch (mode) {
                    ComposeMode.watermark => <Widget>[
                      for (int i = 0; i < 3; i++)
                        WatermarkSectionContent(
                          index: i,
                          controller: widget.controller,
                          customController: widget.wmCustomController,
                          customFocus: widget.wmCustomFocus,
                        ),
                    ],
                    ComposeMode.film => <Widget>[
                      for (int i = 0; i < 3; i++)
                        FilmSectionContent(
                          index: i,
                          controller: widget.controller,
                        ),
                    ],
                    ComposeMode.collage => <Widget>[
                      for (int i = 0; i < 3; i++)
                        CollageSectionContent(
                          index: i,
                          controller: widget.controller,
                          headerController: widget.collageHeaderController,
                          headerFocus: widget.collageHeaderFocus,
                        ),
                    ],
                    ComposeMode.camera => <Widget>[
                      for (int i = 0; i < (hasScreen ? 5 : 4); i++)
                        _SectionContent(
                          index: i,
                          controller: widget.controller,
                        ),
                    ],
                  },
                ),
              ),
            ),
          ),
          _DesktopActionBar(
            controller: widget.controller,
            onExport: widget.onExport,
          ),
        ],
      ),
      ),
    );
  }
}

class _DesktopActionBar extends StatelessWidget {
  const _DesktopActionBar({required this.controller, required this.onExport});

  final GearLabController controller;
  final ValueChanged<ExportScope?> onExport;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (controller.currentStyle.mode == ComposeMode.collage) {
      return GlActionBar(
        padding: const EdgeInsets.fromLTRB(
          GlSpace.lg,
          GlSpace.md,
          GlSpace.lg,
          GlSpace.md,
        ),
        children: <Widget>[
          Expanded(
            child: GlButton(
              label: _exportActionLabel(controller, l10n),
              icon: _exportActionIcon(controller),
              variant: GlButtonVariant.primary,
              onPressed: controller.photos.isEmpty
                  ? null
                  : () => onExport(ExportScope.all),
            ),
          ),
        ],
      );
    }
    final bool multiPhoto = controller.photos.length >= 2;
    return GlActionBar(
      padding: const EdgeInsets.fromLTRB(
        GlSpace.lg,
        GlSpace.md,
        GlSpace.lg,
        GlSpace.md,
      ),
      children: <Widget>[
        if (multiPhoto) ...<Widget>[
          GlButton(
            label: l10n.exportCurrent,
            onPressed: controller.selectedPhoto == null
                ? null
                : () => onExport(ExportScope.current),
          ),
          const SizedBox(width: GlSpace.sm),
        ],
        Expanded(
          flex: multiPhoto ? 2 : 1,
          child: GlButton(
            label: multiPhoto
                ? l10n.exportAll(controller.photos.length)
                : l10n.exportWork,
            icon: Icons.download_outlined,
            variant: GlButtonVariant.primary,
            onPressed: controller.photos.isEmpty
                ? null
                : () => onExport(
                    multiPhoto ? ExportScope.all : ExportScope.current,
                  ),
          ),
        ),
      ],
    );
  }
}
