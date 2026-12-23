import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../theme.dart';

/// Renders any Tamerlane Chess piece (12 piece kinds + 11 pawn kinds) in a
/// 100x100 logical coordinate system using crisp matte silhouettes.
///
/// Outer contour strokes are drawn UNDER the solid fill so even slender shapes
/// (such as Black Picket and Black War Engine) keep rich dark body contrast
/// at 29 dp phone board size while preserving crisp high-contrast edges on both
/// light and dark squares.
class TamerlanePieceWidget extends StatelessWidget {
  const TamerlanePieceWidget({
    super.key,
    required this.piece,
    this.size = 40,
    this.isWaiting = false,
  });

  final int piece;
  final double size;
  final bool isWaiting;

  @override
  Widget build(BuildContext context) {
    if (piece == Piece.empty) return SizedBox.square(dimension: size);
    return CustomPaint(
      size: Size.square(size),
      painter: TamerlanePiecePainter(piece: piece, isWaiting: isWaiting),
    );
  }
}

class TamerlanePiecePainter extends CustomPainter {
  const TamerlanePiecePainter({
    required this.piece,
    this.isWaiting = false,
    this.overrideFill,
    this.overrideStroke,
  });

  final int piece;
  final bool isWaiting;
  final Color? overrideFill;
  final Color? overrideStroke;

  @override
  void paint(Canvas canvas, Size size) {
    if (piece == Piece.empty) return;
    canvas.save();
    canvas.scale(size.width / 100.0, size.height / 100.0);

    final isWhite = Piece.isWhite(piece);
    final fillColor =
        overrideFill ??
        (isWhite ? AppColors.whitePieceFill : AppColors.blackPieceFill);
    final strokeColor =
        overrideStroke ??
        (isWhite ? AppColors.whitePieceStroke : AppColors.blackPieceStroke);

    paintPieceOn100Canvas(
      canvas,
      kind: Piece.kind(piece),
      fillColor: fillColor,
      strokeColor: strokeColor,
      isWaiting: isWaiting,
    );

    canvas.restore();
  }

  /// Exposed static painter so adaptive launcher icon generators reuse the
  /// exact same vector silhouette geometry.
  static void paintPieceOn100Canvas(
    Canvas canvas, {
    required int kind,
    required Color fillColor,
    required Color strokeColor,
    bool isWaiting = false,
  }) {
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Outer contour drawn UNDER fill (so effective visible border is half
    // strokeWidth outside the silhouette — zero interior darkening/washout!).
    final outerStrokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final detailPaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    if (PieceKind.isPawn(kind)) {
      _drawPawn(
        canvas,
        kind,
        fillPaint,
        outerStrokePaint,
        detailPaint,
        isWaiting,
      );
      return;
    }

    _drawMajorPiece(canvas, kind, fillPaint, outerStrokePaint, detailPaint);
  }

  /// Draws outer stroke UNDER fill so the piece interior stays 100% solid.
  static void _drawOutlinedPath(
    Canvas canvas,
    Path path,
    Paint fill,
    Paint outerStroke,
  ) {
    canvas.drawPath(path, outerStroke);
    canvas.drawPath(path, fill);
  }

  static void _drawOutlinedCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Paint fill,
    Paint outerStroke,
  ) {
    canvas.drawCircle(center, radius, outerStroke);
    canvas.drawCircle(center, radius, fill);
  }

