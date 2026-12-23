import '../engine/engine.dart';

/// Difficulty levels for the Tamerlane Chess AI.
enum AiDifficulty { easy, medium, hard }

extension AiDifficultyConfig on AiDifficulty {
  int get defaultMaxDepth {
    switch (this) {
      case AiDifficulty.easy:
        return 2;
      case AiDifficulty.medium:
        return 3;
      case AiDifficulty.hard:
        return 12;
    }
  }

  int get defaultTimeLimitMs {
    switch (this) {
      case AiDifficulty.easy:
        return 1000;
      case AiDifficulty.medium:
        return 2000;
      case AiDifficulty.hard:
        return 4000;
    }
  }

  bool get useQuiescence {
    switch (this) {
      case AiDifficulty.easy:
        return false;
      case AiDifficulty.medium:
      case AiDifficulty.hard:
        return true;
    }
  }

  int get noiseAmplitude {
    switch (this) {
      case AiDifficulty.easy:
        return 60;
      case AiDifficulty.medium:
        return 15;
      case AiDifficulty.hard:
        return 0;
    }
  }
}

/// Static heuristic evaluator for Tamerlane Chess positions.
///
/// Positive scores favor the side to move (`pos.sideToMove`).
abstract final class Evaluator {
  /// Base material values from Section 5 (calibrated over ~2300 games).
  static const List<int> pieceValues = <int>[
    0, // 0: none
    300, // 1: K (King — symmetric when both have one, meaningful if lost with Prince)
    300, // 2: P (Prince)
    300, // 3: A (Adventitious King)
    120, // 4: G (Ferz)
    120, // 5: V (Vizier)
    500, // 6: R (Rook)
    280, // 7: N (Knight)
    250, // 8: T (Picket)
    330, // 9: Z (Giraffe)
    105, // 10: E (Elephant)
    200, // 11: C (Camel)
    120, // 12: W (War Engine)
    80, // 13: 'K
    80, // 14: 'G
    80, // 15: 'V
    150, // 16: 'R
    90, // 17: 'N
    90, // 18: 'T
    90, // 19: 'Z
    80, // 20: 'E
    80, // 21: 'C
    80, // 22: 'W
    140, // 23: 'X (Pawn of Pawns)
  ];

  static final MoveTables _tables = MoveTables.instance;

  /// Pure material balance from White's perspective (used for arena adjudication
  /// and strategic phase/citadel awareness).
  static int materialBalanceWhite(Position pos) {
    int white = 0;
    int black = 0;
    final board = pos.board;
    for (int sq = 0; sq < Squares.totalSquares; sq++) {
      final p = board[sq];
      if (p == 0) continue;
      final val = pieceValues[Piece.kind(p)];
      if (Piece.isWhite(p)) {
        white += val;
      } else {
        black += val;
      }
    }
    return white - black;
  }

