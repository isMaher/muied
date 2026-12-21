import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import 'tokens.dart';

/// "More details" expander that groups optional form sections. Children
/// keep their state (and stay in the Form) while collapsed.
class MoreDetails extends StatefulWidget {
  const MoreDetails({
    super.key,
    required this.children,
    this.label,
    this.expandedLabel,
    this.initiallyExpanded = false,
    this.onChanged,
    this.spacing = Space.l,
  });

  final List<Widget> children;

  /// Defaults to the localized "More details".
  final String? label;

  /// Label while open. Defaults to the localized "Fewer details".
  final String? expandedLabel;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onChanged;

  /// Vertical gap between children.
  final double spacing;

  @override
  State<MoreDetails> createState() => _MoreDetailsState();
}

class _MoreDetailsState extends State<MoreDetails> {
  late bool _open = widget.initiallyExpanded;

  void _toggle() {
    setState(() => _open = !_open);
    widget.onChanged?.call(_open);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    final d = context.motion();
    final label = _open
        ? (widget.expandedLabel ?? l.uiLessDetails)
        : (widget.label ?? l.uiMoreDetails);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          expanded: _open,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: _toggle,
              borderRadius: BorderRadius.circular(Radii.control),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: MuiedType.label.strong.copyWith(
                          color: c.primary,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: d,
                      curve: Motion.curve,
                      child: Icon(
                        Icons.expand_more,
                        color: c.primary,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: d,
          curve: Motion.curve,
          alignment: AlignmentDirectional.topStart,
          child: Visibility(
            visible: _open,
            maintainState: true,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(top: Space.s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < widget.children.length; i++) ...[
                    if (i > 0) SizedBox(height: widget.spacing),
                    widget.children[i],
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