  static void _drawPawn(
    Canvas canvas,
    int pawnKind,
    Paint fill,
    Paint outerStroke,
    Paint detail,
    bool isWaiting,
  ) {
    // Shared pawn pedestal across all 11 pawn types (y = 67..93).
    final base = Path()
      ..moveTo(21, 92)
      ..lineTo(79, 92)
      ..lineTo(74, 82)
      ..lineTo(66, 74)
      ..lineTo(70, 67)
      ..lineTo(30, 67)
      ..lineTo(34, 74)
      ..lineTo(26, 82)
      ..close();

    if (pawnKind == PieceKind.pawnOfPawns) {
      // Classic round-headed pawn.
      final neck = Path()
        ..moveTo(41, 69)
        ..lineTo(44, 50)
        ..lineTo(56, 50)
        ..lineTo(59, 69)
        ..close();
      _drawOutlinedPath(canvas, neck, fill, outerStroke);
      _drawOutlinedCircle(
        canvas,
        const Offset(50, 35),
        17.5,
        fill,
        outerStroke,
      );

      if (isWaiting) {
        canvas.drawCircle(
          const Offset(50, 35),
          8.5,
          Paint()
            ..color = AppColors.accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2,
        );
      }
    } else {
      // Target piece silhouette scaled ~60% seated solidly on the pawn collar.
      final targetKind = PieceKind.promotionTarget(pawnKind);
      canvas.save();
      canvas.translate(20, 12);
      canvas.scale(0.60, 0.60);
      final scaledOuter = Paint()
        ..color = outerStroke.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;
      final scaledDetail = Paint()
        ..color = detail.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;
      _drawMajorPiece(
        canvas,
        targetKind,
        fill,
        scaledOuter,
        scaledDetail,
        compactForPawn: true,
      );
      canvas.restore();
    }

    // Draw pedestal last so the collar cleanly anchors the miniature silhouette.
    _drawOutlinedPath(canvas, base, fill, outerStroke);
    canvas.drawLine(const Offset(33, 75), const Offset(67, 75), detail);
  }

  static void _drawMajorPiece(
    Canvas canvas,
    int kind,
    Paint fill,
    Paint outerStroke,
    Paint detail, {
    bool compactForPawn = false,
  }) {
    switch (kind) {
      case PieceKind.king:
        _drawKing(canvas, fill, outerStroke, detail);
        break;
      case PieceKind.prince:
        _drawPrince(canvas, fill, outerStroke, detail, compactForPawn);
        break;
      case PieceKind.adventitiousKing:
        _drawAdventitiousKing(canvas, fill, outerStroke);
        break;
      case PieceKind.ferz:
        _drawFerz(canvas, fill, outerStroke, detail, compactForPawn);
        break;
      case PieceKind.vizier:
        _drawVizier(canvas, fill, outerStroke, detail, compactForPawn);
        break;
      case PieceKind.rook:
        _drawRook(canvas, fill, outerStroke, detail, compactForPawn);
        break;
      case PieceKind.knight:
        _drawKnight(canvas, fill, outerStroke, detail, compactForPawn);
        break;
      case PieceKind.picket:
        _drawPicket(canvas, fill, outerStroke, detail, compactForPawn);
        break;
      case PieceKind.giraffe:
        _drawGiraffe(canvas, fill, outerStroke, detail, compactForPawn);
        break;
      case PieceKind.elephant:
        _drawElephant(canvas, fill, outerStroke, detail, compactForPawn);
        break;
      case PieceKind.camel:
        _drawCamel(canvas, fill, outerStroke, detail, compactForPawn);
        break;
      case PieceKind.warEngine:
        _drawWarEngine(canvas, fill, outerStroke, detail, compactForPawn);
        break;
    }
  }

  /// 1. King (Şah): Wide three-pointed imperial crown with three tip orbs.
  static void _drawKing(
    Canvas canvas,
    Paint fill,
    Paint outerStroke,
    Paint detail,
  ) {
    final crown = Path()
      ..moveTo(19, 89)
      ..lineTo(81, 89)
      ..lineTo(77, 76)
      ..lineTo(85, 29)
      ..lineTo(64, 46)
      ..lineTo(50, 20)
      ..lineTo(36, 46)
      ..lineTo(15, 29)
      ..lineTo(23, 76)
      ..close();

    _drawOutlinedPath(canvas, crown, fill, outerStroke);
    _drawOutlinedCircle(canvas, const Offset(50, 14), 5.2, fill, outerStroke);
    _drawOutlinedCircle(canvas, const Offset(15, 25), 4.0, fill, outerStroke);
    _drawOutlinedCircle(canvas, const Offset(85, 25), 4.0, fill, outerStroke);

    canvas.drawLine(const Offset(24, 75), const Offset(76, 75), detail);
    canvas.drawLine(const Offset(26, 65), const Offset(74, 65), detail);
  }

