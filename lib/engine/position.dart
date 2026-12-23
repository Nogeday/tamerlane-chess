import 'dart:typed_data';

import 'move.dart';
import 'pieces.dart';
import 'squares.dart';
import 'tables.dart';
import 'zobrist.dart';

/// Bit flags for special rights stored in [Position.rights].
abstract final class GameRights {
  static const int whiteKingExchange = 1 << 0; // X
  static const int blackKingExchange = 1 << 1; // x
  static const int whiteCitadelSwap = 1 << 2; // C
  static const int blackCitadelSwap = 1 << 3; // c
  static const int all =
      whiteKingExchange |
      blackKingExchange |
      whiteCitadelSwap |
      blackCitadelSwap;
}

enum GameStatus { ongoing, whiteWins, blackWins, draw }

enum GameEndReason {
  none,
  checkmate,
  stalemate,
  citadelDraw,
  threefoldRepetition,
  fiftyMoveRule,
  agreement,
  resignation,
}

final class GameOutcome {
  const GameOutcome(this.status, this.reason);

  static const GameOutcome ongoing = GameOutcome(
    GameStatus.ongoing,
    GameEndReason.none,
  );

  final GameStatus status;
  final GameEndReason reason;

  bool get isGameOver => status != GameStatus.ongoing;
}

final class _UndoRecord {
  int sq0 = Squares.none;
  int prev0 = 0;
  int sq1 = Squares.none;
  int prev1 = 0;
  int sq2 = Squares.none;
  int prev2 = 0;

  int prevRights = 0;
  int prevArrivalsWhite = 0;
  int prevArrivalsBlack = 0;
  bool prevCitadelDraw = false;
  int prevHalfMoveClock = 0;
  int prevZobristLo = 0;
  int prevZobristHi = 0;
}

/// Mutable Tamerlane Chess board position with fast in-place [makeMove] and
/// [unmakeMove], incremental Zobrist hashing, and full rules enforcement.
final class Position {
  Position.empty({this.allowKingExchange = true})
    : board = Uint8List(Squares.totalSquares),
      _whiteRoyals = Int16List(8),
      _blackRoyals = Int16List(8),
      _undoStack = <_UndoRecord>[] {
    rebuildDerivedState();
  }

  factory Position.initial({bool allowKingExchange = true}) {
    return Position.fromTfen(initialTfen, allowKingExchange: allowKingExchange);
  }

  factory Position.fromTfen(String tfen, {bool allowKingExchange = true}) {
    final pos = Position.empty(allowKingExchange: allowKingExchange);
    final parts = tfen.trim().split(RegExp(r'\s+'));
    if (parts.length != 5) {
      throw FormatException('TFEN must have 5 fields, got ${parts.length}');
    }

    // 1. Board ranks 10 down to 1.
    final rankTokens = parts[0].split('/');
    if (rankTokens.length != Squares.ranks) {
      throw FormatException('TFEN board must have 10 ranks');
    }
    for (int rankIdx = 0; rankIdx < Squares.ranks; rankIdx++) {
      final rank = (Squares.ranks - 1) - rankIdx;
      final token = rankTokens[rankIdx];
      int file = 0;
      int i = 0;
      while (i < token.length) {
        final code = token.codeUnitAt(i);
        if (code >= 48 && code <= 57) {
          int num = 0;
          while (i < token.length) {
            final c = token.codeUnitAt(i);
            if (c >= 48 && c <= 57) {
              num = num * 10 + (c - 48);
              i++;
            } else {
              break;
            }
          }
          file += num;
        } else if (token[i] == "'") {
          if (i + 1 >= token.length) {
            throw FormatException('Dangling apostrophe in TFEN rank $token');
          }
          if (file >= Squares.files) {
            throw FormatException('Too many files in TFEN rank $token');
          }
          pos.board[Squares.fromFileRank(file, rank)] = Piece.fromTfenChar(
            token[i + 1],
            isPawn: true,
          );
          file++;
          i += 2;
        } else {
          if (file >= Squares.files) {
            throw FormatException('Too many files in TFEN rank $token');
          }
          pos.board[Squares.fromFileRank(file, rank)] = Piece.fromTfenChar(
            token[i],
            isPawn: false,
          );
          file++;
          i++;
        }
      }
      if (file != Squares.files) {
        throw FormatException(
          'TFEN rank $token has $file files, expected ${Squares.files}',
        );
      }
    }

    // 2. Citadels: wc then bc.
    final citadels = parts[1];
    if (citadels.length != 2) {
      throw FormatException('TFEN citadels must be 2 characters: $citadels');
    }
    if (citadels[0] != '-') {
      pos.board[Squares.citadelWhite] = Piece.fromTfenChar(
        citadels[0],
        isPawn: false,
      );
    }
    if (citadels[1] != '-') {
      pos.board[Squares.citadelBlack] = Piece.fromTfenChar(
        citadels[1],
        isPawn: false,
      );
    }

    // 3. Side to move.
    if (parts[2] == 'w') {
      pos.sideToMove = PieceColor.white;
    } else if (parts[2] == 'b') {
      pos.sideToMove = PieceColor.black;
    } else {
      throw FormatException('Invalid TFEN side to move: ${parts[2]}');
    }

    // 4. Rights (XxCc or -).
    int r = 0;
    if (parts[3] != '-') {
      for (int i = 0; i < parts[3].length; i++) {
        switch (parts[3][i]) {
          case 'X':
            r |= GameRights.whiteKingExchange;
            break;
          case 'x':
            r |= GameRights.blackKingExchange;
            break;
          case 'C':
            r |= GameRights.whiteCitadelSwap;
            break;
          case 'c':
            r |= GameRights.blackCitadelSwap;
            break;
          default:
            throw FormatException('Invalid TFEN right: ${parts[3][i]}');
        }
      }
    }
    pos.rights = r;

    // 5. Pawn of Pawns arrivals (2 digits).
    final arr = parts[4];
    if (arr.length != 2) {
      throw FormatException('TFEN arrivals must be 2 digits: $arr');
    }
    final aw = arr.codeUnitAt(0) - 48;
    final ab = arr.codeUnitAt(1) - 48;
    if (aw < 0 || aw > 3 || ab < 0 || ab > 3) {
      throw FormatException('Invalid TFEN arrivals: $arr');
    }
    pos.arrivalsWhite = aw;
    pos.arrivalsBlack = ab;

    pos.rebuildDerivedState();
    return pos;
  }

