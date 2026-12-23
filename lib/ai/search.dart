import 'dart:math';
import 'dart:typed_data';

import '../engine/engine.dart';
import 'eval.dart';

/// Result returned by [SearchEngine.search].
final class SearchResult {
  const SearchResult({
    required this.bestMove,
    required this.score,
    required this.depth,
    required this.nodes,
    required this.elapsedMs,
  });

  final int bestMove;
  final int score;
  final int depth;
  final int nodes;
  final int elapsedMs;
}

/// Optional search constraints and context.
final class SearchOptions {
  const SearchOptions({
    required this.difficulty,
    this.timeLimitMs,
    this.maxDepth,
    this.modernDrawRules = false,
    this.historyKeys = const <String>{},
    this.seed,
  });

  final AiDifficulty difficulty;
  final int? timeLimitMs;
  final int? maxDepth;
  final bool modernDrawRules;
  final Set<String> historyKeys;
  final int? seed;
}

/// Fixed-size flat typed-array Zobrist transposition table.
final class _TranspositionTable {
  _TranspositionTable({int powerOfTwo = 16})
    : _size = 1 << powerOfTwo,
      _mask = (1 << powerOfTwo) - 1,
      _keyLo = Uint32List(1 << powerOfTwo),
      _keyHi = Uint32List(1 << powerOfTwo),
      _bestMove = Int32List(1 << powerOfTwo),
      _score = Int32List(1 << powerOfTwo),
      _depth = Int8List(1 << powerOfTwo),
      _flag = Uint8List(1 << powerOfTwo);

  static const int flagEmpty = 0;
  static const int flagExact = 1;
  static const int flagLower = 2;
  static const int flagUpper = 3;

  final int _size;
  final int _mask;
  final Uint32List _keyLo;
  final Uint32List _keyHi;
  final Int32List _bestMove;
  final Int32List _score;
  final Int8List _depth;
  final Uint8List _flag;

  void clear() {
    _flag.fillRange(0, _size, 0);
  }

  int probeIndex(int lo, int hi) {
    final idx = lo & _mask;
    if (_flag[idx] != flagEmpty && _keyLo[idx] == lo && _keyHi[idx] == hi) {
      return idx;
    }
    return -1;
  }

  int bestMoveAt(int idx) => _bestMove[idx];
  int scoreAt(int idx) => _score[idx];
  int depthAt(int idx) => _depth[idx];
  int flagAt(int idx) => _flag[idx];

  void store(int lo, int hi, int depth, int flag, int score, int bestMove) {
    final idx = lo & _mask;
    if (_flag[idx] == flagEmpty ||
        _depth[idx] <= depth ||
        _keyLo[idx] != lo ||
        _keyHi[idx] != hi) {
      _keyLo[idx] = lo;
      _keyHi[idx] = hi;
      _depth[idx] = depth;
      _flag[idx] = flag;
      _score[idx] = score;
      _bestMove[idx] = bestMove;
    }
  }
}

/// Negamax + alpha-beta + iterative deepening + quiescence + Zobrist TT engine.
final class SearchEngine {
  SearchEngine({int ttPowerOfTwo = 16})
    : _tt = _TranspositionTable(powerOfTwo: ttPowerOfTwo),
      _killers = List<Int32List>.generate(_maxPly, (_) => Int32List(2)),
      _history = Int32List(2 * Squares.totalSquares * Squares.totalSquares);

  static const int _infinity = 100000;
  static const int _mateScore = 30000;
  static const int _mateThreshold = 28000;
  static const int _maxPly = 64;
  static const int _maxQDepth = 6;
  static const int _repetitionPenalty = 35;

  final _TranspositionTable _tt;
  final List<Int32List> _killers;
  final Int32List _history;

  final Stopwatch _stopwatch = Stopwatch();
  int _hardDeadlineMs = 0;
  bool _aborted = false;
  int _nodes = 0;
  bool _useQuiescence = true;
  bool _modernDrawRules = false;
  Set<String> _historyKeys = const <String>{};

  void clearTables() {
    _tt.clear();
    _history.fillRange(0, _history.length, 0);
    for (final k in _killers) {
      k[0] = Move.none;
      k[1] = Move.none;
    }
  }

