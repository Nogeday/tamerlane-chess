import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Builds an 8-pointed Seljuk star (Rub el Hizb — two concentric squares
/// rotated 45 degrees) centered at [center] with circumradius [radius].
///
/// Used sparingly as the sole decorative motif: citadels, main menu emblem,
/// and launcher icon.
Path buildSeljukStarPath(Offset center, double radius) {
  final path = Path();
  // Square 1 (axis-aligned corners at 45, 135, 225, 315 deg -> sides vertical/horizontal).
  _addRotatedSquare(path, center, radius, math.pi / 4);
  // Square 2 (diamond corners at 0, 90, 180, 270 deg).
  _addRotatedSquare(path, center, radius, 0);
  return path;
}

void _addRotatedSquare(
  Path path,
  Offset center,
  double radius,
  double startAngle,
) {
  for (int i = 0; i < 4; i++) {
    final angle = startAngle + i * (math.pi / 2);
    final pt = Offset(
      center.dx + radius * math.cos(angle),
      center.dy + radius * math.sin(angle),
    );
    if (i == 0) {
      path.moveTo(pt.dx, pt.dy);
    } else {
      path.lineTo(pt.dx, pt.dy);
    }
  }
  path.close();
}

/// Thin-line 8-pointed Seljuk star ornament widget.
class SeljukStarWidget extends StatelessWidget {
  const SeljukStarWidget({
    super.key,
    required this.size,
    required this.color,
    this.strokeWidth = 1.4,
    this.fillColor,
  });

  final double size;
  final Color color;
  final double strokeWidth;
  final Color? fillColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SeljukStarPainter(
        color: color,
        strokeWidth: strokeWidth,
        fillColor: fillColor,
      ),
    );
  }
}

class _SeljukStarPainter extends CustomPainter {
  const _SeljukStarPainter({
    required this.color,
    required this.strokeWidth,
    this.fillColor,
  });

  final Color color;
  final double strokeWidth;
  final Color? fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - strokeWidth;
    if (radius <= 0) return;

    final path = buildSeljukStarPath(center, radius);
    if (fillColor != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = fillColor!
          ..style = PaintingStyle.fill,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.miter,
    );
  }

  @override
  bool shouldRepaint(covariant _SeljukStarPainter oldDelegate) =>
      color != oldDelegate.color ||
      strokeWidth != oldDelegate.strokeWidth ||
      fillColor != oldDelegate.fillColor;
}
