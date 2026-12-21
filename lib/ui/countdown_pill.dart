import 'package:flutter/material.dart';

import 'tokens.dart';

enum CountdownTone { neutral, accent, urgent, success }

/// Small pill with tabular numbers ("2h 13m", "in 2 days", "3 left today").
class CountdownPill extends StatelessWidget {
  const CountdownPill({
    super.key,
    required this.label,
    this.tone = CountdownTone.neutral,
    this.icon,
  });

  final String label;
  final CountdownTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Soft tints need a deeper text color in light mode to stay readable.
    Color deep(Color x) => c.isDark ? x : Color.lerp(x, c.ink, 0.4)!;
    final (Color bg, Color fg) = switch (tone) {
      CountdownTone.neutral => (c.surfaceMuted, c.ink),
      CountdownTone.accent => (
        c.accentSoft,
        c.isDark ? c.accent : c.primaryDeep,
      ),
      CountdownTone.urgent => (c.dangerSoft, deep(c.danger)),
      CountdownTone.success => (
        c.success.withValues(alpha: c.isDark ? 0.18 : 0.12),
        deep(c.success),
      ),
    };
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: Space.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MuiedType.caption.strong.tabular.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