  /// Evaluates whether the side to move should accept a draw offer (score <= 0).
  bool shouldAcceptDrawOffer(
    Position pos, {
    Set<String> historyKeys = const <String>{},
  }) {
    final res = search(
      pos,
      SearchOptions(
        difficulty: AiDifficulty.medium,
        maxDepth: 2,
        timeLimitMs: 250,
        historyKeys: historyKeys,
      ),
    );
    return res.score <= 0;
  }

  /// Finds the best legal move for `pos.sideToMove` synchronously.
  SearchResult search(Position rootPos, SearchOptions options) {
    final pos = rootPos.clone();
    final legalMoves = pos.generateLegalMoves();
    if (legalMoves.isEmpty) {
      return const SearchResult(
        bestMove: Move.none,
        score: -_mateScore,
        depth: 0,
        nodes: 0,
        elapsedMs: 0,
      );
    }

    if (legalMoves.length == 1) {
      return SearchResult(
        bestMove: legalMoves[0],
        score: Evaluator.evaluate(pos),
        depth: 1,
        nodes: 1,
        elapsedMs: 0,
      );
    }

    final totalBudgetMs =
        options.timeLimitMs ?? options.difficulty.defaultTimeLimitMs;
    final maxDepth = options.maxDepth ?? options.difficulty.defaultMaxDepth;
    _useQuiescence = options.difficulty.useQuiescence;
    _modernDrawRules = options.modernDrawRules;
    _historyKeys = options.historyKeys;

    // Reserve a small safety margin so we never overshoot the wall-clock ceiling.
    final margin = totalBudgetMs >= 300
        ? 45
        : (totalBudgetMs ~/ 8).clamp(5, 30);
    _hardDeadlineMs = (totalBudgetMs - margin).clamp(10, totalBudgetMs);

    _nodes = 0;
    _aborted = false;
    _decayHeuristics();
    _stopwatch
      ..reset()
      ..start();

    int bestMove = legalMoves[0];
    int bestScore = -_infinity;
    int completedDepth = 0;

    final noise = options.difficulty.noiseAmplitude;
    final rng = noise > 0 ? Random(options.seed) : null;
    final rootScores = <int, int>{};

    final rootEval = Evaluator.evaluate(pos);
    final rootLosing = rootEval < -100;

    for (int depth = 1; depth <= maxDepth; depth++) {
      final iterScores = <int, int>{};
      int alpha = -_infinity;
      const beta = _infinity;

      final ordered = _orderMoves(pos, legalMoves, bestMove, 0);
      int iterBestMove = ordered[0];
      int iterBestScore = -_infinity;

      for (int i = 0; i < ordered.length; i++) {
        final move = ordered[i];
        pos.makeMove(move);
        int score;
        if (pos.isCitadelDraw) {
          score = 0;
        } else {
          score = -_negamax(pos, depth - 1, -beta, -alpha, 1);
          if (!_aborted) {
            // Slight penalty when returning to an already-seen position while ahead.
            if (score > 25 &&
                score < _mateThreshold &&
                _historyKeys.contains(pos.zobristHex)) {
              score -= _repetitionPenalty;
            }
            // Prefer immediate citadel draw (0) over delayed draw when losing.
            if (rootLosing && score == 0) {
              score = -2;
            }
          }
        }
        pos.unmakeMove();

        if (_aborted) break;

        iterScores[move] = score;
        if (score > iterBestScore) {
          iterBestScore = score;
          iterBestMove = move;
        }
        if (score > alpha) {
          alpha = score;
        }
      }

      if (_aborted) {
        // Keep the best result from the previous completed iteration, or if
        // even depth 1 aborted early, use whatever we already scored.
        if (completedDepth == 0 && iterScores.isNotEmpty) {
          bestMove = iterBestMove;
          bestScore = iterBestScore;
          completedDepth = 1;
          rootScores
            ..clear()
            ..addAll(iterScores);
        }
        break;
      }

      bestMove = iterBestMove;
      bestScore = iterBestScore;
      completedDepth = depth;
      rootScores
        ..clear()
        ..addAll(iterScores);

      // Stop early if we found a forced win (mate/stalemate).
      if (bestScore >= _mateThreshold) break;

      // Soft time check before launching a deeper iteration.
      if (_stopwatch.elapsedMilliseconds * 2 >= _hardDeadlineMs && depth >= 2) {
        break;
      }
    }

    // Apply controlled evaluation noise on Easy / Medium without blundering
    // forced wins (mate/stalemate), immediate saving citadel draws, or walking
    // into immediate forced losses.
    if (noise > 0 && rng != null && rootScores.length > 1) {
      final isSavingCitadelDraw =
          rootLosing && Move.type(bestMove) == MoveType.citadelDraw;
      if (bestScore < _mateThreshold && !isSavingCitadelDraw) {
        int noisyBestMove = bestMove;
        int noisyBestScore = -_infinity;
        for (final entry in rootScores.entries) {
          final raw = entry.value;
          if (raw <= -_mateThreshold) {
            continue; // Don't let noise pick a forced loss over non-losing moves.
          }
          final jitter = rng.nextInt(noise * 2 + 1) - noise;
          final adjusted = raw + jitter;
          if (adjusted > noisyBestScore) {
            noisyBestScore = adjusted;
            noisyBestMove = entry.key;
          }
        }
        if (noisyBestScore > -_infinity) {
          bestMove = noisyBestMove;
        }
      }
    }

    _stopwatch.stop();
    return SearchResult(
      bestMove: bestMove,
      score: bestScore,
      depth: completedDepth,
      nodes: _nodes,
      elapsedMs: _stopwatch.elapsedMilliseconds,
    );
  }

