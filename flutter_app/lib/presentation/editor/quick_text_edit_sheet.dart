import 'package:material_ui/material_ui.dart';

import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../l10n/generated/app_localizations.dart';

/// Descriptor for one editable text field inside [showGlQuickTextEditSheet].
class GlQuickEditField {
  const GlQuickEditField({
    required this.label,
    required this.hint,
    required this.initialValue,
    required this.onChanged,
    this.maxLength = 120,
  });

  final String label;
  final String hint;
  final String initialValue;
  final ValueChanged<String> onChanged;
  final int maxLength;
}

/// Opens a keyboard-docked modal bottom sheet for editing one or more text
/// fields on touch layouts without crushing the stage preview behind the IME.
Future<void> showGlQuickTextEditSheet(
  BuildContext context, {
  required String title,
  required List<GlQuickEditField> fields,
  String? note,
}) {
  assert(fields.isNotEmpty);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: context.gl.scrim.withValues(alpha: 0.34),
    backgroundColor: context.gl.surface,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(GlRadius.xl),
      ),
      side: BorderSide(color: context.gl.line),
    ),
    builder: (BuildContext sheetContext) =>
        _GlQuickTextEditSheet(title: title, fields: fields, note: note),
  );
}

class _GlQuickTextEditSheet extends StatefulWidget {
  const _GlQuickTextEditSheet({
    required this.title,
    required this.fields,
    this.note,
  });

  final String title;
  final List<GlQuickEditField> fields;
  final String? note;

  @override
  State<_GlQuickTextEditSheet> createState() => _GlQuickTextEditSheetState();
}

class _GlQuickTextEditSheetState extends State<_GlQuickTextEditSheet> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers = widget.fields
        .map((GlQuickEditField f) => TextEditingController(text: f.initialValue))
        .toList(growable: false);
    _focusNodes = List<FocusNode>.generate(
      widget.fields.length,
      (_) => FocusNode(),
      growable: false,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _focusNodes.isEmpty) return;
      _focusNodes.first.requestFocus();
      final TextEditingController first = _controllers.first;
      first.selection = TextSelection.collapsed(offset: first.text.length);
    });
  }

  @override
  void dispose() {
    for (final TextEditingController c in _controllers) {
      c.dispose();
    }
    for (final FocusNode f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GlPalette p = context.gl;
    final EdgeInsets pad = MediaQuery.paddingOf(context);
    final EdgeInsets viewInsets = MediaQuery.viewInsetsOf(context);
    final bool multiField = widget.fields.length > 1;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        GlSpace.lg + pad.left,
        0,
        GlSpace.lg + pad.right,
        viewInsets.bottom + pad.bottom + GlSpace.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const GlSheetHandle(),
          const SizedBox(height: GlSpace.xs),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GlType.section.copyWith(color: p.ink),
                ),
              ),
              const SizedBox(width: GlSpace.sm),
              GlButton(
                label: l10n.done,
                variant: GlButtonVariant.primary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: GlSpace.md),
          for (int i = 0; i < widget.fields.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: GlSpace.md),
            if (multiField) ...<Widget>[
              Text(
                widget.fields[i].label,
                style: GlType.caption.copyWith(color: p.ink2),
              ),
              const SizedBox(height: GlSpace.xs),
            ],
            Row(
              children: <Widget>[
                Expanded(
                  child: GlTextField(
                    controller: _controllers[i],
                    focusNode: _focusNodes[i],
                    hint: widget.fields[i].hint,
                    semanticLabel: widget.fields[i].label,
                    maxLength: widget.fields[i].maxLength,
                    textInputAction: i < widget.fields.length - 1
                        ? TextInputAction.next
                        : TextInputAction.done,
                    onChanged: (String v) {
                      widget.fields[i].onChanged(v);
                      setState(() {});
                    },
                    onSubmitted: (_) {
                      if (i < widget.fields.length - 1) {
                        _focusNodes[i + 1].requestFocus();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ),
                if (_controllers[i].text.isNotEmpty) ...<Widget>[
                  const SizedBox(width: GlSpace.xs),
                  GlIconButton(
                    icon: Icons.close,
                    tooltip: l10n.watermarkClearText,
                    size: 18,
                    onPressed: () {
                      _controllers[i].clear();
                      widget.fields[i].onChanged('');
                      _focusNodes[i].requestFocus();
                      setState(() {});
                    },
                  ),
                ],
              ],
            ),
          ],
          if (widget.note != null && widget.note!.isNotEmpty) ...<Widget>[
            const SizedBox(height: GlSpace.sm),
            Text(
              widget.note!,
              style: GlType.caption.copyWith(color: p.ink3),
            ),
          ],
        ],
      ),
    );
  }
}