  static const String initialTfen =
      "e1c1w1w1c1e/rntzvkgztnr/'r'n't'z'v'k'g'e'c'w'x/11/11/11/11/'X'W'C'E'G'K'V'Z'T'N'R/RNTZGKVZTNR/E1C1W1W1C1E -- w XxCc 00";

  static final MoveTables _tables = MoveTables.instance;
  static final Zobrist _zobrist = Zobrist.instance;

  final Uint8List board;
  final bool allowKingExchange;

  int sideToMove = PieceColor.white;
  int rights = 0;
  int arrivalsWhite = 0;
  int arrivalsBlack = 0;
  bool citadelDrawClaimed = false;
  int halfMoveClock = 0;

  int zobristLo = 0;
  int zobristHi = 0;

  // Derived O(1) caches kept in sync by _setSquare and rebuildDerivedState.
  final Int16List _whiteRoyals;
  final Int16List _blackRoyals;
  int _whiteRoyalCount = 0;
  int _blackRoyalCount = 0;
  int _whiteWaitSq = Squares.none;
  int _blackWaitSq = Squares.none;

  final List<_UndoRecord> _undoStack;
  int _ply = 0;

  int get ply => _ply;

  int royalCount(int color) =>
      color == PieceColor.white ? _whiteRoyalCount : _blackRoyalCount;

  int waitingPawnSquare(int color) =>
      color == PieceColor.white ? _whiteWaitSq : _blackWaitSq;

  int arrivals(int color) =>
      color == PieceColor.white ? arrivalsWhite : arrivalsBlack;

  bool hasKingExchangeRight(int color) =>
      (rights &
          (color == PieceColor.white
              ? GameRights.whiteKingExchange
              : GameRights.blackKingExchange)) !=
      0;

  bool hasCitadelSwapRight(int color) =>
      (rights &
          (color == PieceColor.white
              ? GameRights.whiteCitadelSwap
              : GameRights.blackCitadelSwap)) !=
      0;

  /// Sets a square directly (for test construction). Call [rebuildDerivedState]
  /// after manual edits.
  void setPiece(int sq, int piece) {
    board[sq] = piece;
  }

  /// Creates an independent deep copy of this position.
  Position clone() {
    final copy = Position.empty(allowKingExchange: allowKingExchange);
    copy.board.setAll(0, board);
    copy.sideToMove = sideToMove;
    copy.rights = rights;
    copy.arrivalsWhite = arrivalsWhite;
    copy.arrivalsBlack = arrivalsBlack;
    copy.citadelDrawClaimed = citadelDrawClaimed;
    copy.halfMoveClock = halfMoveClock;
    copy.rebuildDerivedState();
    return copy;
  }

  /// Recomputes royal lists, waiting pawn squares, and Zobrist hash from board.
  void rebuildDerivedState() {
    _whiteRoyalCount = 0;
    _blackRoyalCount = 0;
    _whiteWaitSq = Squares.none;
    _blackWaitSq = Squares.none;

    for (int sq = 0; sq < Squares.totalSquares; sq++) {
      final p = board[sq];
      if (p == 0) continue;
      if (Piece.isRoyal(p)) {
        if (Piece.isWhite(p)) {
          _whiteRoyals[_whiteRoyalCount++] = sq;
        } else {
          _blackRoyals[_blackRoyalCount++] = sq;
        }
      } else if (Piece.isWaitingPawn(p, sq)) {
        if (Piece.isWhite(p)) {
          _whiteWaitSq = sq;
        } else {
          _blackWaitSq = sq;
        }
      }
    }

    final (lo, hi) = computeZobristFromScratch();
    zobristLo = lo;
    zobristHi = hi;
  }

  (int, int) computeZobristFromScratch() {
    int lo = 0;
    int hi = 0;
    for (int sq = 0; sq < Squares.totalSquares; sq++) {
      final p = board[sq];
      if (p != 0) {
        final idx = Zobrist.pieceIndex(p, sq);
        lo ^= _zobrist.pieceLo[idx];
        hi ^= _zobrist.pieceHi[idx];
      }
    }
    if (sideToMove == PieceColor.black) {
      lo ^= _zobrist.sideBlackLo;
      hi ^= _zobrist.sideBlackHi;
    }
    lo ^= _zobrist.rightsLo[rights & 0x0F];
    hi ^= _zobrist.rightsHi[rights & 0x0F];
    lo ^= _zobrist.arrivalsWhiteLo[arrivalsWhite & 0x03];
    hi ^= _zobrist.arrivalsWhiteHi[arrivalsWhite & 0x03];
    lo ^= _zobrist.arrivalsBlackLo[arrivalsBlack & 0x03];
    hi ^= _zobrist.arrivalsBlackHi[arrivalsBlack & 0x03];
    return (lo & 0xFFFFFFFF, hi & 0xFFFFFFFF);
  }

  String get zobristHex => Zobrist.toHex(zobristLo, zobristHi);

  /// Highest royal rank currently on the board for [color] (3=K, 2=P, 1=A, 0=none).
  int highestRoyalRank(int color) {
    final royals = color == PieceColor.white ? _whiteRoyals : _blackRoyals;
    final count = color == PieceColor.white
        ? _whiteRoyalCount
        : _blackRoyalCount;
    int best = 0;
    for (int i = 0; i < count; i++) {
      final r = PieceKind.royalRank(Piece.kind(board[royals[i]]));
      if (r > best) best = r;
    }
    return best;
  }

