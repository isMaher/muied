import 'package:flutter/material.dart';

import 'buttons.dart';
import 'tokens.dart';

enum EmptyArt { records, reminders, chat }

/// Empty state: a line illustration in the mark's style, one sentence and
/// one action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.art = EmptyArt.records,
    this.compact = false,
    this.padding,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EmptyArt art;

  /// Smaller art and padding, for a section inside a page.
  final bool compact;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final artSize = compact ? 72.0 : 112.0;
    return Padding(
      padding:
          padding ??
          EdgeInsetsDirectional.symmetric(
            horizontal: Space.x3,
            vertical: compact ? Space.l : Space.x3,
          ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: CustomPaint(
              size: Size.square(artSize),
              painter: EmptyArtPainter(
                art: art,
                line: c.inkMuted.withValues(alpha: 0.55),
                accent: c.primary,
                soft: c.accentSoft,
              ),
            ),
          ),
          SizedBox(height: compact ? Space.m : Space.l),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: (compact ? MuiedType.label : MuiedType.body).copyWith(
                color: c.inkMuted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          if (actionLabel != null) ...[
            SizedBox(height: compact ? Space.m : Space.l),
            compact
                ? SecondaryButton(label: actionLabel!, onPressed: onAction)
                : PrimaryButton(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    );
  }
}

/// Geometric line art on a soft disc. Unit-square coordinates.
class EmptyArtPainter extends CustomPainter {
  const EmptyArtPainter({
    required this.art,
    required this.line,
    required this.accent,
    required this.soft,
  });

  final EmptyArt art;
  final Color line;
  final Color accent;
  final Color soft;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    Offset p(double x, double y) => Offset(x * s, y * s);
    final w = (s * 0.022).clamp(1.5, 2.5);
    Paint stroke(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final ln = stroke(line);
    final ac = stroke(accent);

    canvas.drawCircle(p(0.5, 0.52), s * 0.44, Paint()..color = soft);

    switch (art) {
      case EmptyArt.records:
        canvas.drawRRect(
          RRect.fromLTRBR(
            s * 0.30,
            s * 0.24,
            s * 0.70,
            s * 0.80,
            Radius.circular(s * 0.06),
          ),
          ln,
        );
        canvas.drawLine(p(0.39, 0.50), p(0.61, 0.50), ln);
        canvas.drawLine(p(0.39, 0.60), p(0.61, 0.60), ln);
        canvas.drawLine(p(0.39, 0.70), p(0.52, 0.70), ln);
        final clip = Path()
          ..moveTo(s * 0.575, s * 0.32)
          ..lineTo(s * 0.575, s * 0.19)
          ..arcToPoint(p(0.645, 0.19), radius: Radius.circular(s * 0.035))
          ..lineTo(s * 0.645, s * 0.345)
          ..arcToPoint(p(0.53, 0.345), radius: Radius.circular(s * 0.0575))
          ..lineTo(s * 0.53, s * 0.215);
        canvas.drawPath(clip, stroke(soft)..strokeWidth = w * 3.2);
        canvas.drawPath(clip, ac);
      case EmptyArt.reminders:
        canvas.drawCircle(p(0.5, 0.54), s * 0.25, ln);
        canvas.drawLine(p(0.5, 0.54), p(0.5, 0.39), ac);
        canvas.drawLine(p(0.5, 0.54), p(0.60, 0.60), ac);
        canvas.drawLine(p(0.29, 0.27), p(0.37, 0.21), ln);
        canvas.drawLine(p(0.71, 0.27), p(0.63, 0.21), ln);
        canvas.drawLine(p(0.36, 0.78), p(0.32, 0.84), ln);
        canvas.drawLine(p(0.64, 0.78), p(0.68, 0.84), ln);
      case EmptyArt.chat:
        final bubble = Path()
          ..addRRect(
            RRect.fromLTRBR(
              s * 0.24,
              s * 0.28,
              s * 0.76,
              s * 0.68,
              Radius.circular(s * 0.09),
            ),
          )
          ..moveTo(s * 0.36, s * 0.68)
          ..lineTo(s * 0.36, s * 0.80)
          ..lineTo(s * 0.48, s * 0.68);
        canvas.drawPath(bubble, ln);
        canvas.drawLine(p(0.34, 0.43), p(0.66, 0.43), ac);
        canvas.drawLine(p(0.34, 0.54), p(0.54, 0.54), ac);
    }
  }

  @override
  bool shouldRepaint(EmptyArtPainter old) =>
      old.art != art ||
      old.line != line ||
      old.accent != accent ||
      old.soft != soft;
}
