import 'package:flutter/material.dart';

import 'buttons.dart';
import 'tokens.dart';

/// Section title with an optional trailing text action ("Show all").
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsetsDirectional.fromSTEB(
      Space.screen,
      Space.xxl,
      Space.s,
      Space.xs,
    ),
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: padding,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MuiedType.headline.copyWith(color: c.ink),
                ),
              ),
            ),
            if (actionLabel != null)
              TextAction(label: actionLabel!, onPressed: onAction)
            else
              const SizedBox(width: Space.m),
          ],
        ),
      ),
    );
  }
}
