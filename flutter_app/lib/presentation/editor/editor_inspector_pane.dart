part of 'editor_page.dart';

class _InspectorPane extends StatefulWidget {
  const _InspectorPane({
    required this.controller,
    required this.titleController,
    required this.subtitleController,
    required this.titleFocus,
    required this.subtitleFocus,
    required this.wmCustomController,
    required this.wmCustomFocus,
    required this.collageHeaderController,
    required this.collageHeaderFocus,
    required this.onReset,
    required this.onExport,
  });

  final GearLabController controller;
  final TextEditingController titleController;
  final TextEditingController subtitleController;
  final FocusNode titleFocus;
  final FocusNode subtitleFocus;
  final TextEditingController wmCustomController;
  final FocusNode wmCustomFocus;
  final TextEditingController collageHeaderController;
  final FocusNode collageHeaderFocus;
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
    return Material(
      color: p.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: p.line)),
        ),
        child: Column(
        children: <Widget>[
          Container(
            constraints: BoxConstraints(minHeight: touch ? 48 : 44),
            padding: const EdgeInsets.symmetric(
              horizontal: GlSpace.lg,
              vertical: GlSpace.xs,
            ),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.line)),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.layoutSettings,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GlType.section.copyWith(color: p.ink),
                  ),
                ),
                if (mode != ComposeMode.collage) ...<Widget>[
                  const SizedBox(width: GlSpace.sm),
                  if (touch)
                    GlChoicePill(
                      label: l10n.syncAll,
                      selected: widget.controller.syncAll,
                      toggled: true,
                      onTap: () => widget.controller.setSyncAll(
                        !widget.controller.syncAll,
                      ),
                    )
                  else
                    Semantics(
                      toggled: widget.controller.syncAll,
                      onTap: () => widget.controller.setSyncAll(
                        !widget.controller.syncAll,
                      ),
                      excludeSemantics: true,
                      label: l10n.syncAll,
                      child: InkWell(
                        mouseCursor: SystemMouseCursors.click,
                        onTap: () => widget.controller.setSyncAll(
                          !widget.controller.syncAll,
                        ),
                        borderRadius: BorderRadius.circular(GlRadius.sm),
                        child: Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                l10n.syncAll,
                                style: GlType.caption.copyWith(color: p.ink3),
                              ),
                              ExcludeSemantics(
                                child: SizedBox(
                                  height: 26,
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: Switch(
                                      value: widget.controller.syncAll,
                                      onChanged: widget.controller.setSyncAll,
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: GlSpace.lg,
              vertical: GlSpace.sm,
            ),
            child: _ModeSwitcher(controller: widget.controller),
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
                      WatermarkSectionContent(
                        index: 0,
                        controller: widget.controller,
                        customController: widget.wmCustomController,
                        customFocus: widget.wmCustomFocus,
                      ),
                      WatermarkSectionContent(
                        index: 1,
                        controller: widget.controller,
                        customController: widget.wmCustomController,
                        customFocus: widget.wmCustomFocus,
                      ),
                      WatermarkSectionContent(
                        index: 2,
                        controller: widget.controller,
                        customController: widget.wmCustomController,
                        customFocus: widget.wmCustomFocus,
                      ),
                    ],
                    ComposeMode.collage => <Widget>[
                      CollageSectionContent(
                        index: 0,
                        controller: widget.controller,
                        headerController: widget.collageHeaderController,
                        headerFocus: widget.collageHeaderFocus,
                      ),
                      CollageSectionContent(
                        index: 1,
                        controller: widget.controller,
                        headerController: widget.collageHeaderController,
                        headerFocus: widget.collageHeaderFocus,
                      ),
                      CollageSectionContent(
                        index: 2,
                        controller: widget.controller,
                        headerController: widget.collageHeaderController,
                        headerFocus: widget.collageHeaderFocus,
                      ),
                    ],
                    ComposeMode.camera => <Widget>[
                      _SectionContent(
                        index: 0,
                        controller: widget.controller,
                        titleController: widget.titleController,
                        subtitleController: widget.subtitleController,
                        titleFocus: widget.titleFocus,
                        subtitleFocus: widget.subtitleFocus,
                      ),
                      _SectionContent(
                        index: 1,
                        controller: widget.controller,
                        titleController: widget.titleController,
                        subtitleController: widget.subtitleController,
                        titleFocus: widget.titleFocus,
                        subtitleFocus: widget.subtitleFocus,
                      ),
                      _SectionContent(
                        index: 2,
                        controller: widget.controller,
                        titleController: widget.titleController,
                        subtitleController: widget.subtitleController,
                        titleFocus: widget.titleFocus,
                        subtitleFocus: widget.subtitleFocus,
                      ),
                      _SectionContent(
                        index: 3,
                        controller: widget.controller,
                        titleController: widget.titleController,
                        subtitleController: widget.subtitleController,
                        titleFocus: widget.titleFocus,
                        subtitleFocus: widget.subtitleFocus,
                      ),
                      if (hasScreen)
                        _SectionContent(
                          index: 4,
                          controller: widget.controller,
                          titleController: widget.titleController,
                          subtitleController: widget.subtitleController,
                          titleFocus: widget.titleFocus,
                          subtitleFocus: widget.subtitleFocus,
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
    return GlActionBar(
      padding: const EdgeInsets.fromLTRB(
        GlSpace.lg,
        GlSpace.md,
        GlSpace.lg,
        GlSpace.md,
      ),
      children: <Widget>[
        GlButton(
          label: l10n.exportCurrent,
          onPressed: controller.selectedPhoto == null
              ? null
              : () => onExport(ExportScope.current),
        ),
        const SizedBox(width: GlSpace.sm),
        Expanded(
          flex: 2,
          child: GlButton(
            label: controller.photos.length == 1
                ? l10n.exportAllOne
                : l10n.exportAll(controller.photos.length),
            icon: Icons.download_outlined,
            variant: GlButtonVariant.primary,
            onPressed: controller.photos.isEmpty
                ? null
                : () => onExport(ExportScope.all),
          ),
        ),
      ],
    );
  }
}