  /// Returns the square of [color]'s sole royal piece, or [Squares.none] if
  /// [color] does not have exactly one royal piece.
  int soleRoyalSquare(int color) {
    if (color == PieceColor.white) {
      return _whiteRoyalCount == 1 ? _whiteRoyals[0] : Squares.none;
    }
    return _blackRoyalCount == 1 ? _blackRoyals[0] : Squares.none;
  }

  /// True if either side's sole remaining royal piece is standing in the
  /// opponent's citadel (Section 2.8 immediate draw rule).
  bool isSoleRoyalInOpponentCitadel() {
    if (_whiteRoyalCount == 1 && _whiteRoyals[0] == Squares.citadelBlack) {
      return true;
    }
    if (_blackRoyalCount == 1 && _blackRoyals[0] == Squares.citadelWhite) {
      return true;
    }
    return false;
  }

  bool get isCitadelDraw =>
      citadelDrawClaimed || isSoleRoyalInOpponentCitadel();

  /// Returns true if [color] currently has exactly one royal piece, it is on
  /// the main board (not inside a citadel), and it is attacked by the opponent.
  bool isInCheck(int color) {
    final royalSq = soleRoyalSquare(color);
    if (royalSq == Squares.none || Squares.isCitadel(royalSq)) {
      return false;
    }
    return isSquareAttacked(royalSq, PieceColor.opponent(color));
  }

  /// Returns true if main-board square [sq] is attacked by any piece of [byColor].
  /// Citadels are never attacked (Section 2.1, 2.6).
  bool isSquareAttacked(int sq, int byColor) {
    if (!Squares.isOnMainBoard(sq)) return false;

    final colorBit = byColor == PieceColor.black ? 0x20 : 0;

    // 1. Royalty (K, P, A) — includes attacks from a royal standing in a citadel!
    final kingN = _tables.kingAttackNeighbors[sq];
    for (int i = 0; i < kingN.length; i++) {
      final p = board[kingN[i]];
      if (p != 0 && (p & 0x20) == colorBit) {
        final k = p & 0x1F;
        if (k == PieceKind.king ||
            k == PieceKind.prince ||
            k == PieceKind.adventitiousKing) {
          return true;
        }
      }
    }

    // 2. Pawns (non-waiting; waiting pawns live on their own last rank and can
    // never occupy a pawnAttackSource square, so any pawn here attacks sq).
    final pawnSrc = _tables.pawnAttackSources[byColor][sq];
    for (int i = 0; i < pawnSrc.length; i++) {
      final p = board[pawnSrc[i]];
      if (p != 0 && (p & 0x20) == colorBit && PieceKind.isPawn(p & 0x1F)) {
        return true;
      }
    }

    // 3. Fast leapers: Ferz, Vizier, Knight, Elephant, Camel, War Engine.
    final ferzPiece = Piece.make(byColor, PieceKind.ferz);
    final ferzList = _tables.ferzTargets[sq];
    for (int i = 0; i < ferzList.length; i++) {
      if (board[ferzList[i]] == ferzPiece) return true;
    }

    final vizierPiece = Piece.make(byColor, PieceKind.vizier);
    final vizierList = _tables.vizierTargets[sq];
    for (int i = 0; i < vizierList.length; i++) {
      if (board[vizierList[i]] == vizierPiece) return true;
    }

    final knightPiece = Piece.make(byColor, PieceKind.knight);
    final knightList = _tables.knightTargets[sq];
    for (int i = 0; i < knightList.length; i++) {
      if (board[knightList[i]] == knightPiece) return true;
    }

    final elephantPiece = Piece.make(byColor, PieceKind.elephant);
    final elephantList = _tables.elephantTargets[sq];
    for (int i = 0; i < elephantList.length; i++) {
      if (board[elephantList[i]] == elephantPiece) return true;
    }

    final camelPiece = Piece.make(byColor, PieceKind.camel);
    final camelList = _tables.camelTargets[sq];
    for (int i = 0; i < camelList.length; i++) {
      if (board[camelList[i]] == camelPiece) return true;
    }

    final warPiece = Piece.make(byColor, PieceKind.warEngine);
    final warList = _tables.warEngineTargets[sq];
    for (int i = 0; i < warList.length; i++) {
      if (board[warList[i]] == warPiece) return true;
    }

    // 4. Rook orthogonal rays.
    final rookPiece = Piece.make(byColor, PieceKind.rook);
    final rRays = _tables.rookRays[sq];
    for (int r = 0; r < rRays.length; r++) {
      final ray = rRays[r];
      for (int i = 0; i < ray.length; i++) {
        final p = board[ray[i]];
        if (p != 0) {
          if (p == rookPiece) return true;
          break;
        }
      }
    }

    // 5. Picket diagonal rays (first square must be empty; distance >= 2).
    final picketPiece = Piece.make(byColor, PieceKind.picket);
    final pRays = _tables.picketRays[sq];
    for (int r = 0; r < pRays.length; r++) {
      final ray = pRays[r];
      if (board[ray[0]] != 0) continue;
      for (int i = 1; i < ray.length; i++) {
        final p = board[ray[i]];
        if (p != 0) {
          if (p == picketPiece) return true;
          break;
        }
      }
    }

    // 6. Giraffe reverse rays: >= 3 empty orthogonal steps, then 1 diagonal step.
    final giraffePiece = Piece.make(byColor, PieceKind.giraffe);
    final gRays = _tables.giraffeReverseRays[sq];
    for (int r = 0; r < gRays.length; r++) {
      final ray = gRays[r];
      final steps = ray.emptySteps;
      for (int i = 0; i < steps.length; i++) {
        if (board[steps[i]] != 0) break;
        if (i >= 2) {
          final a = ray.attackerA[i];
          if (a != Squares.none && board[a] == giraffePiece) return true;
          final b = ray.attackerB[i];
          if (b != Squares.none && board[b] == giraffePiece) return true;
        }
      }
    }

    return false;
  }

