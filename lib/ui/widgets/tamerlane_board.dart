import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../pieces/piece_painter.dart';
import '../pieces/seljuk_star.dart';
import '../strings_tr.dart';
import '../theme.dart';

/// Describes a visual target highlight on the board.
enum TargetHighlightKind {
  quiet,
  capture,
  placement,
  kingExchangePartner,
  citadel,
}

/// Interactive 12.4-unit Tamerlane Chess board widget with:
/// - 11x10 main board + 0.7-unit citadel bands on both flanks
/// - Tap-tap primary interaction + 0.75-square snap to nearest legal target
/// - 1x drag-and-drop (disabled automatically when zoomed > 1x)
/// - InteractiveViewer zoom 1.0x..2.5x with double-tap reset to 1.0x
/// - Smooth <=200ms move animation (disabled when system animations are off)
/// - Full square semantics labels and long-press piece inspection
class TamerlaneBoard extends StatefulWidget {
  const TamerlaneBoard({
    super.key,
    required this.position,
    required this.flipped,
    required this.checkered,
    required this.selectedSquare,
    required this.highlights,
    required this.lastMoveFrom,
    required this.lastMoveTo,
    required this.checkedSquare,
    required this.interactive,
    this.animatedFrom,
    this.animatedTo,
    this.animatedPiece,
    this.animationKey = 0,
    required this.onSquareTap,
    required this.onDirectMove,
    required this.onPieceLongPress,
  });

  final Position position;
  final bool flipped;
  final bool checkered;
  final int? selectedSquare;
  final Map<int, TargetHighlightKind> highlights;
  final int? lastMoveFrom;
  final int? lastMoveTo;
  final int? checkedSquare;
  final bool interactive;

  final int? animatedFrom;
  final int? animatedTo;
  final int? animatedPiece;
  final int animationKey;

  final ValueChanged<int> onSquareTap;
  final void Function(int fromSq, int toSq) onDirectMove;
  final void Function(int sq, int piece) onPieceLongPress;

  static const double totalWidthUnits = 12.4;
  static const double totalHeightUnits = 10.0;
  static const double bandUnits = 0.7;

  @override
  State<TamerlaneBoard> createState() => _TamerlaneBoardState();
}

