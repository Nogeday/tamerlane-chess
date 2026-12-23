import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tamerlane_chess/engine/engine.dart';

void main() {
  test('200 fixed-seed random games (max 300 plies) verify make/unmake, Zobrist, TFEN, and royal invariants', () {
    final rng = Random(20261223);
    int totalPlies = 0;

    for (int game = 0; game < 200; game++) {
      final pos = Position.initial();

      for (int ply = 0; ply < 300; ply++) {
        final beforeTfen = pos.toTfen();
        final beforeLo = pos.zobristLo;
        final beforeHi = pos.zobristHi;
        final (freshLo, freshHi) = pos.computeZobristFromScratch();
        expect(beforeLo, freshLo, reason: 'game $game ply $ply zobristLo');
        expect(beforeHi, freshHi, reason: 'game $game ply $ply zobristHi');

        // Lossless TFEN roundtrip.
        final reloaded = Position.fromTfen(beforeTfen);
        expect(reloaded.toTfen(), beforeTfen);
        expect(reloaded.zobristLo, beforeLo);
        expect(reloaded.zobristHi, beforeHi);

        // Each side must always retain at least one royal piece.
        expect(pos.royalCount(PieceColor.white), greaterThanOrEqualTo(1));
        expect(pos.royalCount(PieceColor.black), greaterThanOrEqualTo(1));

        final moves = pos.generateLegalMoves();
        if (moves.isEmpty) {
          break;
        }

        final chosen = moves[rng.nextInt(moves.length)];

        // Verify make + unmake restores exact state.
        pos.makeMove(chosen);
        final (afterFreshLo, afterFreshHi) = pos.computeZobristFromScratch();
        expect(pos.zobristLo, afterFreshLo);
        expect(pos.zobristHi, afterFreshHi);
        expect(pos.royalCount(PieceColor.white), greaterThanOrEqualTo(1));
        expect(pos.royalCount(PieceColor.black), greaterThanOrEqualTo(1));

        pos.unmakeMove();
        expect(pos.toTfen(), beforeTfen);
        expect(pos.zobristLo, beforeLo);
        expect(pos.zobristHi, beforeHi);

        // Play move for real to advance the random game.
        pos.makeMove(chosen);
        totalPlies++;
      }
    }

    expect(totalPlies, greaterThan(10000));
  });

  test('Turkish move notation formats standard and special moves', () {
    final pos = Position.fromTfen(
      '11/11/K10/11/11/5P4k/11/11/11/3r7 -- w C 00',
    );
    final drawMove = pos.parseCoordinateMove('a8-bc')!;
    final swapMove = pos.parseCoordinateMove('a8-bc:f5')!;
    expect(pos.formatMoveTr(drawMove), 'Ş=Hisar');
    expect(pos.formatMoveTr(swapMove), 'Ş=Hisar(Şz)');

    final pos2 = Position.fromTfen(
      "e4k4'X/11/2'r8/11/3r1n5/4V6/11/11/11/K10 -- w - 10",
    );
    expect(pos2.formatMoveTr(pos2.parseCoordinateMove('k10@e5')!), 'pp@e5');

    final pos3 = Position.fromTfen(
      "11/10k/5r5/11/11/11/1'G9/R6E3/11/5K5 -- w X 00",
    );
    expect(pos3.formatMoveTr(pos3.parseCoordinateMove('f1<>a3')!), 'Ş<>K');

    final pos4 = Position.fromTfen(
      '10k/11/11/11/11/11/11/11/8R2/K8R1 -- w - 00',
    );
    final mate = pos4.parseCoordinateMove('i2-k2')!;
    expect(pos4.formatMoveTr(mate), 'Ki2-k2#');
  });

  test('King Exchange can be disabled via allowKingExchange: false', () {
    final withEx = Position.fromTfen(
      "11/10k/5r5/11/11/11/1'G9/R6E3/11/5K5 -- w X 00",
      allowKingExchange: true,
    );
    final withoutEx = Position.fromTfen(
      "11/10k/5r5/11/11/11/1'G9/R6E3/11/5K5 -- w X 00",
      allowKingExchange: false,
    );
    expect(withEx.generateLegalMoves().length, 9);
    expect(withoutEx.generateLegalMoves().length, 6);
  });
}