  void _setSquare(int sq, int newPiece) {
    final oldPiece = board[sq];
    if (oldPiece == newPiece) return;

    if (oldPiece != 0) {
      final oldIdx = Zobrist.pieceIndex(oldPiece, sq);
      zobristLo ^= _zobrist.pieceLo[oldIdx];
      zobristHi ^= _zobrist.pieceHi[oldIdx];

      if (Piece.isRoyal(oldPiece)) {
        _removeRoyal(Piece.color(oldPiece), sq);
      } else if (Piece.isWaitingPawn(oldPiece, sq)) {
        if (Piece.isWhite(oldPiece)) {
          _whiteWaitSq = Squares.none;
        } else {
          _blackWaitSq = Squares.none;
        }
      }
    }

    board[sq] = newPiece;

    if (newPiece != 0) {
      final newIdx = Zobrist.pieceIndex(newPiece, sq);
      zobristLo ^= _zobrist.pieceLo[newIdx];
      zobristHi ^= _zobrist.pieceHi[newIdx];

      if (Piece.isRoyal(newPiece)) {
        _addRoyal(Piece.color(newPiece), sq);
      } else if (Piece.isWaitingPawn(newPiece, sq)) {
        if (Piece.isWhite(newPiece)) {
          _whiteWaitSq = sq;
        } else {
          _blackWaitSq = sq;
        }
      }
    }
  }

  void _addRoyal(int color, int sq) {
    if (color == PieceColor.white) {
      _whiteRoyals[_whiteRoyalCount++] = sq;
    } else {
      _blackRoyals[_blackRoyalCount++] = sq;
    }
  }

  void _removeRoyal(int color, int sq) {
    if (color == PieceColor.white) {
      for (int i = 0; i < _whiteRoyalCount; i++) {
        if (_whiteRoyals[i] == sq) {
          _whiteRoyals[i] = _whiteRoyals[--_whiteRoyalCount];
          return;
        }
      }
    } else {
      for (int i = 0; i < _blackRoyalCount; i++) {
        if (_blackRoyals[i] == sq) {
          _blackRoyals[i] = _blackRoyals[--_blackRoyalCount];
          return;
        }
      }
    }
  }

  void _setRights(int newRights) {
    if (rights == newRights) return;
    zobristLo ^= _zobrist.rightsLo[rights & 0x0F];
    zobristHi ^= _zobrist.rightsHi[rights & 0x0F];
    rights = newRights;
    zobristLo ^= _zobrist.rightsLo[rights & 0x0F];
    zobristHi ^= _zobrist.rightsHi[rights & 0x0F];
  }

  void _setArrivals(int color, int value) {
    if (color == PieceColor.white) {
      if (arrivalsWhite == value) return;
      zobristLo ^= _zobrist.arrivalsWhiteLo[arrivalsWhite & 0x03];
      zobristHi ^= _zobrist.arrivalsWhiteHi[arrivalsWhite & 0x03];
      arrivalsWhite = value;
      zobristLo ^= _zobrist.arrivalsWhiteLo[arrivalsWhite & 0x03];
      zobristHi ^= _zobrist.arrivalsWhiteHi[arrivalsWhite & 0x03];
    } else {
      if (arrivalsBlack == value) return;
      zobristLo ^= _zobrist.arrivalsBlackLo[arrivalsBlack & 0x03];
      zobristHi ^= _zobrist.arrivalsBlackHi[arrivalsBlack & 0x03];
      arrivalsBlack = value;
      zobristLo ^= _zobrist.arrivalsBlackLo[arrivalsBlack & 0x03];
      zobristHi ^= _zobrist.arrivalsBlackHi[arrivalsBlack & 0x03];
    }
  }

  /// Applies a move in-place and pushes an undo record onto the internal stack.
  void makeMove(int move) {
    final _UndoRecord rec;
    if (_ply < _undoStack.length) {
      rec = _undoStack[_ply];
    } else {
      rec = _UndoRecord();
      _undoStack.add(rec);
    }
    _ply++;

    rec.prevRights = rights;
    rec.prevArrivalsWhite = arrivalsWhite;
    rec.prevArrivalsBlack = arrivalsBlack;
    rec.prevCitadelDraw = citadelDrawClaimed;
    rec.prevHalfMoveClock = halfMoveClock;
    rec.prevZobristLo = zobristLo;
    rec.prevZobristHi = zobristHi;
    rec.sq2 = Squares.none;
    rec.prev2 = 0;

    final us = sideToMove;
    final fromSq = Move.from(move);
    final toSq = Move.to(move);
    final type = Move.type(move);
    final movingPiece = board[fromSq];
    final targetPiece = board[toSq];

    rec.sq0 = fromSq;
    rec.prev0 = movingPiece;
    rec.sq1 = toSq;
    rec.prev1 = targetPiece;

    bool resetClock = targetPiece != 0 || Piece.isPawn(movingPiece);

    switch (type) {
      case MoveType.normal:
        final promo = Move.promoKind(move);
        final placedPiece = promo != 0 ? Piece.make(us, promo) : movingPiece;
        _setSquare(fromSq, 0);
        _setSquare(toSq, placedPiece);

        // Pawn of Pawns 1st or 3rd arrival increments arrival counter.
        if (Piece.isPawnOfPawns(movingPiece) &&
            Squares.isOnMainBoard(toSq) &&
            Squares.rank(toSq) == PieceColor.lastRank(us)) {
          _setArrivals(us, arrivals(us) + 1);
        }
        break;

      case MoveType.secondArrivalTeleport:
        final homeSq = Move.aux(move);
        rec.sq2 = homeSq;
        rec.prev2 = board[homeSq];
        resetClock = true;
        _setSquare(fromSq, 0);
        _setSquare(toSq, 0);
        _setSquare(homeSq, movingPiece);
        _setArrivals(us, 2);
        break;

      case MoveType.placement:
        resetClock = true;
        _setSquare(fromSq, 0);
        _setSquare(toSq, movingPiece);
        break;

      case MoveType.kingExchange:
        final partnerPiece = board[toSq];
        _setSquare(fromSq, partnerPiece);
        _setSquare(toSq, movingPiece);
        final mask = us == PieceColor.white
            ? GameRights.whiteKingExchange
            : GameRights.blackKingExchange;
        _setRights(rights & ~mask);
        break;

      case MoveType.citadelDraw:
        _setSquare(fromSq, 0);
        _setSquare(toSq, movingPiece);
        citadelDrawClaimed = true;
        break;

      case MoveType.citadelSwap:
        final partnerSq = Move.aux(move);
        final partnerPiece = board[partnerSq];
        rec.sq2 = partnerSq;
        rec.prev2 = partnerPiece;
        _setSquare(fromSq, 0);
        _setSquare(partnerSq, movingPiece);
        _setSquare(toSq, partnerPiece);
        final mask = us == PieceColor.white
            ? GameRights.whiteCitadelSwap
            : GameRights.blackCitadelSwap;
        _setRights(rights & ~mask);
        break;
    }

    halfMoveClock = resetClock ? 0 : halfMoveClock + 1;

    sideToMove = PieceColor.opponent(us);
    zobristLo = (zobristLo ^ _zobrist.sideBlackLo) & 0xFFFFFFFF;
    zobristHi = (zobristHi ^ _zobrist.sideBlackHi) & 0xFFFFFFFF;
  }

