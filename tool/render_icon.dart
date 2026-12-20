// Renders the launcher icon PNGs from the MuiedMark painter.
//
//   fvm flutter test tool/render_icon.dart
//   fvm dart run flutter_launcher_icons
//
// It is a test file only because dart:ui needs the Flutter engine.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/ui/mark.dart';

const _size = 1024.0;

Future<void> _render(String path, void Function(Canvas) draw) async {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder));
  final image = await recorder.endRecording().toImage(_size.toInt(), _size.toInt());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  testWidgets('render launcher icons', (tester) async {
    await tester.runAsync(() async {
      const full = Rect.fromLTWH(0, 0, _size, _size);
      // Full-bleed square: iOS and legacy Android mask it themselves.
      await _render('assets/icon/icon.png', (canvas) {
        canvas.drawRect(full, Paint()..color = MuiedMark.brandTeal);
        paintMuiedMark(canvas, full, foreground: Colors.white);
      });
      // Adaptive foreground: transparent. flutter_launcher_icons insets it
      // by 16%, which keeps the mark inside the adaptive safe zone.
      await _render('assets/icon/icon_foreground.png', (canvas) {
        paintMuiedMark(canvas, full, foreground: Colors.white);
      });
    });
  });
}
