import 'package:flutter/material.dart';

import '../../ui/fit_words.dart';
import '../../ui/tokens.dart';

/// Private building blocks for the More area (More, Settings, Profile, SOS,
/// Share, About). Named so they can be swapped for the shared lib/ui
/// components (MuiedScaffold, SectionHeader, InfoRow, buttons) later.

/// Compact page: a teal band with a faint document-line pattern and a title
/// row, and a content sheet that overlaps it with a large top radius.
class KitPage extends StatelessWidget {
  const KitPage({
    super.key,
    required this.title,
    required this.child,
    this.showBack = true,
    this.bottomBar,
    this.band,
    this.onBand,
  });

  final String title;
  final Widget child;
  final bool showBack;
  final Widget? bottomBar;

  /// Replaces the band colour (SOS uses coral).
  final Color? band;

  /// Text and icons on [band]. Defaults to the theme's on-band colour.
  final Color? onBand;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final bandColor = band ?? c.band;
    final fg = onBand ?? c.onBand;
    // Above 130% text a long title takes two lines instead of "…".
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Scaffold(
      backgroundColor: bandColor,
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _DocLinesPainter())),
              SafeArea(
                bottom: false,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: Row(
                    children: [
                      const SizedBox(width: Space.s),
                      if (showBack)
                        IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          onPressed: () => Navigator.maybePop(context),
                          icon: Icon(Icons.arrow_back, color: fg, size: 22),
                        )
                      else
                        const SizedBox(width: Space.m),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: Space.s,
                          ),
                          // Aligned so the title's box hugs its text.
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Semantics(
                              header: true,
                              child: FitWords(
                                title,
                                maxLines: large ? 2 : 1,
                                overflow: TextOverflow.ellipsis,
                                style: MuiedType.title.copyWith(color: fg),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: Space.l),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.background,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(Radii.hero),
                ),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(Radii.hero),
                ),
                child: Column(
                  children: [
                    Expanded(child: child),
                    ?bottomBar,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final y = 18.0 + i * 16;
      final w = size.width * (i.isEven ? 0.34 : 0.22);
      canvas.drawLine(
        Offset(size.width - 20 - w, y),
        Offset(size.width - 20, y),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Scroll body with the standard screen padding.
class KitList extends StatelessWidget {
  const KitList({super.key, required this.children, this.bottom = Space.x3});
  final List<Widget> children;
  final double bottom;

  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsetsDirectional.fromSTEB(
      Space.screen,
      Space.xxl,
      Space.screen,
      bottom,
    ),
    children: children,
  );
}

/// A titled group: caption above, rows on a soft surface with hairlines.
class KitGroup extends StatelessWidget {
  const KitGroup({super.key, this.title, required this.children});
  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: Space.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: Space.xs,
                bottom: Space.s,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  title!,
                  style: MuiedType.label.copyWith(
                    color: c.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(Radii.section),
              border: Border.all(color: c.line),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Radii.section - 1),
              child: Column(
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        indent: 68,
                        endIndent: 0,
                        color: c.line,
                      ),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One row: soft icon disc, title, optional subtitle, trailing widget.
class KitRow extends StatelessWidget {
  const KitRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.danger = false,
    this.selected,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  /// For a row in a pick-one list (language, theme): whether it is the
  /// current choice. Screen readers announce it as "selected".
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final tint = danger ? c.danger : c.primary;
    // One screen-reader node per row: title, subtitle and, for a switch
    // row, the switch's on/off state.
    return MergeSemantics(
      child: Semantics(
        // A switch or checkbox row is announced by its control instead.
        button:
            onTap != null &&
            trailing is! KitSwitch &&
            trailing is! Checkbox &&
            selected == null,
        selected: selected,
        inMutuallyExclusiveGroup: selected != null ? true : null,
        child: _row(c, tint),
      ),
    );
  }

  Widget _row(MuiedColors c, Color tint) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: Space.l,
            vertical: Space.m,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: danger ? c.dangerSoft : c.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: tint),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: MuiedType.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: MuiedType.label.copyWith(
                          color: c.inkMuted,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: Space.s),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Trailing chevron. [Icons.chevron_right] already mirrors in RTL
/// (matchTextDirection), so it must not be swapped by hand.
class KitChevron extends StatelessWidget {
  const KitChevron({super.key});
  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Icon(Icons.chevron_right, color: c.inkMuted, size: 22);
  }
}

/// Primary action: filled, 44 high, radius 12, semibold.
class KitPrimaryButton extends StatelessWidget {
  const KitPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    // 44 high; Material pads the tap target to 48.
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        elevation: 0,
        minimumSize: const Size(64, 44),
        maximumSize: const Size(double.infinity, 44),
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.control),
        ),
        textStyle: MuiedType.label.copyWith(fontWeight: FontWeight.w600),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18),
            const SizedBox(width: Space.s),
          ],
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

/// Secondary action: hairline outline, 44 high.
class KitSecondaryButton extends StatelessWidget {
  const KitSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    // 44 high; Material pads the tap target to 48.
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        elevation: 0,
        minimumSize: const Size(64, 44),
        maximumSize: const Size(double.infinity, 44),
        foregroundColor: c.ink,
        side: BorderSide(color: c.line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.control),
        ),
        textStyle: MuiedType.label.copyWith(fontWeight: FontWeight.w600),
      ),
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

/// Bottom action bar for forms and one-action pages.
class KitBottomBar extends StatelessWidget {
  const KitBottomBar({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.screen,
            Space.m,
            Space.screen,
            Space.m,
          ),
          child: Row(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(width: Space.m),
                Expanded(child: children[i]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Small custom switch-like toggle built on Material Switch, tuned to tokens.
class KitSwitch extends StatelessWidget {
  const KitSwitch({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Switch(
      value: value,
      onChanged: onChanged,
      activeThumbColor: Colors.white,
      activeTrackColor: c.primary,
      inactiveThumbColor: c.inkMuted,
      inactiveTrackColor: c.surfaceMuted,
      trackOutlineColor: WidgetStatePropertyAll(
        value ? Colors.transparent : c.line,
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