  /// Reverts the most recent [makeMove] in-place.
  void unmakeMove() {
    final rec = _undoStack[--_ply];

    if (rec.sq2 != Squares.none) {
      _setSquare(rec.sq2, rec.prev2);
    }
    _setSquare(rec.sq1, rec.prev1);
    _setSquare(rec.sq0, rec.prev0);

    sideToMove = PieceColor.opponent(sideToMove);
    rights = rec.prevRights;
    arrivalsWhite = rec.prevArrivalsWhite;
    arrivalsBlack = rec.prevArrivalsBlack;
    citadelDrawClaimed = rec.prevCitadelDraw;
    halfMoveClock = rec.prevHalfMoveClock;
    zobristLo = rec.prevZobristLo;
    zobristHi = rec.prevZobristHi;
  }

  /// Generates all legal moves for [sideToMove].
  /// Returns an empty list if the game is already over (e.g. citadel draw).
  List<int> generateLegalMoves() {
    final out = <int>[];
    if (isCitadelDraw) return out;

    final us = sideToMove;
    final opp = PieceColor.opponent(us);
    final oppRoyalCount = royalCount(opp);
    final maxRoyalRank = highestRoyalRank(us);

    // 1. Standard piece & pawn moves + citadel entry moves.
    for (int sq = 0; sq < Squares.totalSquares; sq++) {
      final p = board[sq];
      if (p == 0 || Piece.color(p) != us) continue;
      _generatePieceMoves(sq, p, us, opp, oppRoyalCount, maxRoyalRank, out);
    }

    // 2. Waiting Pawn of Pawns placement moves (optional, counts as a move).
    final waitSq = waitingPawnSquare(us);
    if (waitSq != Squares.none) {
      _generatePlacementMoves(waitSq, us, opp, out);
    }

    // 3. King Exchange (Section 2.7): only when sole royal on main board,
    // right available, setting enabled, and either in check or no other legal moves.
    if (allowKingExchange && hasKingExchangeRight(us)) {
      final soleSq = soleRoyalSquare(us);
      if (soleSq != Squares.none &&
          !Squares.isCitadel(soleSq) &&
          (out.isEmpty || isInCheck(us))) {
        _generateKingExchangeMoves(soleSq, us, out);
      }
    }

    return out;
  }

  /// Generates only tactical moves (captures and promotions) for quiescence search.
  List<int> generateTacticalMoves() {
    final all = generateLegalMoves();
    final out = <int>[];
    for (final m in all) {
      final t = Move.type(m);
      if (t == MoveType.citadelDraw ||
          t == MoveType.citadelSwap ||
          t == MoveType.secondArrivalTeleport ||
          Move.promoKind(m) != 0) {
        out.add(m);
      } else if (t == MoveType.normal && board[Move.to(m)] != 0) {
        out.add(m);
      } else if (t == MoveType.placement) {
        out.add(m);
      }
    }
    return out;
  }

  bool _canCaptureTarget(int target, int toSq, int opp, int oppRoyalCount) {
    if (target == 0) return false;
    if (Piece.color(target) != opp) return false;
    if (Piece.isWaitingPawn(target, toSq)) return false;
    if (Piece.isRoyal(target) && oppRoyalCount == 1) return false;
    return true;
  }

  void _tryAddLegal(int move, int us, List<int> out) {
    makeMove(move);
    final illegal = isInCheck(us);
    unmakeMove();
    if (!illegal) {
      out.add(move);
    }
  }

