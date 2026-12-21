import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Width of the widest word of [text] in [style] at the context's text
/// scale: the narrowest box it fits without breaking a word.
double longestWordWidth(
  BuildContext context,
  String text,
  TextStyle? style, {
  TextDirection? textDirection,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: DefaultTextStyle.of(context).style.merge(style),
    ),
    textDirection: textDirection ?? Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
  )..layout();
  final width = painter.minIntrinsicWidth;
  painter.dispose();
  return width;
}

/// The context's text scale, lowered just enough that the longest word of
/// each of [texts] fits in [maxWidth]. Text then wraps between words but
/// never inside one. At normal sizes this is the context's own scaler.
TextScaler fitWordsScaler(
  BuildContext context,
  Iterable<(String, TextStyle?)> texts,
  double maxWidth, {
  TextDirection? textDirection,
}) {
  final scaler = MediaQuery.textScalerOf(context);
  if (!maxWidth.isFinite || maxWidth <= 0) return scaler;
  var ratio = 1.0;
  for (final (text, style) in texts) {
    final word = longestWordWidth(
      context,
      text,
      style,
      textDirection: textDirection,
    );
    if (word > maxWidth) ratio = math.min(ratio, maxWidth / word);
  }
  return scaledBy(scaler, ratio);
}

/// [scaler] times [ratio] (below 1), a hair under so rounding cannot break
/// a word; [scaler] itself when [ratio] is 1 or more.
TextScaler scaledBy(TextScaler scaler, double ratio) => ratio >= 1
    ? scaler
    : TextScaler.linear(math.max(0.5, scaler.scale(1) * ratio * 0.98));

/// A [Text] that wraps between words but never inside one: when the
/// longest word is wider than the space (large text, narrow boxes) its
/// scale drops just enough for that word to fit.
///
/// Uses a [LayoutBuilder], so it cannot sit under [IntrinsicHeight]; there,
/// compute [fitWordsScaler] above the intrinsic box instead.
class FitWords extends StatelessWidget {
  const FitWords(
    this.data, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.textDirection,
  });

  final String data;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => Text(
        data,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
        textDirection: textDirection,
        textScaler: fitWordsScaler(
          context,
          [(data, style)],
          box.maxWidth,
          textDirection: textDirection,
        ),
      ),
    );
  }
}