  /// Asynchronous step-wise search for Dart Web (`runner_web.dart`) that yields
  /// between root moves and caps depth at 2 so the UI stays responsive.
  Future<SearchResult> searchYielding(
    Position rootPos,
    SearchOptions options, {
    bool Function()? isCancelled,
  }) async {
    final pos = rootPos.clone();
    final legalMoves = pos.generateLegalMoves();
    if (legalMoves.isEmpty) {
      return const SearchResult(
        bestMove: Move.none,
        score: -_mateScore,
        depth: 0,
        nodes: 0,
        elapsedMs: 0,
      );
    }

    if (legalMoves.length == 1) {
      return SearchResult(
        bestMove: legalMoves[0],
        score: Evaluator.evaluate(pos),
        depth: 1,
        nodes: 1,
        elapsedMs: 0,
      );
    }

    final totalBudgetMs =
        options.timeLimitMs ?? options.difficulty.defaultTimeLimitMs;
    final requestedMax = options.maxDepth ?? options.difficulty.defaultMaxDepth;
    final maxDepth = requestedMax.clamp(1, 2);
    _useQuiescence = options.difficulty.useQuiescence;
    _modernDrawRules = options.modernDrawRules;
    _historyKeys = options.historyKeys;
    _hardDeadlineMs = (totalBudgetMs - 40).clamp(20, totalBudgetMs);

    _nodes = 0;
    _aborted = false;
    _decayHeuristics();
    _stopwatch
      ..reset()
      ..start();

    int bestMove = legalMoves[0];
    int bestScore = -_infinity;
    int completedDepth = 0;

    final noise = options.difficulty.noiseAmplitude;
    final rng = noise > 0 ? Random(options.seed) : null;
    final rootScores = <int, int>{};

    final rootEval = Evaluator.evaluate(pos);
    final rootLosing = rootEval < -100;

    for (int depth = 1; depth <= maxDepth; depth++) {
      final iterScores = <int, int>{};
      int alpha = -_infinity;
      const beta = _infinity;
      final ordered = _orderMoves(pos, legalMoves, bestMove, 0);
      int iterBestMove = ordered[0];
      int iterBestScore = -_infinity;

      for (int i = 0; i < ordered.length; i++) {
        if (isCancelled != null && isCancelled()) {
          _aborted = true;
          break;
        }
        final move = ordered[i];
        pos.makeMove(move);
        int score;
        if (pos.isCitadelDraw) {
          score = 0;
        } else {
          score = -_negamax(pos, depth - 1, -beta, -alpha, 1);
          if (!_aborted) {
            if (score > 25 &&
                score < _mateThreshold &&
                _historyKeys.contains(pos.zobristHex)) {
              score -= _repetitionPenalty;
            }
            if (rootLosing && score == 0) {
              score = -2;
            }
          }
        }
        pos.unmakeMove();

        if (_aborted) break;

        iterScores[move] = score;
        if (score > iterBestScore) {
          iterBestScore = score;
          iterBestMove = move;
        }
        if (score > alpha) {
          alpha = score;
        }

        // Yield to the browser event loop between root moves.
        await Future<void>.delayed(Duration.zero);
      }

      if (_aborted) {
        if (completedDepth == 0 && iterScores.isNotEmpty) {
          bestMove = iterBestMove;
          bestScore = iterBestScore;
          completedDepth = 1;
          rootScores
            ..clear()
            ..addAll(iterScores);
        }
        break;
      }

      bestMove = iterBestMove;
      bestScore = iterBestScore;
      completedDepth = depth;
      rootScores
        ..clear()
        ..addAll(iterScores);

      if (bestScore >= _mateThreshold) break;
    }

    final isSavingCitadelDraw =
        rootLosing && Move.type(bestMove) == MoveType.citadelDraw;
    if (noise > 0 &&
        rng != null &&
        rootScores.length > 1 &&
        bestScore < _mateThreshold &&
        !isSavingCitadelDraw) {
      int noisyBestMove = bestMove;
      int noisyBestScore = -_infinity;
      for (final entry in rootScores.entries) {
        final raw = entry.value;
        if (raw <= -_mateThreshold) continue;
        final adjusted = raw + rng.nextInt(noise * 2 + 1) - noise;
        if (adjusted > noisyBestScore) {
          noisyBestScore = adjusted;
          noisyBestMove = entry.key;
        }
      }
      if (noisyBestScore > -_infinity) {
        bestMove = noisyBestMove;
      }
    }

    _stopwatch.stop();
    return SearchResult(
      bestMove: bestMove,
      score: bestScore,
      depth: completedDepth,
      nodes: _nodes,
      elapsedMs: _stopwatch.elapsedMilliseconds,
    );
  }

