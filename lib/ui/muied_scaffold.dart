import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

enum MuiedScaffoldVariant { hero, compact }

/// Page frame: a teal header band with a faint document pattern, and a
/// content sheet that overlaps it with a 28 radius.
///
/// - compact (default): one title row. Used by inner pages.
/// - hero: a tall band that hosts [header] (greeting, focus card). Used by
///   Home. Text inside [header] defaults to the on-band color.
///
/// [body] fills the sheet and brings its own scrolling and padding
/// (use `Space.screen` horizontally). [bottomBar] (for example a
/// BottomActionBar) stays above the keyboard.
class MuiedScaffold extends StatelessWidget {
  const MuiedScaffold({
    super.key,
    this.title,
    this.actions = const [],
    this.leading,
    this.showBack,
    this.header,
    this.variant = MuiedScaffoldVariant.compact,
    required this.body,
    this.bottomBar,
    this.resizeToAvoidBottomInset = true,
    this.sheetColor,
  });

  const MuiedScaffold.hero({
    super.key,
    required Widget this.header,
    this.title,
    this.actions = const [],
    this.leading,
    this.showBack = false,
    required this.body,
    this.bottomBar,
    this.resizeToAvoidBottomInset = true,
    this.sheetColor,
  }) : variant = MuiedScaffoldVariant.hero;

  /// Title in the band's title row.
  final String? title;

  /// Trailing widgets in the title row. Text and icon buttons are recolored
  /// for the band automatically.
  final List<Widget> actions;

  /// Replaces the back button.
  final Widget? leading;

  /// Back button. Null means "when the route can pop".
  final bool? showBack;

  /// Hero content placed in the band under the title row.
  final Widget? header;
  final MuiedScaffoldVariant variant;
  final Widget body;
  final Widget? bottomBar;
  final bool resizeToAvoidBottomInset;

  /// Sheet fill. Defaults to the page background.
  final Color? sheetColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final theme = Theme.of(context);
    final canPop = showBack ?? (ModalRoute.of(context)?.canPop ?? false);
    final hasRow =
        title != null || actions.isNotEmpty || leading != null || canPop;
    final hero = variant == MuiedScaffoldVariant.hero;

    final bandTheme = theme.copyWith(
      iconTheme: IconThemeData(color: c.onBand, size: 22),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.onBand,
          textStyle: MuiedType.label.strong,
          minimumSize: const Size(44, 40),
          padding: const EdgeInsetsDirectional.symmetric(horizontal: Space.m),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: c.onBand),
      ),
    );

    Widget? row;
    if (hasRow) {
      final lead =
          leading ??
          (canPop
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => Navigator.maybePop(context),
                )
              : null);
      row = SizedBox(
        height: 56,
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: lead == null ? Space.screen : Space.xs,
            end: actions.isEmpty ? Space.screen : Space.s,
          ),
          child: Row(
            children: [
              ?lead,
              Expanded(
                child: title == null
                    ? const SizedBox()
                    // Aligned so the title's box hugs its text.
                    : Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Semantics(
                          header: true,
                          child: Text(
                            title!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MuiedType.headline.copyWith(color: c.onBand),
                          ),
                        ),
                      ),
              ),
              ...actions,
            ],
          ),
        ),
      );
    }

    final band = Theme(
      data: bandTheme,
      child: DefaultTextStyle(
        style: MuiedType.body.copyWith(color: c.onBand),
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              ?row,
              if (header != null)
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    Space.screen,
                    row == null ? Space.l : Space.xs,
                    Space.screen,
                    Space.xl,
                  ),
                  child: header,
                )
              else if (row == null)
                SizedBox(height: hero ? Space.x4 : Space.l)
              else if (hero)
                const SizedBox(height: Space.l),
            ],
          ),
        ),
      ),
    );

    final bar = bottomBar == null
        ? null
        : Padding(
            padding: EdgeInsets.only(
              bottom: resizeToAvoidBottomInset
                  ? MediaQuery.viewInsetsOf(context).bottom
                  : 0,
            ),
            child: bottomBar,
          );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: c.band,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        bottomNavigationBar: bar,
        body: Stack(
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: CustomPaint(
                  painter: BandPatternPainter(
                    color: c.onBand,
                    rtl: Directionality.of(context) == TextDirection.rtl,
                  ),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                band,
                Expanded(
                  child: Material(
                    key: const ValueKey('muied-sheet'),
                    color: sheetColor ?? c.background,
                    clipBehavior: Clip.antiAlias,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(Radii.hero),
                      ),
                    ),
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: body,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Faint document outlines scattered over the band, heavier toward the end
/// side so they never sit under the title.
class BandPatternPainter extends CustomPainter {
  const BandPatternPainter({required this.color, this.rtl = false});

  final Color color;
  final bool rtl;

  // dx is measured from the end edge; size is the document width.
  static const _docs = <(double dx, double dy, double size, double turn)>[
    (34, 6, 74, 0.10),
    (128, 58, 46, -0.14),
    (-14, 96, 92, -0.08),
    (212, -4, 38, 0.16),
    (96, 150, 60, 0.07),
    (250, 104, 52, -0.05),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.075)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    // Only the band area matters; the sheet covers the rest.
    canvas.clipRect(
      Rect.fromLTWH(0, 0, size.width, math.min(size.height, 320)),
    );
    for (final (dx, dy, w, turn) in _docs) {
      final h = w * 1.3;
      final x = rtl ? dx : size.width - dx - w;
      canvas.save();
      canvas.translate(x + w / 2, dy + h / 2);
      canvas.rotate(rtl ? -turn : turn);
      canvas.translate(-w / 2, -h / 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, w, h),
          Radius.circular(w * 0.14),
        ),
        paint,
      );
      for (var i = 0; i < 3; i++) {
        final y = h * (0.34 + i * 0.17);
        final end = i == 2 ? 0.55 : 0.78;
        final a = rtl ? w * (1 - 0.22) : w * 0.22;
        final b = rtl ? w * (1 - end) : w * end;
        canvas.drawLine(Offset(a, y), Offset(b, y), paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(BandPatternPainter old) =>
      old.color != color || old.rtl != rtl;
}
