import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tamerlane_chess/engine/engine.dart';
import 'package:tamerlane_chess/ui/pieces/piece_painter.dart';
import 'package:tamerlane_chess/ui/pieces/seljuk_star.dart';
import 'package:tamerlane_chess/ui/theme.dart';

/// Generates adaptive Android & Web launcher icon PNG assets directly from
/// [TamerlanePiecePainter] and [buildSeljukStarPath] so the app icon uses the
/// exact same vector silhouette as the in-game King piece and Seljuk star.
///
/// Run with: `flutter test tool/generate_icons_test.dart`
Future<void> _renderToPng(
  String path,
  int size,
  void Function(Canvas canvas, Size size) paintFn,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(
    recorder,
    Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
  );
  paintFn(canvas, Size(size.toDouble(), size.toDouble()));
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();

  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes!.buffer.asUint8List());
}

void _paintEmblem(
  Canvas canvas,
  Size size, {
  required double safeFraction,
  required bool monochrome,
}) {
  final center = Offset(size.width / 2, size.height / 2);
  final emblemSpan = size.width * safeFraction;

  // Thin-line 8-pointed Seljuk star framing the King silhouette.
  final starRadius = emblemSpan * 0.49;
  final starPath = buildSeljukStarPath(center, starRadius);
  canvas.drawPath(
    starPath,
    Paint()
      ..color = monochrome ? const Color(0xFFFFFFFF) : AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.016
      ..strokeJoin = StrokeJoin.miter
      ..isAntiAlias = true,
  );

  // Centered King silhouette rendered via the exact in-game piece painter.
  final pieceSize = emblemSpan * 0.56;
  canvas.save();
  canvas.translate(center.dx - pieceSize / 2, center.dy - pieceSize / 2);
  canvas.scale(pieceSize / 100.0, pieceSize / 100.0);
  if (monochrome) {
    TamerlanePiecePainter.paintPieceOn100Canvas(
      canvas,
      kind: PieceKind.king,
      fillColor: const Color(0xFFFFFFFF),
      strokeColor: const Color(0xFFFFFFFF),
    );
  } else {
    TamerlanePiecePainter.paintPieceOn100Canvas(
      canvas,
      kind: PieceKind.king,
      fillColor: AppColors.whitePieceFill,
      strokeColor: AppColors.whitePieceStroke,
    );
  }
  canvas.restore();
}

void main() {
  test('Generates 1024x1024 adaptive launcher icons from piece painter code', () async {
    const dim = 1024;

    // 1. Full legacy / web icon on matte slate background.
    await _renderToPng('assets/icon/icon_full.png', dim, (canvas, size) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = AppColors.background,
      );
      _paintEmblem(canvas, size, safeFraction: 0.80, monochrome: false);
    });

    // 2. Adaptive foreground (transparent background, Android 66% safe zone).
    await _renderToPng('assets/icon/icon_foreground.png', dim, (canvas, size) {
      _paintEmblem(canvas, size, safeFraction: 0.62, monochrome: false);
    });

    // 3. Adaptive background (solid matte #141A24).
    await _renderToPng('assets/icon/icon_background.png', dim, (canvas, size) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = AppColors.background,
      );
    });

    // 4. Android 13+ monochrome themed icon layer (pure white on transparent).
    await _renderToPng('assets/icon/icon_monochrome.png', dim, (canvas, size) {
      _paintEmblem(canvas, size, safeFraction: 0.60, monochrome: true);
    });

    expect(File('assets/icon/icon_full.png').existsSync(), isTrue);
    expect(File('assets/icon/icon_foreground.png').existsSync(), isTrue);
    expect(File('assets/icon/icon_background.png').existsSync(), isTrue);
    expect(File('assets/icon/icon_monochrome.png').existsSync(), isTrue);
  });
}