class _TamerlaneBoardState extends State<TamerlaneBoard>
    with SingleTickerProviderStateMixin {
  final TransformationController _transformController =
      TransformationController();
  late final AnimationController _moveAnimController;

  double _currentScale = 1.0;
  int? _draggingFromSq;
  int _draggingPiece = Piece.empty;
  Offset? _dragPosition;

  @override
  void initState() {
    super.initState();
    _moveAnimController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 170),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed ||
              status == AnimationStatus.dismissed) {
            if (mounted) setState(() {});
          }
        });
    _transformController.addListener(_onTransformChanged);
  }

  @override
  void didUpdateWidget(covariant TamerlaneBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationKey != oldWidget.animationKey &&
        widget.animatedFrom != null &&
        widget.animatedTo != null &&
        widget.animatedPiece != null &&
        widget.animatedPiece != Piece.empty) {
      final disableAnim = MediaQuery.disableAnimationsOf(context);
      if (disableAnim) {
        _moveAnimController.value = 1.0;
      } else {
        _moveAnimController
          ..value = 0.0
          ..forward();
      }
    }
  }

  void _onTransformChanged() {
    final scale = _transformController.value.getMaxScaleOnAxis();
    if ((scale - _currentScale).abs() > 0.01) {
      setState(() {
        _currentScale = scale;
        if (_currentScale > 1.01) {
          _draggingFromSq = null;
          _dragPosition = null;
        }
      });
    }
  }

  void _resetZoom() {
    if (_currentScale > 1.01) {
      _transformController.value = Matrix4.identity();
    }
  }

  @override
  void dispose() {
    _transformController.removeListener(_onTransformChanged);
    _transformController.dispose();
    _moveAnimController.dispose();
    super.dispose();
  }

  Rect _squareRect(int sq, double s) {
    final leftBand = TamerlaneBoard.bandUnits * s;
    if (sq == Squares.citadelWhite) {
      // Next to k2 (file 10, rank 1).
      final row = widget.flipped ? 1 : 8;
      final left = widget.flipped ? 0.0 : leftBand + 11.0 * s;
      return Rect.fromLTWH(left, row * s, leftBand, s);
    }
    if (sq == Squares.citadelBlack) {
      // Next to a9 (file 0, rank 8).
      final row = widget.flipped ? 8 : 1;
      final left = widget.flipped ? leftBand + 11.0 * s : 0.0;
      return Rect.fromLTWH(left, row * s, leftBand, s);
    }
    final f = Squares.file(sq);
    final r = Squares.rank(sq);
    final col = widget.flipped ? (10 - f) : f;
    final row = widget.flipped ? r : (9 - r);
    return Rect.fromLTWH(leftBand + col * s, row * s, s, s);
  }

  int? _hitTestSquare(Offset localPos, double s) {
    // Check citadels first.
    if (_squareRect(Squares.citadelWhite, s).contains(localPos)) {
      return Squares.citadelWhite;
    }
    if (_squareRect(Squares.citadelBlack, s).contains(localPos)) {
      return Squares.citadelBlack;
    }
    final leftBand = TamerlaneBoard.bandUnits * s;
    final x = localPos.dx - leftBand;
    final y = localPos.dy;
    if (x < 0 || x >= 11.0 * s || y < 0 || y >= 10.0 * s) return null;
    final col = (x / s).floor().clamp(0, 10);
    final row = (y / s).floor().clamp(0, 9);
    final file = widget.flipped ? (10 - col) : col;
    final rank = widget.flipped ? row : (9 - row);
    return Squares.fromFileRank(file, rank);
  }

  /// Section 6.2 ergonomics: when a piece is selected and the tap point is
  /// within 0.75 square widths of a legal destination center, snap to the
  /// closest legal destination.
  int? _resolveSnapTarget(Offset localPos, double s) {
    if (widget.highlights.isEmpty) return null;
    final maxDist = 0.75 * s;
    int? bestSq;
    double bestDist = maxDist;
    for (final targetSq in widget.highlights.keys) {
      final center = _squareRect(targetSq, s).center;
      final d = (localPos - center).distance;
      if (d < bestDist) {
        bestDist = d;
        bestSq = targetSq;
      }
    }
    return bestSq;
  }

  void _handleBoardTap(Offset localPos, double s) {
    if (!widget.interactive) return;
    if (widget.selectedSquare != null && widget.highlights.isNotEmpty) {
      final snapped = _resolveSnapTarget(localPos, s);
      if (snapped != null) {
        widget.onSquareTap(snapped);
        return;
      }
    }
    final sq = _hitTestSquare(localPos, s);
    if (sq != null) {
      widget.onSquareTap(sq);
    }
  }

  void _handleLongPress(Offset localPos, double s) {
    final sq = _hitTestSquare(localPos, s);
    if (sq == null) return;
    final p = widget.position.board[sq];
    if (p != Piece.empty) {
      widget.onPieceLongPress(sq, p);
    }
  }

  void _handlePanStart(DragStartDetails details, double s) {
    if (!widget.interactive || _currentScale > 1.01) return;
    final sq = _hitTestSquare(details.localPosition, s);
    if (sq == null) return;
    final p = widget.position.board[sq];
    if (p == Piece.empty || Piece.color(p) != widget.position.sideToMove) {
      return;
    }
    // Select piece so legal highlights appear immediately while dragging.
    if (widget.selectedSquare != sq) {
      widget.onSquareTap(sq);
    }
    setState(() {
      _draggingFromSq = sq;
      _draggingPiece = p;
      _dragPosition = details.localPosition;
    });
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    if (_draggingFromSq == null) return;
    setState(() {
      _dragPosition = details.localPosition;
    });
  }

  void _handlePanEnd(DragEndDetails details, double s) {
    final fromSq = _draggingFromSq;
    final dropPos = _dragPosition;
    setState(() {
      _draggingFromSq = null;
      _draggingPiece = Piece.empty;
      _dragPosition = null;
    });
    if (fromSq == null || dropPos == null) return;
    final snapped = _resolveSnapTarget(dropPos, s);
    if (snapped != null && snapped != fromSq) {
      widget.onDirectMove(fromSq, snapped);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 360.0;
        final maxH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : maxW /
                  (TamerlaneBoard.totalWidthUnits /
                      TamerlaneBoard.totalHeightUnits);

        final s = math.min(
          maxW / TamerlaneBoard.totalWidthUnits,
          maxH / TamerlaneBoard.totalHeightUnits,
        );
        final boardW = s * TamerlaneBoard.totalWidthUnits;
        final boardH = s * TamerlaneBoard.totalHeightUnits;

        return Center(
          child: SizedBox(
            width: boardW,
            height: boardH,
            child: InteractiveViewer(
              transformationController: _transformController,
              minScale: 1.0,
              maxScale: 2.5,
              panEnabled: _currentScale > 1.01,
              scaleEnabled: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onDoubleTap: _resetZoom,
                onTapUp: (d) => _handleBoardTap(d.localPosition, s),
                onLongPressStart: (d) => _handleLongPress(d.localPosition, s),
                onPanStart: _currentScale <= 1.01
                    ? (d) => _handlePanStart(d, s)
                    : null,
                onPanUpdate: _currentScale <= 1.01 ? _handlePanUpdate : null,
                onPanEnd: _currentScale <= 1.01
                    ? (d) => _handlePanEnd(d, s)
                    : null,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    // Static board grid, citadels, coordinates, and highlights.
                    CustomPaint(
                      size: Size(boardW, boardH),
                      painter: _BoardBackgroundPainter(
                        flipped: widget.flipped,
                        checkered: widget.checkered,
                        selectedSquare: widget.selectedSquare,
                        highlights: widget.highlights,
                        lastMoveFrom: widget.lastMoveFrom,
                        lastMoveTo: widget.lastMoveTo,
                        checkedSquare: widget.checkedSquare,
                        squareRect: (sq) => _squareRect(sq, s),
                        squareSize: s,
                      ),
                    ),

                    // Pieces + semantic square targets for screen readers & automation.
                    ..._buildPieceAndSemanticsLayer(s),

                    // Active move animation overlay.
                    if (widget.animatedFrom != null &&
                        widget.animatedTo != null &&
                        widget.animatedPiece != null &&
                        widget.animatedPiece != Piece.empty)
                      AnimatedBuilder(
                        animation: _moveAnimController,
                        builder: (context, _) {
                          if (_moveAnimController.value >= 1.0 ||
                              !_moveAnimController.isAnimating) {
                            return const SizedBox.shrink();
                          }
                          final t = Curves.easeOutCubic.transform(
                            _moveAnimController.value,
                          );
                          final fromRect = _squareRect(widget.animatedFrom!, s);
                          final toRect = _squareRect(widget.animatedTo!, s);
                          final rect = Rect.lerp(fromRect, toRect, t)!;
                          return Positioned.fromRect(
                            rect: rect,
                            child: IgnorePointer(
                              child: Center(
                                child: TamerlanePieceWidget(
                                  piece: widget.animatedPiece!,
                                  size:
                                      math.min(rect.width, rect.height) * 0.92,
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                    // Active 1x drag-and-drop lifted piece ghost.
                    if (_draggingFromSq != null && _dragPosition != null)
                      Positioned(
                        left: _dragPosition!.dx - s * 0.65,
                        top: _dragPosition!.dy - s * 0.65,
                        width: s * 1.3,
                        height: s * 1.3,
                        child: IgnorePointer(
                          child: TamerlanePieceWidget(
                            piece: _draggingPiece,
                            size: s * 1.3,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildPieceAndSemanticsLayer(double s) {
    final widgets = <Widget>[];
    final board = widget.position.board;
    final animInProgress =
        _moveAnimController.isAnimating && _moveAnimController.value < 1.0;

    for (int sq = 0; sq < Squares.totalSquares; sq++) {
      final rect = _squareRect(sq, s);
      final piece = board[sq];
      final hideBecauseDragging = _draggingFromSq == sq;
      final hideBecauseAnimating = animInProgress && widget.animatedTo == sq;
      final isWaiting = piece != Piece.empty && Piece.isWaitingPawn(piece, sq);
      final pieceSize = math.min(rect.width, rect.height) * 0.92;

      widgets.add(
        Positioned.fromRect(
          rect: rect,
          child: Semantics(
            label: StringsTr.squareSemantics(sq, piece),
            button: true,
            onTap: widget.interactive ? () => widget.onSquareTap(sq) : null,
            onLongPress: piece != Piece.empty
                ? () => widget.onPieceLongPress(sq, piece)
                : null,
            child:
                (piece != Piece.empty &&
                    !hideBecauseDragging &&
                    !hideBecauseAnimating)
                ? Center(
                    child: TamerlanePieceWidget(
                      piece: piece,
                      size: pieceSize,
                      isWaiting: isWaiting,
                    ),
                  )
                : const SizedBox.expand(),
          ),
        ),
      );
    }
    return widgets;
  }
}

class _BoardBackgroundPainter extends CustomPainter {
  const _BoardBackgroundPainter({
    required this.flipped,
    required this.checkered,
    required this.selectedSquare,
    required this.highlights,
    required this.lastMoveFrom,
    required this.lastMoveTo,
    required this.checkedSquare,
    required this.squareRect,
    required this.squareSize,
  });

  final bool flipped;
  final bool checkered;
  final int? selectedSquare;
  final Map<int, TargetHighlightKind> highlights;
  final int? lastMoveFrom;
  final int? lastMoveTo;
  final int? checkedSquare;
  final Rect Function(int sq) squareRect;
  final double squareSize;

  static const String _fileLabels = 'abcdefghijk';

  @override
  void paint(Canvas canvas, Size size) {
    final s = squareSize;
    final leftBand = TamerlaneBoard.bandUnits * s;

    // 1. Main 11x10 squares.
    final lightPaint = Paint()..color = AppColors.lightSquare;
    final darkPaint = Paint()..color = AppColors.darkSquare;
    final plainPaint = Paint()..color = AppColors.plainSquare;
    final gridPaint = Paint()
      ..color = const Color(0xFF7D694D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    for (int sq = 0; sq < Squares.mainBoardCount; sq++) {
      final rect = squareRect(sq);
      final f = Squares.file(sq);
      final r = Squares.rank(sq);
      final isLight = (f + r).isOdd;
      canvas.drawRect(
        rect,
        checkered ? (isLight ? lightPaint : darkPaint) : plainPaint,
      );
      if (!checkered) {
        canvas.drawRect(rect, gridPaint);
      }
    }

    // Outer border around main 11x10 board.
    canvas.drawRect(
      Rect.fromLTWH(leftBand, 0, 11.0 * s, 10.0 * s),
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // 2. Citadels (narrow tabs in the 0.7-unit side bands).
    _paintCitadel(
      canvas,
      squareRect(Squares.citadelWhite),
      onRightSide: !flipped,
    );
    _paintCitadel(
      canvas,
      squareRect(Squares.citadelBlack),
      onRightSide: flipped,
    );

    // 3. Last move wash + subtle corner tick (not color-only).
    for (final sq in <int?>[lastMoveFrom, lastMoveTo]) {
      if (sq == null) continue;
      final rect = squareRect(sq);
      canvas.drawRect(
        rect,
        Paint()..color = AppColors.accent.withValues(alpha: 0.28),
      );
      final tick = s * 0.2;
      final corner = Path()
        ..moveTo(rect.left + 1.5, rect.top + tick)
        ..lineTo(rect.left + 1.5, rect.top + 1.5)
        ..lineTo(rect.left + tick, rect.top + 1.5);
      canvas.drawPath(
        corner,
        Paint()
          ..color = AppColors.whitePieceStroke.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // 4. Selected square gold frame.
    if (selectedSquare != null) {
      final rect = squareRect(selectedSquare!).deflate(1.4);
      canvas.drawRect(
        rect,
        Paint()
          ..color = AppColors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }

    // 5. Checked royal alert: brick-red frame + "!" badge (never color-only).
    if (checkedSquare != null) {
      final rect = squareRect(checkedSquare!).deflate(1.4);
      canvas.drawRect(
        rect,
        Paint()..color = AppColors.checkAlert.withValues(alpha: 0.26),
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = AppColors.checkAlert
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );

      final badgeR = math.max(5.5, s * 0.19);
      final badgeCenter = Offset(rect.right - badgeR, rect.top + badgeR);
      canvas.drawCircle(
        badgeCenter,
        badgeR,
        Paint()..color = AppColors.checkAlert,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '!',
          style: TextStyle(
            fontFamily: AppTheme.bodyFont,
            fontSize: badgeR * 1.45,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, badgeCenter - Offset(tp.width / 2, tp.height / 2));
    }

    // 6. Legal destination markers (distinct shapes for each move type).
    for (final entry in highlights.entries) {
      final rect = squareRect(entry.key);
      final center = rect.center;
      final minDim = math.min(rect.width, rect.height);
      switch (entry.value) {
        case TargetHighlightKind.quiet:
          canvas.drawCircle(
            center,
            minDim * 0.17,
            Paint()..color = AppColors.whitePieceStroke.withValues(alpha: 0.55),
          );
          canvas.drawCircle(
            center,
            minDim * 0.11,
            Paint()..color = AppColors.accent,
          );
          break;
        case TargetHighlightKind.capture:
          canvas.drawCircle(
            center,
            minDim * 0.42,
            Paint()
              ..color = AppColors.whitePieceStroke.withValues(alpha: 0.78)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4,
          );
          canvas.drawCircle(
            center,
            minDim * 0.36,
            Paint()
              ..color = AppColors.accent
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6,
          );
          break;
        case TargetHighlightKind.placement:
          final r = minDim * 0.28;
          final diamond = Path()
            ..moveTo(center.dx, center.dy - r)
            ..lineTo(center.dx + r, center.dy)
            ..lineTo(center.dx, center.dy + r)
            ..lineTo(center.dx - r, center.dy)
            ..close();
          canvas.drawPath(
            diamond,
            Paint()..color = AppColors.accent.withValues(alpha: 0.85),
          );
          canvas.drawPath(
            diamond,
            Paint()
              ..color = AppColors.whitePieceStroke
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.8,
          );
          break;
        case TargetHighlightKind.kingExchangePartner:
          // Double ring marker for eligible King Exchange partners.
          canvas.drawCircle(
            center,
            minDim * 0.44,
            Paint()
              ..color = AppColors.accent
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.2,
          );
          canvas.drawCircle(
            center,
            minDim * 0.33,
            Paint()
              ..color = AppColors.whitePieceStroke
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6,
          );
          break;
        case TargetHighlightKind.citadel:
          canvas.drawRect(
            rect.deflate(2.0),
            Paint()
              ..color = AppColors.accent
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.6,
          );
          canvas.drawCircle(
            center,
            minDim * 0.18,
            Paint()..color = AppColors.accent,
          );
          break;
      }
    }

    // 7. Subtle coordinates inside edge squares.
    _paintCoordinates(canvas, s);
  }

  void _paintCitadel(Canvas canvas, Rect rect, {required bool onRightSide}) {
    final r = const Radius.circular(6);
    final rrect = RRect.fromRectAndCorners(
      rect,
      topRight: onRightSide ? r : Radius.zero,
      bottomRight: onRightSide ? r : Radius.zero,
      topLeft: onRightSide ? Radius.zero : r,
      bottomLeft: onRightSide ? Radius.zero : r,
    );

    canvas.drawRRect(rrect, Paint()..color = AppColors.citadel);

    // Subtle thin-line 8-pointed Seljuk star inside each citadel.
    final starRadius = math.min(rect.width, rect.height) * 0.34;
    final starPath = buildSeljukStarPath(rect.center, starRadius);
    canvas.drawPath(
      starPath,
      Paint()
        ..color = AppColors.accent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _paintCoordinates(Canvas canvas, double s) {
    final fontSize = (s * 0.24).clamp(7.0, 11.5);

    // File labels a..k along bottom row squares (bottom-right corner).
    final bottomRank = flipped ? 9 : 0;
    for (int f = 0; f < Squares.files; f++) {
      final sq = Squares.fromFileRank(f, bottomRank);
      final rect = squareRect(sq);
      final isLight = !checkered || (f + bottomRank).isOdd;
      final color = isLight ? const Color(0xFF5D4B34) : const Color(0xFF3E3121);
      final tp = TextPainter(
        text: TextSpan(
          text: _fileLabels[f],
          style: TextStyle(
            fontFamily: AppTheme.bodyFont,
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            color: color,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(rect.right - tp.width - 2.0, rect.bottom - tp.height - 1.5),
      );
    }

    // Rank labels 1..10 along leftmost file squares (top-left corner).
    final leftFile = flipped ? 10 : 0;
    for (int r = 0; r < Squares.ranks; r++) {
      final sq = Squares.fromFileRank(leftFile, r);
      final rect = squareRect(sq);
      final isLight = !checkered || (leftFile + r).isOdd;
      final color = isLight ? const Color(0xFF5D4B34) : const Color(0xFF3E3121);
      final tp = TextPainter(
        text: TextSpan(
          text: '${r + 1}',
          style: TextStyle(
            fontFamily: AppTheme.bodyFont,
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            color: color,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(rect.left + 2.0, rect.top + 1.5));
    }
  }

  @override
  bool shouldRepaint(covariant _BoardBackgroundPainter oldDelegate) => true;
}