  /// Evaluates [pos] in centipawns from the perspective of `pos.sideToMove`.
  static int evaluate(Position pos) {
    if (pos.isCitadelDraw) return 0;

    final board = pos.board;
    int whiteScore = 0;
    int blackScore = 0;
    int whiteMaterial = 0;
    int blackMaterial = 0;
    int totalPieces = 0;

    int whiteBestRoyalSq = Squares.none;
    int whiteBestRoyalRank = 0;
    int blackBestRoyalSq = Squares.none;
    int blackBestRoyalRank = 0;

    // First pass: count total pieces so openness can scale Giraffe & Picket.
    for (int sq = 0; sq < Squares.totalSquares; sq++) {
      if (board[sq] != 0) totalPieces++;
    }
    // Openness ranges from 0 (56 pieces) to ~50 (few pieces left).
    final openness = (56 - totalPieces).clamp(0, 52);

    for (int sq = 0; sq < Squares.totalSquares; sq++) {
      final p = board[sq];
      if (p == 0) continue;

      final isWhite = Piece.isWhite(p);
      final k = Piece.kind(p);
      final mat = pieceValues[k];
      int bonus = 0;

      if (isWhite) {
        whiteMaterial += mat;
      } else {
        blackMaterial += mat;
      }

      if (PieceKind.isRoyal(k)) {
        final rr = PieceKind.royalRank(k);
        if (isWhite) {
          if (rr > whiteBestRoyalRank) {
            whiteBestRoyalRank = rr;
            whiteBestRoyalSq = sq;
          }
        } else {
          if (rr > blackBestRoyalRank) {
            blackBestRoyalRank = rr;
            blackBestRoyalSq = sq;
          }
        }
        // Adventitious King blocking own citadel is slightly useful.
        if (k == PieceKind.adventitiousKing &&
            sq == PieceColor.ownCitadel(isWhite ? 0 : 1)) {
          bonus += 18;
        }
      } else if (Squares.isOnMainBoard(sq)) {
        final f = Squares.file(sq);
        final r = Squares.rank(sq);
        final centerDist = (f - 5).abs() + (r - 4.5).abs();
        final centerBonus = ((9.5 - centerDist) * 2.2).round();

        if (PieceKind.isPawn(k)) {
          final progress = isWhite ? (r - 2) : (7 - r);
          if (progress > 0) {
            // Stronger pawns get bigger advancement bonuses.
            final weight =
                (k == PieceKind.pawnRook ||
                    k == PieceKind.pawnOfPawns ||
                    k == PieceKind.pawnKing)
                ? 10
                : 7;
            bonus += progress * weight;
            if (progress >= 5) {
              bonus += (progress - 4) * 14;
            }
          }
          // Waiting pawn ready to drop is valuable.
          if (Piece.isWaitingPawn(p, sq)) {
            bonus += 45;
          }
        } else {
          switch (k) {
            case PieceKind.rook:
              bonus += _rookMobility(board, sq, isWhite) * 4;
              bonus += (5 - (f - 5).abs()) * 2;
              break;
            case PieceKind.giraffe:
              // Giraffe grows much stronger as board opens up.
              final mob = _giraffeMobility(board, sq, isWhite);
              bonus += mob * 6 + (openness * 1.2).round();
              bonus += centerBonus ~/ 2;
              break;
            case PieceKind.picket:
              // Picket also dislikes crowded boards and shines on open diagonals.
              final mob = _picketMobility(board, sq, isWhite);
              bonus += mob * 5 + openness;
              bonus += centerBonus ~/ 2;
              break;
            case PieceKind.knight:
              bonus +=
                  centerBonus +
                  _leaperMobility(board, _tables.knightTargets[sq], isWhite) *
                      4;
              break;
            case PieceKind.camel:
              bonus +=
                  (centerBonus * 3) ~/ 4 +
                  _leaperMobility(board, _tables.camelTargets[sq], isWhite) * 3;
              break;
            case PieceKind.warEngine:
              bonus +=
                  centerBonus ~/ 2 +
                  _leaperMobility(
                        board,
                        _tables.warEngineTargets[sq],
                        isWhite,
                      ) *
                      3;
              break;
            case PieceKind.elephant:
              bonus +=
                  centerBonus ~/ 2 +
                  _leaperMobility(board, _tables.elephantTargets[sq], isWhite) *
                      3;
              break;
            case PieceKind.ferz:
            case PieceKind.vizier:
              bonus += (centerBonus * 2) ~/ 3;
              break;
          }
        }
      }

      if (isWhite) {
        whiteScore += mat + bonus;
      } else {
        blackScore += mat + bonus;
      }
    }

    // Extra royalty safety bonus (having 2+ royals disables check rules).
    if (pos.royalCount(PieceColor.white) >= 2) whiteScore += 45;
    if (pos.royalCount(PieceColor.black) >= 2) blackScore += 45;

    // Pawn of Pawns arrival progress bonus.
    whiteScore += pos.arrivalsWhite * 22;
    blackScore += pos.arrivalsBlack * 22;

    // Special rights minor value.
    if (pos.hasKingExchangeRight(PieceColor.white)) whiteScore += 14;
    if (pos.hasKingExchangeRight(PieceColor.black)) blackScore += 14;
    if (pos.hasCitadelSwapRight(PieceColor.white)) whiteScore += 8;
    if (pos.hasCitadelSwapRight(PieceColor.black)) blackScore += 8;

    // Citadel awareness:
    // Behind side wants its highest royal close to opponent's citadel (a9 for White, k2 for Black).
    // Ahead side wants to stop the losing side's royal from reaching the citadel.
    final matDiff = whiteMaterial - blackMaterial;
    if (matDiff < -140 &&
        whiteBestRoyalSq != Squares.none &&
        board[Squares.citadelBlack] == 0) {
      final dist = _citadelApproachDistance(whiteBestRoyalSq, PieceColor.white);
      // Max Chebyshev distance across board is ~10. Closer to a9 => higher rescue value.
      final urgency = ((-matDiff).clamp(140, 700)) ~/ 35; // 4..20
      whiteScore += (10 - dist) * urgency;
      if (dist <= 1) {
        // Adjacent to opponent citadel — threatening immediate draw!
        whiteScore += 90;
      }
    } else if (matDiff > 140 &&
        blackBestRoyalSq != Squares.none &&
        board[Squares.citadelWhite] == 0) {
      final dist = _citadelApproachDistance(blackBestRoyalSq, PieceColor.black);
      final urgency = ((matDiff).clamp(140, 700)) ~/ 35; // 4..20
      blackScore += (10 - dist) * urgency;
      if (dist <= 1) {
        blackScore += 90;
      }
    }

    final diff = whiteScore - blackScore;
    return pos.sideToMove == PieceColor.white ? diff : -diff;
  }