  void _checkTime() {
    if ((_nodes & 255) == 0 &&
        _stopwatch.elapsedMilliseconds >= _hardDeadlineMs) {
      _aborted = true;
    }
  }

  int _negamax(Position pos, int depth, int alpha, int beta, int ply) {
    _nodes++;
    _checkTime();
    if (_aborted) return 0;

    if (pos.isCitadelDraw) return 0;
    if (_modernDrawRules && pos.halfMoveClock >= 100) return 0;

    final origAlpha = alpha;
    final ttIdx = _tt.probeIndex(pos.zobristLo, pos.zobristHi);
    int ttMove = Move.none;
    if (ttIdx >= 0) {
      ttMove = _tt.bestMoveAt(ttIdx);
      if (_tt.depthAt(ttIdx) >= depth) {
        final ttScore = _fromTtScore(_tt.scoreAt(ttIdx), ply);
        final flag = _tt.flagAt(ttIdx);
        if (flag == _TranspositionTable.flagExact) {
          return ttScore;
        } else if (flag == _TranspositionTable.flagLower && ttScore > alpha) {
          alpha = ttScore;
        } else if (flag == _TranspositionTable.flagUpper && ttScore < beta) {
          beta = ttScore;
        }
        if (alpha >= beta) {
          return ttScore;
        }
      }
    }

    if (depth <= 0 || ply >= _maxPly - 1) {
      if (_useQuiescence && ply < _maxPly - 1) {
        return _quiescence(pos, alpha, beta, ply, _maxQDepth);
      }
      return Evaluator.evaluate(pos);
    }

    final moves = pos.generateLegalMoves();
    if (moves.isEmpty) {
      // Both checkmate and stalemate are losses in Tamerlane Chess!
      return -_mateScore + ply;
    }

    final ordered = _orderMoves(pos, moves, ttMove, ply);
    int bestMove = ordered[0];
    int bestScore = -_infinity;

    for (int i = 0; i < ordered.length; i++) {
      final move = ordered[i];
      final isCapture =
          Move.type(move) == MoveType.normal && pos.board[Move.to(move)] != 0;

      pos.makeMove(move);
      final score = -_negamax(pos, depth - 1, -beta, -alpha, ply + 1);
      pos.unmakeMove();

      if (_aborted) return 0;

      if (score > bestScore) {
        bestScore = score;
        bestMove = move;
      }
      if (score > alpha) {
        alpha = score;
      }
      if (alpha >= beta) {
        if (!isCapture && Move.promoKind(move) == 0 && ply < _maxPly) {
          if (_killers[ply][0] != move) {
            _killers[ply][1] = _killers[ply][0];
            _killers[ply][0] = move;
          }
          final hIdx = _historyIndex(pos.sideToMove, move);
          _history[hIdx] = (_history[hIdx] + depth * depth).clamp(0, 100000);
        }
        break;
      }
    }

    if (!_aborted) {
      int flag;
      if (bestScore <= origAlpha) {
        flag = _TranspositionTable.flagUpper;
      } else if (bestScore >= beta) {
        flag = _TranspositionTable.flagLower;
      } else {
        flag = _TranspositionTable.flagExact;
      }
      _tt.store(
        pos.zobristLo,
        pos.zobristHi,
        depth,
        flag,
        _toTtScore(bestScore, ply),
        bestMove,
      );
    }

    return bestScore;
  }