  void _generatePieceMoves(
    int sq,
    int piece,
    int us,
    int opp,
    int oppRoyalCount,
    int maxRoyalRank,
    List<int> out,
  ) {
    final k = Piece.kind(piece);

    if (PieceKind.isRoyal(k)) {
      // Main board neighbors (works for both main board squares and exiting citadels).
      final neighbors = _tables.kingBoardNeighbors[sq];
      for (int i = 0; i < neighbors.length; i++) {
        final dst = neighbors[i];
        final target = board[dst];
        if (target == 0 || _canCaptureTarget(target, dst, opp, oppRoyalCount)) {
          _tryAddLegal(Move.make(sq, dst), us, out);
        }
      }

      // Citadel entry from main board.
      if (Squares.isOnMainBoard(sq)) {
        final adjCitadel = _tables.adjacentCitadel[sq];
        if (adjCitadel != Squares.none && board[adjCitadel] == 0) {
          final oppCitadel = PieceColor.opponentCitadel(us);
          final ownCitadel = PieceColor.ownCitadel(us);

          if (adjCitadel == oppCitadel &&
              PieceKind.royalRank(k) == maxRoyalRank) {
            // Opponent citadel entry: always allowed to claim draw.
            _tryAddLegal(
              Move.make(sq, adjCitadel, type: MoveType.citadelDraw),
              us,
              out,
            );

            // Optional citadel swap with another non-citadel royal of our side.
            if (hasCitadelSwapRight(us)) {
              final royals = us == PieceColor.white
                  ? _whiteRoyals
                  : _blackRoyals;
              final count = us == PieceColor.white
                  ? _whiteRoyalCount
                  : _blackRoyalCount;
              for (int i = 0; i < count; i++) {
                final partnerSq = royals[i];
                if (partnerSq != sq && !Squares.isCitadel(partnerSq)) {
                  _tryAddLegal(
                    Move.make(
                      sq,
                      adjCitadel,
                      type: MoveType.citadelSwap,
                      aux: partnerSq,
                    ),
                    us,
                    out,
                  );
                }
              }
            }
          } else if (adjCitadel == ownCitadel &&
              k == PieceKind.adventitiousKing) {
            // Only Adventitious King may enter own citadel.
            _tryAddLegal(Move.make(sq, adjCitadel), us, out);
          }
        }
      }
      return;
    }

    if (PieceKind.isPawn(k)) {
      // Waiting Pawn of Pawns cannot make normal pawn moves.
      if (Piece.isWaitingPawn(piece, sq)) return;

      final f = Squares.file(sq);
      final r = Squares.rank(sq);
      final dr = PieceColor.forwardDelta(us);
      final nr = r + dr;
      if (nr < 0 || nr >= Squares.ranks) return;

      final lastRank = PieceColor.lastRank(us);

      // Quiet forward push.
      final pushSq = Squares.fromFileRank(f, nr);
      if (board[pushSq] == 0) {
        _addPawnDestination(sq, pushSq, k, us, nr == lastRank, out);
      }

      // Forward diagonal captures.
      final caps = _tables.pawnCaptureTargets[us][sq];
      for (int i = 0; i < caps.length; i++) {
        final dst = caps[i];
        final target = board[dst];
        if (_canCaptureTarget(target, dst, opp, oppRoyalCount)) {
          _addPawnDestination(sq, dst, k, us, nr == lastRank, out);
        }
      }
      return;
    }

    switch (k) {
      case PieceKind.ferz:
        _generateLeaperMoves(
          sq,
          _tables.ferzTargets[sq],
          us,
          opp,
          oppRoyalCount,
          out,
        );
        break;
      case PieceKind.vizier:
        _generateLeaperMoves(
          sq,
          _tables.vizierTargets[sq],
          us,
          opp,
          oppRoyalCount,
          out,
        );
        break;
      case PieceKind.knight:
        _generateLeaperMoves(
          sq,
          _tables.knightTargets[sq],
          us,
          opp,
          oppRoyalCount,
          out,
        );
        break;
      case PieceKind.elephant:
        _generateLeaperMoves(
          sq,
          _tables.elephantTargets[sq],
          us,
          opp,
          oppRoyalCount,
          out,
        );
        break;
      case PieceKind.camel:
        _generateLeaperMoves(
          sq,
          _tables.camelTargets[sq],
          us,
          opp,
          oppRoyalCount,
          out,
        );
        break;
      case PieceKind.warEngine:
        _generateLeaperMoves(
          sq,
          _tables.warEngineTargets[sq],
          us,
          opp,
          oppRoyalCount,
          out,
        );
        break;
      case PieceKind.rook:
        final rays = _tables.rookRays[sq];
        for (int r = 0; r < rays.length; r++) {
          final ray = rays[r];
          for (int i = 0; i < ray.length; i++) {
            final dst = ray[i];
            final target = board[dst];
            if (target == 0) {
              _tryAddLegal(Move.make(sq, dst), us, out);
            } else {
              if (_canCaptureTarget(target, dst, opp, oppRoyalCount)) {
                _tryAddLegal(Move.make(sq, dst), us, out);
              }
              break;
            }
          }
        }
        break;
      case PieceKind.picket:
        final rays = _tables.picketRays[sq];
        for (int r = 0; r < rays.length; r++) {
          final ray = rays[r];
          // First diagonal square must be empty; cannot stop or capture there.
          if (board[ray[0]] != 0) continue;
          for (int i = 1; i < ray.length; i++) {
            final dst = ray[i];
            final target = board[dst];
            if (target == 0) {
              _tryAddLegal(Move.make(sq, dst), us, out);
            } else {
              if (_canCaptureTarget(target, dst, opp, oppRoyalCount)) {
                _tryAddLegal(Move.make(sq, dst), us, out);
              }
              break;
            }
          }
        }
        break;
      case PieceKind.giraffe:
        final paths = _tables.giraffePaths[sq];
        for (int p = 0; p < paths.length; p++) {
          final path = paths[p];
          if (board[path[0]] != 0 ||
              board[path[1]] != 0 ||
              board[path[2]] != 0) {
            continue;
          }
          for (int i = 3; i < path.length; i++) {
            final dst = path[i];
            final target = board[dst];
            if (target == 0) {
              _tryAddLegal(Move.make(sq, dst), us, out);
            } else {
              if (_canCaptureTarget(target, dst, opp, oppRoyalCount)) {
                _tryAddLegal(Move.make(sq, dst), us, out);
              }
              break;
            }
          }
        }
        break;
    }
  }

  void _generateLeaperMoves(
    int sq,
    Uint8List targets,
    int us,
    int opp,
    int oppRoyalCount,
    List<int> out,
  ) {
    for (int i = 0; i < targets.length; i++) {
      final dst = targets[i];
      final target = board[dst];
      if (target == 0 || _canCaptureTarget(target, dst, opp, oppRoyalCount)) {
        _tryAddLegal(Move.make(sq, dst), us, out);
      }
    }
  }