  /// 2. Prince (Şehzade): Compact single-pointed coronet (distinct from 3-point King).
  static void _drawPrince(
    Canvas canvas,
    Paint fill,
    Paint outerStroke,
    Paint detail,
    bool compactForPawn,
  ) {
    final body = Path()
      ..moveTo(25, 92)
      ..lineTo(75, 92)
      ..lineTo(71, 76)
      ..lineTo(75, 52)
      ..quadraticBezierTo(60, 48, 50, 19)
      ..quadraticBezierTo(40, 48, 25, 52)
      ..lineTo(29, 76)
      ..close();

    _drawOutlinedPath(canvas, body, fill, outerStroke);
    _drawOutlinedCircle(canvas, const Offset(50, 15), 4.8, fill, outerStroke);

    if (!compactForPawn) {
      canvas.drawLine(const Offset(29, 75), const Offset(71, 75), detail);
      canvas.drawLine(const Offset(30, 65), const Offset(70, 65), detail);
    }
  }

  /// 3. Adventitious King (Yapma Şah): Hollow open-center crown ("içi boş taç").
  static void _drawAdventitiousKing(
    Canvas canvas,
    Paint fill,
    Paint outerStroke,
  ) {
    final outer = Path()
      ..moveTo(19, 89)
      ..lineTo(81, 89)
      ..lineTo(85, 29)
      ..lineTo(65, 45)
      ..lineTo(50, 16)
      ..lineTo(35, 45)
      ..lineTo(15, 29)
      ..close();

    final hole = Path()
      ..moveTo(33, 74)
      ..lineTo(67, 74)
      ..lineTo(69, 49)
      ..lineTo(58, 57)
      ..lineTo(50, 37)
      ..lineTo(42, 57)
      ..lineTo(31, 49)
      ..close();

    final ring = Path.combine(PathOperation.difference, outer, hole);
    final ringStroke = Paint()
      ..color = outerStroke.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.drawPath(ring, fill);
    canvas.drawPath(outer, ringStroke);
    canvas.drawPath(hole, ringStroke);
  }

  /// 4. Ferz: Bold diagonal diamond finial ("baklava başlık").
  static void _drawFerz(
    Canvas canvas,
    Paint fill,
    Paint outerStroke,
    Paint detail,
    bool compactForPawn,
  ) {
    if (compactForPawn) {
      // Short sturdy stem anchoring diamond cleanly to the pawn collar.
      final stem = Path()
        ..moveTo(40, 94)
        ..lineTo(60, 94)
        ..lineTo(57, 72)
        ..lineTo(43, 72)
        ..close();
      _drawOutlinedPath(canvas, stem, fill, outerStroke);
    } else {
      final base = Path()
        ..moveTo(26, 89)
        ..lineTo(74, 89)
        ..lineTo(64, 71)
        ..lineTo(36, 71)
        ..close();
      _drawOutlinedPath(canvas, base, fill, outerStroke);
    }

    final diamond = Path()
      ..moveTo(50, 11)
      ..lineTo(81, 43)
      ..lineTo(50, 75)
      ..lineTo(19, 43)
      ..close();
    _drawOutlinedPath(canvas, diamond, fill, outerStroke);

    final inner = Path()
      ..moveTo(50, 29)
      ..lineTo(64, 43)
      ..lineTo(50, 57)
      ..lineTo(36, 43)
      ..close();
    canvas.drawPath(inner, detail);
  }