  int _quiescence(Position pos, int alpha, int beta, int ply, int qDepth) {
    _nodes++;
    _checkTime();
    if (_aborted) return 0;

    if (pos.isCitadelDraw) return 0;

    final standPat = Evaluator.evaluate(pos);
    if (standPat >= beta) return beta;
    if (standPat > alpha) alpha = standPat;
    if (qDepth <= 0 || ply >= _maxPly - 1) return standPat;

    final tactical = pos.generateTacticalMoves();
    if (tactical.isEmpty) return standPat;

    final ordered = _orderMoves(pos, tactical, Move.none, ply);
    for (int i = 0; i < ordered.length; i++) {
      final move = ordered[i];
      pos.makeMove(move);
      final score = -_quiescence(pos, -beta, -alpha, ply + 1, qDepth - 1);
      pos.unmakeMove();

      if (_aborted) return 0;

      if (score >= beta) return beta;
      if (score > alpha) alpha = score;
    }

    return alpha;
  }

  List<int> _orderMoves(Position pos, List<int> moves, int ttMove, int ply) {
    final n = moves.length;
    if (n <= 1) return moves;

    final scores = Int32List(n);
    final board = pos.board;
    final k0 = ply < _maxPly ? _killers[ply][0] : Move.none;
    final k1 = ply < _maxPly ? _killers[ply][1] : Move.none;

    for (int i = 0; i < n; i++) {
      final m = moves[i];
      if (m == ttMove) {
        scores[i] = 10000000;
        continue;
      }
      final t = Move.type(m);
      final promo = Move.promoKind(m);
      final toSq = Move.to(m);
      final fromSq = Move.from(m);
      final victim = board[toSq];
      final attacker = board[fromSq];

      int s = 0;
      if (t == MoveType.normal && victim != 0) {
        final vVal = Evaluator.pieceValues[Piece.kind(victim)];
        final aVal = Evaluator.pieceValues[Piece.kind(attacker)];
        s = 1000000 + vVal * 10 - aVal;
      } else if (promo != 0) {
        s = 900000 + Evaluator.pieceValues[promo] * 10;
      } else if (t == MoveType.placement) {
        s = 850000;
      } else if (t == MoveType.secondArrivalTeleport) {
        s = 820000;
      } else if (t == MoveType.citadelSwap) {
        s = 700000;
      } else if (t == MoveType.citadelDraw) {
        s = 600000;
      } else if (m == k0) {
        s = 500000;
      } else if (m == k1) {
        s = 450000;
      } else {
        s = _history[_historyIndex(pos.sideToMove, m)];
      }
      scores[i] = s;
    }

    // Insertion sort (very fast for typical branching factor ~30).
    final ordered = List<int>.of(moves);
    for (int i = 1; i < n; i++) {
      final keyMove = ordered[i];
      final keyScore = scores[i];
      int j = i - 1;
      while (j >= 0 && scores[j] < keyScore) {
        ordered[j + 1] = ordered[j];
        scores[j + 1] = scores[j];
        j--;
      }
      ordered[j + 1] = keyMove;
      scores[j + 1] = keyScore;
    }
    return ordered;
  }

  int _historyIndex(int color, int move) =>
      (color * Squares.totalSquares + Move.from(move)) * Squares.totalSquares +
      Move.to(move);

  void _decayHeuristics() {
    for (int i = 0; i < _history.length; i++) {
      _history[i] >>= 1;
    }
    for (final k in _killers) {
      k[0] = Move.none;
      k[1] = Move.none;
    }
  }

  int _toTtScore(int score, int ply) {
    if (score >= _mateThreshold) return score + ply;
    if (score <= -_mateThreshold) return score - ply;
    return score;
  }

  int _fromTtScore(int score, int ply) {
    if (score >= _mateThreshold) return score - ply;
    if (score <= -_mateThreshold) return score + ply;
    return score;
  }
}