  void _addPawnDestination(
    int sq,
    int dst,
    int pawnKind,
    int us,
    bool isPromotionRank,
    List<int> out,
  ) {
    if (!isPromotionRank) {
      _tryAddLegal(Move.make(sq, dst), us, out);
      return;
    }

    if (pawnKind == PieceKind.pawnOfPawns) {
      final count = arrivals(us);
      if (count == 0) {
        // 1st arrival: becomes waiting pawn on last rank.
        _tryAddLegal(Move.make(sq, dst), us, out);
      } else if (count == 1) {
        // 2nd arrival: teleports to f3/f8; illegal if a royal piece is there.
        final homeSq = PieceColor.pawnOfPawnsHomeSq(us);
        final homePiece = board[homeSq];
        if (homePiece != 0 && Piece.isRoyal(homePiece)) {
          return;
        }
        _tryAddLegal(
          Move.make(sq, dst, type: MoveType.secondArrivalTeleport, aux: homeSq),
          us,
          out,
        );
      } else {
        // 3rd arrival: promotes to Adventitious King.
        _tryAddLegal(
          Move.make(sq, dst, promoKind: PieceKind.adventitiousKing),
          us,
          out,
        );
      }
      return;
    }

    final promo = PieceKind.promotionTarget(pawnKind);
    _tryAddLegal(Move.make(sq, dst, promoKind: promo), us, out);
  }

  void _generatePlacementMoves(int waitSq, int us, int opp, List<int> out) {
    final ownLastRank = PieceColor.lastRank(us);
    final capsTable = _tables.pawnCaptureTargets[us];

    for (int dst = 0; dst < Squares.mainBoardCount; dst++) {
      if (Squares.rank(dst) == ownLastRank) continue;

      final occ = board[dst];
      if (occ != 0) {
        if (Piece.isRoyal(occ) || Piece.isWaitingPawn(occ, dst)) continue;
      }

      // Check the 1 or 2 forward diagonal squares from dst.
      final diags = capsTable[dst];
      int enemyCount = 0;
      int singleEnemySq = Squares.none;
      for (int i = 0; i < diags.length; i++) {
        final dSq = diags[i];
        final dp = board[dSq];
        if (dp != 0 &&
            Piece.color(dp) == opp &&
            !Piece.isWaitingPawn(dp, dSq)) {
          enemyCount++;
          singleEnemySq = dSq;
        }
      }
      if (enemyCount == 0) continue;

      final move = Move.make(waitSq, dst, type: MoveType.placement);
      makeMove(move);
      final selfInCheck = isInCheck(us);
      if (!selfInCheck) {
        if (enemyCount == 2) {
          out.add(move);
        } else {
          // Single enemy target: legal iff that piece has zero legal own moves
          // (including citadel moves if royal, excluding King Exchange).
          if (!_pieceHasAnyLegalOwnMove(singleEnemySq)) {
            out.add(move);
          }
        }
      }
      unmakeMove();
    }
  }

  /// Checks whether the piece at [sq] (belonging to [sideToMove]) has at least
  /// one legal move of its own (including citadel moves, excluding King Exchange
  /// and waiting-pawn placement).
  bool _pieceHasAnyLegalOwnMove(int sq) {
    final p = board[sq];
    if (p == 0) return false;
    final side = sideToMove;
    if (Piece.color(p) != side) return false;

    final opp = PieceColor.opponent(side);
    final tmp = <int>[];
    _generatePieceMoves(
      sq,
      p,
      side,
      opp,
      royalCount(opp),
      highestRoyalRank(side),
      tmp,
    );
    return tmp.isNotEmpty;
  }

  void _generateKingExchangeMoves(int royalSq, int us, List<int> out) {
    final royalOnOwnLastRank = Squares.rank(royalSq) == PieceColor.lastRank(us);

    for (int sq = 0; sq < Squares.mainBoardCount; sq++) {
      if (sq == royalSq) continue;
      final p = board[sq];
      if (p == 0 || Piece.color(p) != us) continue;
      if (Piece.isWaitingPawn(p, sq)) continue;
      // A pawn cannot be placed onto its own last rank via King Exchange.
      if (royalOnOwnLastRank && Piece.isPawn(p)) continue;

      final move = Move.make(royalSq, sq, type: MoveType.kingExchange);
      _tryAddLegal(move, us, out);
    }
  }

  /// Evaluates whether the current position is terminal (ignoring external
  /// repetition history unless provided).
  GameOutcome evaluateOutcome({
    bool modernDrawRules = false,
    Map<String, int>? repetitionCounts,
  }) {
    if (isCitadelDraw) {
      return const GameOutcome(GameStatus.draw, GameEndReason.citadelDraw);
    }

    final moves = generateLegalMoves();
    if (moves.isEmpty) {
      final winner = sideToMove == PieceColor.white
          ? GameStatus.blackWins
          : GameStatus.whiteWins;
      final reason = isInCheck(sideToMove)
          ? GameEndReason.checkmate
          : GameEndReason.stalemate;
      return GameOutcome(winner, reason);
    }

    if (modernDrawRules) {
      if (halfMoveClock >= 100) {
        return const GameOutcome(GameStatus.draw, GameEndReason.fiftyMoveRule);
      }
      if (repetitionCounts != null &&
          (repetitionCounts[zobristHex] ?? 0) >= 3) {
        return const GameOutcome(
          GameStatus.draw,
          GameEndReason.threefoldRepetition,
        );
      }
    }

    return GameOutcome.ongoing;
  }

  /// Parses a canonical coordinate move string (e.g. `f9-f10`, `a8-bc:f5`,
  /// `k10@e5`, `f1<>b4`) against the current position's legal moves.
  int? parseCoordinateMove(String spec) {
    final trimmed = spec.trim();
    for (final m in generateLegalMoves()) {
      if (Move.toCoordinateString(m) == trimmed) {
        return m;
      }
    }
    return null;
  }