  /// 5. Vizier (Vezir): Bold orthogonal cross finial ("artı başlık").
  static void _drawVizier(
    Canvas canvas,
    Paint fill,
    Paint outerStroke,
    Paint detail,
    bool compactForPawn,
  ) {
    if (compactForPawn) {
      final stem = Path()
        ..moveTo(40, 94)
        ..lineTo(60, 94)
        ..lineTo(59, 70)
        ..lineTo(41, 70)
        ..close();
      _drawOutlinedPath(canvas, stem, fill, outerStroke);
    } else {
      final base = Path()
        ..moveTo(26, 89)
        ..lineTo(74, 89)
        ..lineTo(64, 71)
        ..lineTo(36, 71)
        ..close();
      _drawOutlinedPath(canvas, base, fill, outerStroke);
    }

    final cross = Path()
      ..moveTo(40, 13)
      ..lineTo(60, 13)
      ..lineTo(60, 32)
      ..lineTo(80, 32)
      ..lineTo(80, 52)
      ..lineTo(60, 52)
      ..lineTo(60, 73)
      ..lineTo(40, 73)
      ..lineTo(40, 52)
      ..lineTo(20, 52)
      ..lineTo(20, 32)
      ..lineTo(40, 32)
      ..close();
    _drawOutlinedPath(canvas, cross, fill, outerStroke);

    canvas.drawCircle(
      const Offset(50, 42),
      4.2,
      Paint()
        ..color = detail.color
        ..style = PaintingStyle.fill,
    );
  }

  /// 6. Rook (Kale): Sturdy 3-battlement castle tower.
  static void _drawRook(
    Canvas canvas,
    Paint fill,
    Paint outerStroke,
    Paint detail,
    bool compactForPawn,
  ) {
    final tower = Path()
      ..moveTo(19, 91)
      ..lineTo(81, 91)
      ..lineTo(76, 77)
      ..lineTo(68, 72)
      ..lineTo(68, 38)
      ..lineTo(77, 33)
      ..lineTo(77, 15)
      ..lineTo(63, 15)
      ..lineTo(63, 25)
      ..lineTo(56, 25)
      ..lineTo(56, 15)
      ..lineTo(44, 15)
      ..lineTo(44, 25)
      ..lineTo(37, 25)
      ..lineTo(37, 15)
      ..lineTo(23, 15)
      ..lineTo(23, 33)
      ..lineTo(32, 38)
      ..lineTo(32, 72)
      ..lineTo(24, 77)
      ..close();

    _drawOutlinedPath(canvas, tower, fill, outerStroke);

    if (!compactForPawn) {
      canvas.drawLine(const Offset(32, 39), const Offset(68, 39), detail);
      canvas.drawLine(const Offset(29, 75), const Offset(71, 75), detail);
    }
  }

  /// 7. Knight (At): Sculpted horse head profile facing left.
  static void _drawKnight(
    Canvas canvas,
    Paint fill,
    Paint outerStroke,
    Paint detail,
    bool compactForPawn,
  ) {
    final horse = Path()
      ..moveTo(21, 91)
      ..lineTo(79, 91)
      ..lineTo(75, 76)
      ..cubicTo(79, 51, 74, 27, 56, 17)
      ..lineTo(52, 10)
      ..lineTo(44, 18)
      ..lineTo(36, 13)
      ..lineTo(34, 24)
      ..lineTo(16, 46)
      ..lineTo(22, 57)
      ..lineTo(36, 53)
      ..cubicTo(42, 58, 34, 70, 25, 76)
      ..close();

    _drawOutlinedPath(canvas, horse, fill, outerStroke);

    canvas.drawCircle(
      const Offset(37, 36),
      3.5,
      Paint()
        ..color = detail.color
        ..style = PaintingStyle.fill,
    );
    if (!compactForPawn) {
      final mane = Path()
        ..moveTo(57, 26)
        ..quadraticBezierTo(68, 45, 65, 72);
      canvas.drawPath(mane, detail);
      canvas.drawLine(const Offset(26, 80), const Offset(74, 80), detail);
    }
  }