  static int _citadelApproachDistance(int sq, int color) {
    if (sq == PieceColor.opponentCitadel(color)) return 0;
    if (!Squares.isOnMainBoard(sq)) return 10;
    final f = Squares.file(sq);
    final r = Squares.rank(sq);
    if (color == PieceColor.white) {
      // Closest entry squares to bc are a8 (0,7), a9 (0,8), a10 (0,9).
      final dr = r < 7 ? (7 - r) : 0;
      final d = f > dr ? f : dr;
      return d.clamp(0, 10);
    } else {
      // Closest entry squares to wc are k1 (10,0), k2 (10,1), k3 (10,2).
      final df = 10 - f;
      final dr = r > 2 ? (r - 2) : 0;
      final d = df > dr ? df : dr;
      return d.clamp(0, 10);
    }
  }

  static int _leaperMobility(List<int> board, List<int> targets, bool isWhite) {
    final ownBit = isWhite ? 0 : 0x20;
    int count = 0;
    for (int i = 0; i < targets.length; i++) {
      final p = board[targets[i]];
      if (p == 0 || (p & 0x20) != ownBit) count++;
    }
    return count;
  }

  static int _rookMobility(List<int> board, int sq, bool isWhite) {
    final ownBit = isWhite ? 0 : 0x20;
    int count = 0;
    final rays = _tables.rookRays[sq];
    for (int r = 0; r < rays.length; r++) {
      final ray = rays[r];
      for (int i = 0; i < ray.length; i++) {
        final p = board[ray[i]];
        if (p == 0) {
          count++;
        } else {
          if ((p & 0x20) != ownBit) count++;
          break;
        }
      }
    }
    return count;
  }

  static int _picketMobility(List<int> board, int sq, bool isWhite) {
    final ownBit = isWhite ? 0 : 0x20;
    int count = 0;
    final rays = _tables.picketRays[sq];
    for (int r = 0; r < rays.length; r++) {
      final ray = rays[r];
      if (board[ray[0]] != 0) continue;
      for (int i = 1; i < ray.length; i++) {
        final p = board[ray[i]];
        if (p == 0) {
          count++;
        } else {
          if ((p & 0x20) != ownBit) count++;
          break;
        }
      }
    }
    return count;
  }

  static int _giraffeMobility(List<int> board, int sq, bool isWhite) {
    final ownBit = isWhite ? 0 : 0x20;
    int count = 0;
    final paths = _tables.giraffePaths[sq];
    for (int p = 0; p < paths.length; p++) {
      final path = paths[p];
      if (board[path[0]] != 0 || board[path[1]] != 0 || board[path[2]] != 0) {
        continue;
      }
      for (int i = 3; i < path.length; i++) {
        final occ = board[path[i]];
        if (occ == 0) {
          count++;
        } else {
          if ((occ & 0x20) != ownBit) count++;
          break;
        }
      }
    }
    return count;
  }
}
