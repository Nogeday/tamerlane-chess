import 'dart:io';
import 'dart:math';

import 'package:tamerlane_chess/ai/ai.dart';
import 'package:tamerlane_chess/engine/engine.dart';

/// Arena CLI benchmarking Hard AI vs Easy AI over 20 games (alternating colors,
/// 4 random opening plies, 400-ply adjudication threshold = 300 material diff).
///
/// Compile & run:
///   dart compile exe tool/arena.dart -o build/arena && ./build/arena
void main(List<String> args) {
  final games = args.isNotEmpty ? (int.tryParse(args[0]) ?? 20) : 20;
  final hardTimeMs = args.length >= 2 ? (int.tryParse(args[1]) ?? 350) : 350;
  final easyTimeMs = args.length >= 3 ? (int.tryParse(args[2]) ?? 150) : 150;

  final rng = Random(20261223);
  final hardEngine = SearchEngine(ttPowerOfTwo: 16);
  final easyEngine = SearchEngine(ttPowerOfTwo: 14);

  double hardPoints = 0.0;
  int hardWins = 0;
  int draws = 0;
  int easyWins = 0;

  final totalSw = Stopwatch()..start();

  for (int g = 0; g < games; g++) {
    final hardIsWhite = g.isEven;
    final pos = Position.initial();
    final history = <String>{pos.zobristHex};
    final repCounts = <String, int>{pos.zobristHex: 1};

    // 4 random opening plies to vary games.
    for (int p = 0; p < 4; p++) {
      final legal = pos.generateLegalMoves();
      if (legal.isEmpty) break;
      final m = legal[rng.nextInt(legal.length)];
      pos.makeMove(m);
      history.add(pos.zobristHex);
      repCounts[pos.zobristHex] = (repCounts[pos.zobristHex] ?? 0) + 1;
    }

    hardEngine.clearTables();
    easyEngine.clearTables();

    String reason = 'adjudication';
    int pliesPlayed = 4;
    GameStatus? result;

    while (pliesPlayed < 400) {
      final outcome = pos.evaluateOutcome();
      if (outcome.isGameOver) {
        result = outcome.status;
        reason = outcome.reason.name;
        break;
      }

      final isHardTurn = (pos.sideToMove == PieceColor.white) == hardIsWhite;
      final engine = isHardTurn ? hardEngine : easyEngine;
      final res = engine.search(
        pos,
        SearchOptions(
          difficulty: isHardTurn ? AiDifficulty.hard : AiDifficulty.easy,
          timeLimitMs: isHardTurn ? hardTimeMs : easyTimeMs,
          historyKeys: history,
          seed: rng.nextInt(1 << 30),
        ),
      );

      if (res.bestMove == Move.none) {
        result = pos.sideToMove == PieceColor.white
            ? GameStatus.blackWins
            : GameStatus.whiteWins;
        reason = 'no_moves';
        break;
      }

      pos.makeMove(res.bestMove);
      pliesPlayed++;
      history.add(pos.zobristHex);
      repCounts[pos.zobristHex] = (repCounts[pos.zobristHex] ?? 0) + 1;
    }

    if (result == null) {
      // Adjudicate after 400 plies: material diff > 300 wins, else draw.
      final matWhite = Evaluator.materialBalanceWhite(pos);
      if (matWhite > 300) {
        result = GameStatus.whiteWins;
        reason = 'material(+$matWhite)';
      } else if (matWhite < -300) {
        result = GameStatus.blackWins;
        reason = 'material($matWhite)';
      } else {
        result = GameStatus.draw;
        reason = 'material_draw($matWhite)';
      }
    }

    String winnerLabel;
    if (result == GameStatus.draw) {
      hardPoints += 0.5;
      draws++;
      winnerLabel = 'Draw';
    } else {
      final whiteWon = result == GameStatus.whiteWins;
      if (whiteWon == hardIsWhite) {
        hardPoints += 1.0;
        hardWins++;
        winnerLabel = 'Hard';
      } else {
        easyWins++;
        winnerLabel = 'Easy';
      }
    }

    stdout.writeln(
      'Game ${(g + 1).toString().padLeft(2)}/$games '
      '(Hard=${hardIsWhite ? 'W' : 'B'}): $winnerLabel '
      'in $pliesPlayed plies [$reason] | '
      'Score: $hardPoints/${g + 1}',
    );
  }

  totalSw.stop();
  stdout.writeln('');
  stdout.writeln(
    'FINAL: Hard $hardPoints / $games '
    '(W:$hardWins D:$draws L:$easyWins) in ${totalSw.elapsed.inSeconds}s',
  );
  if (games == 20 && hardPoints < 16.0) {
    stderr.writeln('FAIL: Hard scored $hardPoints < 16.0 against Easy.');
    exitCode = 1;
  }
}