  /// 8. Picket (Öncü): Bold lance with large solid triangular pennant flag.
  static void _drawPicket(
    Canvas canvas,
    Paint fill,
    Paint outerStroke,
    Paint detail,
    bool compactForPawn,
  ) {
    // Unified lance + wide solid pennant so Black Picket keeps bold dark fill.
    final silhouette = Path()
      ..moveTo(19, 91)
      ..lineTo(55, 91)
      ..lineTo(48, 79)
      ..lineTo(40, 76)
      ..lineTo(40, 58)
      // Wide bold triangular pennant streaming right.
      ..lineTo(88, 39)
      ..lineTo(40, 21)
      // Sharp spearhead.
      ..lineTo(45, 21)
      ..lineTo(33, 8)
      ..lineTo(21, 21)
      ..lineTo(27, 21)
      ..lineTo(27, 76)
      ..lineTo(22, 79)
      ..close();

    _drawOutlinedPath(canvas, silhouette, fill, outerStroke);

    if (!compactForPawn) {
      canvas.drawLine(const Offset(34, 23), const Offset(34, 77), detail);
      canvas.drawLine(const Offset(40, 39), const Offset(68, 39), detail);
    }
  }

  /// 9. Giraffe (Zürafa): Tall slender slanted neck with small horned head.
  static void _drawGiraffe(
    Canvas canvas,
    Paint fill,
    Paint outerStroke,
    Paint detail,
    bool compactForPawn,
  ) {
    final silhouette = Path()
      ..moveTo(21, 91)
      ..lineTo(77, 91)
      ..lineTo(73, 74)
      ..lineTo(63, 66)
      // Tall slender angled neck rising right-upward.
      ..lineTo(75, 24)
      ..lineTo(78, 12) // horn 2
      ..lineTo(70, 17)
      ..lineTo(65, 10) // horn 1
      ..lineTo(61, 18)
      // Horizontal muzzle facing left.
      ..lineTo(38, 20)
      ..lineTo(38, 30)
      ..lineTo(56, 31)
      // Front line of long slender neck.
      ..lineTo(41, 66)
      ..lineTo(26, 74)
      ..close();

    _drawOutlinedPath(canvas, silhouette, fill, outerStroke);

    canvas.drawCircle(
      const Offset(55, 24),
      2.6,
      Paint()
        ..color = detail.color
        ..style = PaintingStyle.fill,
    );
    if (!compactForPawn) {
      canvas.drawCircle(
        const Offset(57, 46),
        2.8,
        Paint()
          ..color = detail.color
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        const Offset(51, 60),
        2.8,
        Paint()
          ..color = detail.color
          ..style = PaintingStyle.fill,
      );
      canvas.drawLine(const Offset(26, 80), const Offset(72, 80), detail);
    }
  }

  /// 10. Elephant (Fil): Broad domed head, curving downward trunk, curved tusk.
  static void _drawElephant(
    Canvas canvas,
    Paint fill,
    Paint outerStroke,
    Paint detail,
    bool compactForPawn,
  ) {
    final head = Path()
      ..moveTo(30, 90)
      ..lineTo(81, 90)
      ..lineTo(79, 75)
      ..cubicTo(87, 58, 86, 29, 68, 19)
      ..cubicTo(52, 12, 29, 21, 26, 40)
      ..cubicTo(23, 55, 23, 66, 16, 68)
      ..cubicTo(11, 70, 13, 78, 21, 78)
      ..cubicTo(32, 78, 37, 66, 39, 56)
      ..lineTo(35, 76)
      ..close();

    _drawOutlinedPath(canvas, head, fill, outerStroke);

    final tusk = Path()
      ..moveTo(40, 53)
      ..quadraticBezierTo(25, 56, 13, 47)
      ..quadraticBezierTo(25, 65, 42, 62)
      ..close();
    _drawOutlinedPath(canvas, tusk, fill, outerStroke);

    canvas.drawCircle(
      const Offset(42, 37),
      3.4,
      Paint()
        ..color = detail.color
        ..style = PaintingStyle.fill,
    );
    if (!compactForPawn) {
      final ear = Path()
        ..moveTo(57, 29)
        ..cubicTo(74, 29, 77, 54, 59, 61);
      canvas.drawPath(ear, detail);
    }
  }