  /// Formats a legal [move] from the current position into Turkish UI notation
  /// as specified in Section 4.
  String formatMoveTr(int move) {
    final fromSq = Move.from(move);
    final toSq = Move.to(move);
    final type = Move.type(move);
    final movingPiece = board[fromSq];
    final movingKind = Piece.kind(movingPiece);
    final targetPiece = board[toSq];
    final sym = PieceKind.turkishSymbol(movingKind);
    final fromName = Squares.name(fromSq);
    final toName = Squares.name(toSq);

    String base;
    switch (type) {
      case MoveType.placement:
        base = 'pp@$toName';
        break;
      case MoveType.kingExchange:
        final partnerSym = PieceKind.turkishSymbol(Piece.kind(targetPiece));
        base = '$sym<>$partnerSym';
        break;
      case MoveType.citadelDraw:
        base = '$sym=Hisar';
        break;
      case MoveType.citadelSwap:
        final partnerSym = PieceKind.turkishSymbol(
          Piece.kind(board[Move.aux(move)]),
        );
        base = '$sym=Hisar($partnerSym)';
        break;
      case MoveType.secondArrivalTeleport:
        final sep = targetPiece != 0 ? 'x' : '-';
        base = '$sym$fromName$sep$toName→${Squares.name(Move.aux(move))}';
        break;
      default:
        final sep = targetPiece != 0 ? 'x' : '-';
        final promo = Move.promoKind(move);
        final promoStr = promo != 0 ? '=${PieceKind.turkishSymbol(promo)}' : '';
        base = '$sym$fromName$sep$toName$promoStr';
        break;
    }

    // Append + for check, # for checkmate or stalemate (Section 4).
    makeMove(move);
    String suffix = '';
    if (!isCitadelDraw) {
      final oppInCheck = isInCheck(sideToMove);
      final oppMoves = generateLegalMoves();
      if (oppMoves.isEmpty) {
        suffix = '#';
      } else if (oppInCheck) {
        suffix = '+';
      }
    }
    unmakeMove();

    return '$base$suffix';
  }

  /// Counts legal move sequences of exact length [depth].
  int perft(int depth) {
    if (depth <= 0) return 1;
    final moves = generateLegalMoves();
    if (depth == 1) return moves.length;

    int total = 0;
    for (int i = 0; i < moves.length; i++) {
      makeMove(moves[i]);
      total += perft(depth - 1);
      unmakeMove();
    }
    return total;
  }

  /// Returns per-root-move perft counts at [depth] for debugging.
  Map<String, int> divide(int depth) {
    final result = <String, int>{};
    final moves = generateLegalMoves();
    for (final m in moves) {
      makeMove(m);
      final count = depth <= 1 ? 1 : perft(depth - 1);
      unmakeMove();
      result[Move.toCoordinateString(m)] = count;
    }
    return result;
  }

  /// Serializes this position into canonical TFEN (Section 3.1).
  String toTfen() {
    final sb = StringBuffer();

    // 1. Board ranks 10 down to 1.
    for (int rank = Squares.ranks - 1; rank >= 0; rank--) {
      if (rank < Squares.ranks - 1) sb.write('/');
      int emptyRun = 0;
      for (int file = 0; file < Squares.files; file++) {
        final p = board[Squares.fromFileRank(file, rank)];
        if (p == 0) {
          emptyRun++;
        } else {
          if (emptyRun > 0) {
            sb.write(emptyRun);
            emptyRun = 0;
          }
          sb.write(Piece.toTfen(p));
        }
      }
      if (emptyRun > 0) {
        sb.write(emptyRun);
      }
    }

    // 2. Citadels: wc then bc.
    sb.write(' ');
    final wc = board[Squares.citadelWhite];
    final bc = board[Squares.citadelBlack];
    sb.write(wc == 0 ? '-' : Piece.toTfen(wc));
    sb.write(bc == 0 ? '-' : Piece.toTfen(bc));

    // 3. Side to move.
    sb.write(sideToMove == PieceColor.white ? ' w ' : ' b ');

    // 4. Rights in strict XxCc order.
    if (rights == 0) {
      sb.write('-');
    } else {
      if ((rights & GameRights.whiteKingExchange) != 0) sb.write('X');
      if ((rights & GameRights.blackKingExchange) != 0) sb.write('x');
      if ((rights & GameRights.whiteCitadelSwap) != 0) sb.write('C');
      if ((rights & GameRights.blackCitadelSwap) != 0) sb.write('c');
    }

    // 5. Arrivals.
    sb.write(' $arrivalsWhite$arrivalsBlack');
    return sb.toString();
  }

  /// Rotates a TFEN 180 degrees and swaps colors, turn, rights, arrivals,
  /// and citadels (Section 3.6 symmetry transformation).
  static String flipTfen180(String tfen) {
    final src = Position.fromTfen(tfen);
    final dst = Position.empty(allowKingExchange: src.allowKingExchange);

    for (int sq = 0; sq < Squares.totalSquares; sq++) {
      final p = src.board[sq];
      if (p != 0) {
        dst.board[Squares.rotate180(sq)] = Piece.flipColor(p);
      }
    }

    dst.sideToMove = PieceColor.opponent(src.sideToMove);

    int flippedRights = 0;
    if ((src.rights & GameRights.whiteKingExchange) != 0) {
      flippedRights |= GameRights.blackKingExchange;
    }
    if ((src.rights & GameRights.blackKingExchange) != 0) {
      flippedRights |= GameRights.whiteKingExchange;
    }
    if ((src.rights & GameRights.whiteCitadelSwap) != 0) {
      flippedRights |= GameRights.blackCitadelSwap;
    }
    if ((src.rights & GameRights.blackCitadelSwap) != 0) {
      flippedRights |= GameRights.whiteCitadelSwap;
    }
    dst.rights = flippedRights;

    dst.arrivalsWhite = src.arrivalsBlack;
    dst.arrivalsBlack = src.arrivalsWhite;
    dst.rebuildDerivedState();
    return dst.toTfen();
  }
}
