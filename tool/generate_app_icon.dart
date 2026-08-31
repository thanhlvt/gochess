// Generates the app icon assets: a simple Go-themed design (one black and
// one white stone) drawn directly with dart:ui, so the app ships real icon
// assets without external image files.
// - assets/icon/app_icon.png: full icon (wood board background) for iOS
//   and legacy Android.
// - assets/icon/app_icon_foreground.png: same stones, transparent
//   background, kept inside Android's adaptive-icon safe zone, paired with
//   a flat background color in pubspec.yaml's flutter_launcher_icons config.
//
// dart:ui needs the Flutter engine, so this can't run via a plain
// `dart run` - run it as a "test" instead:
//   flutter test tool/generate_app_icon.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

const _size = 1024.0;
const _woodColor = ui.Color(0xFFDCB35C);
const _blackStone = ui.Color(0xFF1B1B1B);
const _whiteStone = ui.Color(0xFFF7F7F2);

void main() {
  test('generate app icon (full, with wood background + grid)', () async {
    await _render('assets/icon/app_icon.png', (canvas) {
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, _size, _size),
        ui.Paint()..color = _woodColor,
      );
      final gridPaint = ui.Paint()
        ..color = const ui.Color(0xFF4A3419)
        ..strokeWidth = 6;
      for (final t in [0.28, 0.5, 0.72]) {
        canvas.drawLine(
          ui.Offset(_size * 0.08, _size * t),
          ui.Offset(_size * 0.92, _size * t),
          gridPaint,
        );
        canvas.drawLine(
          ui.Offset(_size * t, _size * 0.08),
          ui.Offset(_size * t, _size * 0.92),
          gridPaint,
        );
      }
      _drawStones(canvas, radiusFraction: 0.22, spreadFraction: 0.12);
    });
  });

  test(
    'generate app icon (adaptive foreground, transparent background)',
    () async {
      await _render('assets/icon/app_icon_foreground.png', (canvas) {
        // Android's adaptive-icon mask can crop up to ~33% off each edge, so
        // keep the stones smaller and closer to center than the full icon.
        _drawStones(canvas, radiusFraction: 0.15, spreadFraction: 0.08);
      });
    },
  );
}

/// Flat colors, not gradients: an icon is mostly viewed very small (down to
/// ~48px on a home screen), where subtle shading just reads as muddy gray -
/// a crisp black/white pair with a soft shadow stays legible.
void _drawStones(
  ui.Canvas canvas, {
  required double radiusFraction,
  required double spreadFraction,
}) {
  void drawStone(ui.Offset center, double radius, ui.Color fill) {
    canvas.drawCircle(
      center + const ui.Offset(0, 10),
      radius,
      ui.Paint()
        ..color = const ui.Color(0x33000000)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 14),
    );
    canvas.drawCircle(center, radius, ui.Paint()..color = fill);
    canvas.drawCircle(
      center,
      radius,
      ui.Paint()
        ..color = const ui.Color(0x40000000)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  final radius = _size * radiusFraction;
  final spread = _size * spreadFraction;
  final cx = _size / 2;
  final cy = _size / 2;
  // White stone first so black - the visually "heavier" of the two - sits
  // on top and reads as the foreground.
  drawStone(ui.Offset(cx + spread, cy + spread * 0.3), radius, _whiteStone);
  drawStone(ui.Offset(cx - spread, cy - spread * 0.3), radius, _blackStone);
}

Future<void> _render(String path, void Function(ui.Canvas canvas) draw) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  draw(canvas);

  final picture = recorder.endRecording();
  final image = await picture.toImage(_size.toInt(), _size.toInt());
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  final bytes = byteData!.buffer.asUint8List();

  final file = File(path);
  file.createSync(recursive: true);
  file.writeAsBytesSync(bytes);
  stdout.writeln('Wrote $path (${bytes.length} bytes)');
}
