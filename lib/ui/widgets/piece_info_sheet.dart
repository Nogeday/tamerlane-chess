import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../pieces/piece_painter.dart';
import '../strings_tr.dart';
import '../theme.dart';

/// Shows the long-press piece inspection sheet with a live engine-generated
/// movement diagram (zero duplicated movement rules).
Future<void> showPieceInfoSheet(BuildContext context, {required int piece}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (context) => PieceInfoSheet(piece: piece),
  );
}

class PieceInfoSheet extends StatelessWidget {
  const PieceInfoSheet({super.key, required this.piece});

  final int piece;

  @override
  Widget build(BuildContext context) {
    final kind = Piece.kind(piece);
    final color = Piece.color(piece);
    final modernNote = StringsTr.modernChessDifference(kind);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.lightSquare,
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Center(
                    child: TamerlanePieceWidget(piece: piece, size: 48),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        StringsTr.pieceName(kind),
                        style: AppTheme.headingStyle(size: 22, weight: 700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${StringsTr.colorName(color)} • ${PieceKind.turkishSymbol(kind)}',
                        style: AppTheme.bodyStyle(
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              StringsTr.pieceCardDiagramTitle,
              style: AppTheme.bodyStyle(
                size: 13,
                weight: 600,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: EngineMovementDiagram(pieceKind: kind, pieceColor: color),
            ),
            const SizedBox(height: 16),
            Text(
              StringsTr.pieceCardSpecialTitle,
              style: AppTheme.bodyStyle(
                size: 13,
                weight: 600,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              StringsTr.pieceMovementSummary(kind),
              style: AppTheme.bodyStyle(size: 14, height: 1.45),
            ),
            if (modernNote != null) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.6),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      StringsTr.pieceCardModernNoteTitle,
                      style: AppTheme.bodyStyle(
                        size: 12,
                        weight: 600,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      modernNote,
                      style: AppTheme.bodyStyle(size: 13, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Renders a miniature 11x10 movement diagram generated directly from the
/// real [Position] rules engine (zero hand-coded movement copies).
class EngineMovementDiagram extends StatelessWidget {
  const EngineMovementDiagram({
    super.key,
    required this.pieceKind,
    this.pieceColor = PieceColor.white,
    this.width = 242,
  });

  final int pieceKind;
  final int pieceColor;
  final double width;

  /// Computes exact destination squares from f5 directly via [Position].
  static ({Set<int> quiet, Set<int> capture, int origin}) computeFromEngine(
    int kind,
    int color,
  ) {
    final pos = Position.empty(allowKingExchange: false);
    final origin = Squares.parse('f5');
    pos.sideToMove = color;
    pos.setPiece(origin, Piece.make(color, kind));

    // Place kings out of the way so legality checks stay pure.
    final opp = PieceColor.opponent(color);
    if (!PieceKind.isRoyal(kind)) {
      pos.setPiece(Squares.parse('a1'), Piece.make(color, PieceKind.king));
    }
    pos.setPiece(Squares.parse('k1'), Piece.make(opp, PieceKind.king));

    // For pawns, also place dummy enemy pieces on diagonal capture squares
    // so the engine generates both forward advance and diagonal captures.
    final captureTargets = <int>{};
    if (PieceKind.isPawn(kind)) {
      final dr = PieceColor.forwardDelta(color);
      final left = Squares.fromFileRank(4, 4 + dr);
      final right = Squares.fromFileRank(6, 4 + dr);
      pos.setPiece(left, Piece.make(opp, PieceKind.ferz));
      pos.setPiece(right, Piece.make(opp, PieceKind.ferz));
    }

    pos.rebuildDerivedState();

    final quiet = <int>{};
    for (final m in pos.generateLegalMoves()) {
      if (Move.from(m) != origin) continue;
      final dst = Move.to(m);
      if (pos.board[dst] != Piece.empty) {
        captureTargets.add(dst);
      } else {
        quiet.add(dst);
      }
    }
    return (quiet: quiet, capture: captureTargets, origin: origin);
  }

  @override
  Widget build(BuildContext context) {
    final data = computeFromEngine(pieceKind, pieceColor);
    final cell = width / Squares.files;
    final height = cell * Squares.ranks;
    final piece = Piece.make(pieceColor, pieceKind);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Stack(
        children: <Widget>[
          CustomPaint(
            size: Size(width, height),
            painter: _DiagramPainter(
              quietTargets: data.quiet,
              captureTargets: data.capture,
              originSq: data.origin,
            ),
          ),
          Positioned(
            left: Squares.file(data.origin) * cell,
            top: (9 - Squares.rank(data.origin)) * cell,
            width: cell,
            height: cell,
            child: Center(
              child: TamerlanePieceWidget(piece: piece, size: cell * 0.9),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiagramPainter extends CustomPainter {
  const _DiagramPainter({
    required this.quietTargets,
    required this.captureTargets,
    required this.originSq,
  });

  final Set<int> quietTargets;
  final Set<int> captureTargets;
  final int originSq;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / Squares.files;
    final light = Paint()..color = AppColors.lightSquare;
    final dark = Paint()..color = AppColors.darkSquare;

    for (int sq = 0; sq < Squares.mainBoardCount; sq++) {
      final f = Squares.file(sq);
      final r = Squares.rank(sq);
      final rect = Rect.fromLTWH(f * cell, (9 - r) * cell, cell, cell);
      canvas.drawRect(rect, (f + r).isOdd ? light : dark);

      if (sq == originSq) {
        canvas.drawRect(
          rect,
          Paint()..color = AppColors.accent.withValues(alpha: 0.32),
        );
      } else if (quietTargets.contains(sq)) {
        canvas.drawCircle(
          rect.center,
          cell * 0.24,
          Paint()..color = AppColors.whitePieceStroke.withValues(alpha: 0.72),
        );
        canvas.drawCircle(
          rect.center,
          cell * 0.14,
          Paint()..color = AppColors.accent,
        );
      } else if (captureTargets.contains(sq)) {
        // Crosshair / ring for capture squares (pawns).
        canvas.drawCircle(
          rect.center,
          cell * 0.34,
          Paint()
            ..color = AppColors.checkAlert
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DiagramPainter oldDelegate) => false;
}
