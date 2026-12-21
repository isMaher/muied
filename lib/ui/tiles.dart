import 'package:flutter/material.dart';

import 'tokens.dart';

/// Type glyph in a 40px soft-tinted circle.
class MuiedGlyph extends StatelessWidget {
  const MuiedGlyph({super.key, required this.icon, this.tone, this.size = 40});

  final IconData icon;

  /// Glyph color; the circle is a soft tint of it. Defaults to primary.
  final Color? tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = tone ?? c.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tone == null
            ? c.accentSoft
            : t.withValues(alpha: c.isDark ? 0.18 : 0.12),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: size * 0.5,
        color: c.isDark && tone == null ? c.accent : t,
      ),
    );
  }
}

/// Generic list tile: leading glyph, title 600, one-line secondary text,
/// trailing meta (date or countdown). RecordTile and ReminderTile wrap this.
class MuiedTile extends StatelessWidget {
  const MuiedTile({
    super.key,
    required this.title,
    this.icon,
    this.tone,
    this.leading,
    this.subtitle,
    this.meta,
    this.trailing,
    this.onTap,
    this.showChevron = false,
    this.subtitleMaxLines = 1,
    this.padding = const EdgeInsetsDirectional.symmetric(
      horizontal: Space.screen,
      vertical: Space.m,
    ),
  });

  final String title;

  /// Icon for the default [MuiedGlyph]. Ignored when [leading] is set.
  final IconData? icon;

  /// Glyph tone (see [MuiedGlyph.tone]).
  final Color? tone;

  /// Replaces the glyph.
  final Widget? leading;
  final String? subtitle;

  /// Short trailing text in caption style ("12 Mar").
  final String? meta;

  /// Replaces [meta] (for example a CountdownPill or a Switch).
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Shows a direction-aware chevron at the end.
  final bool showChevron;
  final int subtitleMaxLines;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lead =
        leading ?? (icon == null ? null : MuiedGlyph(icon: icon!, tone: tone));
    final end =
        trailing ??
        (meta == null
            ? null
            : Text(
                meta!,
                style: MuiedType.caption.tabular.copyWith(color: c.inkMuted),
              ));
    final row = Padding(
      padding: padding,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          children: [
            if (lead != null) ...[lead, const SizedBox(width: Space.m)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MuiedType.body.strong.copyWith(color: c.ink),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(
                      subtitle!,
                      maxLines: subtitleMaxLines,
                      overflow: TextOverflow.ellipsis,
                      style: MuiedType.label.copyWith(
                        color: c.inkMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                ],
              ),
            ),
            if (end != null) ...[const SizedBox(width: Space.m), end],
            if (showChevron) ...[
              const SizedBox(width: Space.xs),
              Icon(Icons.chevron_right, size: 20, color: c.inkMuted),
            ],
          ],
        ),
      ),
    );
    return Material(
      type: MaterialType.transparency,
      child: onTap == null ? row : InkWell(onTap: onTap, child: row),
    );
  }
}

/// Label and value on one line ("Blood type  O+"). Long values wrap.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.padding = const EdgeInsetsDirectional.symmetric(
      horizontal: Space.screen,
      vertical: Space.m,
    ),
  });

  final String label;
  final String value;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: MuiedType.label.copyWith(color: c.inkMuted),
            ),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: MuiedType.label.strong.tabular.copyWith(color: c.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft section surface (radius 20, hairline) that stacks rows with
/// hairline dividers between them. For grouped lists in More and Settings.
class MuiedGroup extends StatelessWidget {
  const MuiedGroup({
    super.key,
    required this.children,
    this.margin = const EdgeInsetsDirectional.symmetric(
      horizontal: Space.screen,
    ),
    this.dividerIndent = Space.screen,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry margin;

  /// Start indent of the dividers. Use 72 to align with tile titles.
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: margin,
      child: Material(
        color: c.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.section),
          side: BorderSide(color: c.line),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Divider(height: 1, indent: dividerIndent, endIndent: 0),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
