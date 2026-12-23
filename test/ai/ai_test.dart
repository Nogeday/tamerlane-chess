import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tamerlane_chess/ai/ai.dart';
import 'package:tamerlane_chess/engine/engine.dart';

void main() {
  group('Phase 3 AI Acceptance Tests', () {
    test('Win in 1: all three difficulty levels play the winning move', () {
      const tfen = '10k/11/11/11/11/11/11/11/8R2/K8R1 -- w - 00';
      final engine = SearchEngine(ttPowerOfTwo: 14);

      for (final difficulty in AiDifficulty.values) {
        final pos = Position.fromTfen(tfen);
        final res = engine.search(
          pos,
          SearchOptions(difficulty: difficulty, seed: 42),
        );
        expect(res.bestMove, isNot(Move.none));

        pos.makeMove(res.bestMove);
        final outcome = pos.evaluateOutcome();
        expect(
          outcome.isGameOver,
          isTrue,
          reason: '$difficulty should finish the game immediately',
        );
        expect(
          outcome.status,
          GameStatus.whiteWins,
          reason: '$difficulty must win (checkmate or stalemate)',
        );
      }
    });

    test('Citadel escape: Medium and Hard enter citadel when losing', () {
      const losingTfen = '11/K10/5r5/11/11/5k5/11/11/11/11 -- w - 00';
      final engine = SearchEngine(ttPowerOfTwo: 14);

      for (final difficulty in const <AiDifficulty>[
        AiDifficulty.medium,
        AiDifficulty.hard,
      ]) {
        final pos = Position.fromTfen(losingTfen);
        final res = engine.search(
          pos,
          SearchOptions(difficulty: difficulty, timeLimitMs: 1000, seed: 7),
        );
        expect(
          Move.type(res.bestMove),
          MoveType.citadelDraw,
          reason: '$difficulty must enter opponent citadel to draw when losing',
        );
      }
    });

    test('Citadel restraint: Medium and Hard do NOT draw via citadel when winning', () {
      const winningTfen = '11/K10/6R4/11/11/5k5/11/11/11/11 -- w - 00';
      final engine = SearchEngine(ttPowerOfTwo: 14);

      for (final difficulty in const <AiDifficulty>[
        AiDifficulty.medium,
        AiDifficulty.hard,
      ]) {
        final pos = Position.fromTfen(winningTfen);
        final res = engine.search(
          pos,
          SearchOptions(difficulty: difficulty, timeLimitMs: 1000, seed: 7),
        );
        expect(
          Move.type(res.bestMove),
          isNot(MoveType.citadelDraw),
          reason:
              '$difficulty must not throw away a winning position via citadel draw',
        );
      }
    });

    test(
      '50 random positions: every returned move is legal and respects time cap',
      () {
        final rng = Random(999);
        final engine = SearchEngine(ttPowerOfTwo: 14);

        for (int i = 0; i < 50; i++) {
          final pos = Position.initial();
          final randomPlies = 2 + rng.nextInt(40);
          for (int p = 0; p < randomPlies; p++) {
            final legal = pos.generateLegalMoves();
            if (legal.isEmpty) break;
            pos.makeMove(legal[rng.nextInt(legal.length)]);
          }

          final legal = pos.generateLegalMoves();
          if (legal.isEmpty) continue;

          final difficulty =
              AiDifficulty.values[i % AiDifficulty.values.length];
          const capMs = 200;
          final sw = Stopwatch()..start();
          final res = engine.search(
            pos,
            SearchOptions(difficulty: difficulty, timeLimitMs: capMs, seed: i),
          );
          sw.stop();

          expect(
            legal.contains(res.bestMove),
            isTrue,
            reason: 'Position $i ($difficulty) returned illegal move',
          );
          // Allow tiny OS scheduling slack over the requested time budget.
          expect(
            sw.elapsedMilliseconds,
            lessThanOrEqualTo(capMs + 50),
            reason: 'Position $i ($difficulty) exceeded time cap',
          );
        }
      },
    );

    test(
      'IsolateAiRunner computes legal moves and supports cancelAndReset',
      () async {
        final runner = createAiRunner();
        try {
          final resp = await runner.computeMove(
            const AiRequest(
              requestId: 1,
              tfen: Position.initialTfen,
              difficulty: AiDifficulty.easy,
              timeLimitMs: 400,
            ),
          );
          expect(resp, isNotNull);
          final pos = Position.initial();
          expect(pos.generateLegalMoves().contains(resp!.bestMove), isTrue);

          // Start a hard search and immediately cancel & reset.
          final pending = runner.computeMove(
            const AiRequest(
              requestId: 2,
              tfen: Position.initialTfen,
              difficulty: AiDifficulty.hard,
              timeLimitMs: 3000,
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 30));
          await runner.cancelAndReset();
          final cancelled = await pending;
          expect(cancelled, isNull);

          // Worker remains usable after reset.
          final resp2 = await runner.computeMove(
            const AiRequest(
              requestId: 3,
              tfen: '10k/11/11/11/11/11/11/11/8R2/K8R1 -- w - 00',
              difficulty: AiDifficulty.medium,
              timeLimitMs: 400,
            ),
          );
          expect(resp2, isNotNull);
          expect(resp2!.requestId, 3);
        } finally {
          await runner.dispose();
        }
      },
    );

    test('Draw offer acceptance follows evaluation <= 0 rule', () async {
      final runner = createAiRunner();
      try {
        // White losing a rook -> should accept draw.
        final acceptWhenLosing = await runner.evaluateDrawOffer(
          tfen: '11/K10/5r5/11/11/5k5/11/11/11/11 -- w - 00',
          allowKingExchange: true,
          historyKeys: const <String>[],
        );
        expect(acceptWhenLosing, isTrue);

        // White up a rook -> should decline draw.
        final declineWhenWinning = await runner.evaluateDrawOffer(
          tfen: '11/K10/6R4/11/11/5k5/11/11/11/11 -- w - 00',
          allowKingExchange: true,
          historyKeys: const <String>[],
        );
        expect(declineWhenWinning, isFalse);
      } finally {
        await runner.dispose();
      }
    });
  });
}
