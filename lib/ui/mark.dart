import 'package:flutter/material.dart';

import 'tokens.dart';

/// Paints the Muied mark (a rounded document with two lines and a paperclip)
/// into the square [rect]. [background] null leaves the square transparent.
void paintMuiedMark(
  Canvas canvas,
  Rect rect, {
  required Color foreground,
  Color? background,
  double cornerFraction = 0.22,
}) {
  final s = rect.shortestSide;
  canvas.save();
  canvas.translate(rect.left, rect.top);
  if (background != null) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, s, s),
        Radius.circular(s * cornerFraction),
      ),
      Paint()..color = background,
    );
  }
  final stroke = Paint()
    ..color = foreground
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.05
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  canvas.saveLayer(Rect.fromLTWH(0, 0, s, s), Paint());
  // Document.
  canvas.drawRRect(
    RRect.fromLTRBR(
      s * 0.27,
      s * 0.25,
      s * 0.73,
      s * 0.83,
      Radius.circular(s * 0.07),
    ),
    stroke,
  );
  // Two lines.
  canvas.drawLine(
    Offset(s * 0.38, s * 0.54),
    Offset(s * 0.62, s * 0.54),
    stroke,
  );
  canvas.drawLine(
    Offset(s * 0.38, s * 0.67),
    Offset(s * 0.52, s * 0.67),
    stroke,
  );
  // Paperclip over the top edge; knock out the document line under it.
  final clip = Path()
    ..moveTo(s * 0.55, s * 0.33)
    ..lineTo(s * 0.55, s * 0.19)
    ..arcToPoint(Offset(s * 0.63, s * 0.19), radius: Radius.circular(s * 0.04))
    ..lineTo(s * 0.63, s * 0.36)
    ..arcToPoint(
      Offset(s * 0.495, s * 0.36),
      radius: Radius.circular(s * 0.0675),
    )
    ..lineTo(s * 0.495, s * 0.22);
  canvas.drawPath(
    clip,
    Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.10
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
  canvas.drawPath(clip, stroke);
  canvas.restore();
  canvas.restore();
}

/// The Muied logo, painted in code.
///
/// By default: white mark on a teal rounded square. Pass [badge] false for
/// the bare mark in [color] (for use on the header band).
class MuiedMark extends StatelessWidget {
  const MuiedMark({
    super.key,
    this.size = 48,
    this.color,
    this.background,
    this.badge = true,
  });

  final double size;

  /// Stroke color. Defaults to white on the badge, primary without it.
  final Color? color;

  /// Badge fill. Defaults to brand teal.
  final Color? background;
  final bool badge;

  static const brandTeal = Color(0xFF1F6F7A);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      image: true,
      label: 'Muied',
      child: CustomPaint(
        size: Size.square(size),
        painter: _MarkPainter(
          foreground: color ?? (badge ? Colors.white : c.primary),
          background: badge ? (background ?? brandTeal) : null,
        ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({required this.foreground, this.background});
  final Color foreground;
  final Color? background;

  @override
  void paint(Canvas canvas, Size size) => paintMuiedMark(
    canvas,
    Offset.zero & size,
    foreground: foreground,
    background: background,
  );

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.foreground != foreground || old.background != background;
}