  /// 11. Camel (Deve): Pronounced rounded central hump + low S-curved neck.
  static void _drawCamel(
    Canvas canvas,
    Paint fill,
    Paint outerStroke,
    Paint detail,
    bool compactForPawn,
  ) {
    final body = Path()
      ..moveTo(19, 91)
      ..lineTo(83, 91)
      ..lineTo(80, 75)
      ..cubicTo(85, 53, 74, 22, 58, 22)
      ..cubicTo(45, 22, 41, 45, 34, 53)
      ..cubicTo(29, 56, 26, 48, 26, 39)
      ..lineTo(12, 37)
      ..lineTo(12, 46)
      ..lineTo(22, 48)
      ..cubicTo(19, 63, 26, 71, 34, 75)
      ..lineTo(24, 79)
      ..close();

    _drawOutlinedPath(canvas, body, fill, outerStroke);

    canvas.drawCircle(
      const Offset(20, 41),
      2.6,
      Paint()
        ..color = detail.color
        ..style = PaintingStyle.fill,
    );
    if (!compactForPawn) {
      final humpLine = Path()
        ..moveTo(46, 52)
        ..quadraticBezierTo(58, 33, 70, 54);
      canvas.drawPath(humpLine, detail);
      canvas.drawLine(const Offset(24, 81), const Offset(78, 81), detail);
    }
  }

  /// 12. War Engine (Mancınık): Solid triangular siege frame + thick diagonal throwing arm.
  static void _drawWarEngine(
    Canvas canvas,
    Paint fill,
    Paint outerStroke,
    Paint detail,
    bool compactForPawn,
  ) {
    // Bold diagonal catapult arm + boulder payload (drawn as one solid silhouette
    // with the A-frame so Black War Engine stays richly dark at 29 dp!).
    final arm = Path()
      ..moveTo(27, 68)
      ..lineTo(73, 18)
      ..lineTo(83, 27)
      ..lineTo(37, 77)
      ..close();
    _drawOutlinedPath(canvas, arm, fill, outerStroke);
    _drawOutlinedCircle(canvas, const Offset(80, 21), 9.5, fill, outerStroke);

    // Solid triangular timber siege frame + heavy bottom carriage beam.
    final frame = Path()
      ..moveTo(14, 88)
      ..lineTo(86, 88)
      ..lineTo(86, 75)
      ..lineTo(76, 75)
      ..lineTo(50, 34)
      ..lineTo(24, 75)
      ..lineTo(14, 75)
      ..close();
    _drawOutlinedPath(canvas, frame, fill, outerStroke);

    // Crisp interior truss detail lines (keeps dark body solid without hollowing out!).
    if (!compactForPawn) {
      final tri = Path()
        ..moveTo(35, 74)
        ..lineTo(65, 74)
        ..lineTo(50, 50)
        ..close();
      canvas.drawPath(tri, detail);
      canvas.drawCircle(const Offset(28, 88), 5.0, fill);
      canvas.drawCircle(const Offset(28, 88), 5.0, detail);
      canvas.drawCircle(const Offset(72, 88), 5.0, fill);
      canvas.drawCircle(const Offset(72, 88), 5.0, detail);
    }
  }

  @override
  bool shouldRepaint(covariant TamerlanePiecePainter oldDelegate) =>
      piece != oldDelegate.piece ||
      isWaiting != oldDelegate.isWaiting ||
      overrideFill != oldDelegate.overrideFill ||
      overrideStroke != oldDelegate.overrideStroke;
}
