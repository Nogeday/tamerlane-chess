import 'package:flutter_test/flutter_test.dart';
import 'package:tamerlane_chess/engine/engine.dart';

class _PerftCase {
  const _PerftCase(this.id, this.tfen, this.expected, this.note);

  final String id;
  final String tfen;
  final List<int> expected;
  final String note;
}

class _TransitionCase {
  const _TransitionCase(
    this.id,
    this.beforeTfen,
    this.moveSpec,
    this.afterTfen,
    this.note,
  );

  final String id;
  final String beforeTfen;
  final String moveSpec;
  final String afterTfen;
  final String note;
}

const List<_PerftCase> _referenceCases = <_PerftCase>[
  _PerftCase(
    'R01',
    "e1c1w1w1c1e/rntzvkgztnr/'r'n't'z'v'k'g'e'c'w'x/11/11/11/11/'X'W'C'E'G'K'V'Z'T'N'R/RNTZGKVZTNR/E1C1W1W1C1E -- w XxCc 00",
    <int>[24, 576, 14518, 365893],
    'starting position',
  ),
  _PerftCase('R02', '11/11/K4r5/11/11/5k5/11/11/11/11 -- w - 00', <int>[
    5,
    88,
  ], 'in check a8->bc draw is legal'),
  _PerftCase('R03', 'K10/11/5r5/11/11/5k5/11/11/11/11 -- w - 00', <int>[
    4,
    66,
  ], 'a10->bc citadel entry'),
  _PerftCase('R04', '11/kr9/11/11/11/11/11/10G/3R6K/10V -- w - 00', <int>[
    24,
    486,
  ], 'K, G, V cannot enter wc; black k cannot enter bc'),
  _PerftCase('R05', '11/11/K10/11/11/5P4k/11/11/11/3r7 -- w C 00', <int>[
    15,
    336,
    4968,
  ], 'a8->bc has draw and swap with f5'),
  _PerftCase('R06', '11/11/K10/11/11/5P4k/11/11/11/3r7 -- w - 00', <int>[
    14,
    312,
    4488,
  ], 'citadel swap right exhausted'),
  _PerftCase('R07', '11/P10/11/11/11/5K4k/11/11/11/11 -- w C 00', <int>[
    13,
    65,
  ], 'Prince cannot enter bc while King is on board'),
  _PerftCase('R08', '11/11/K10/11/11/10k/11/11/11/3r7 -P w - 00', <int>[
    7,
    168,
    1584,
  ], 'occupied citadel blocks entry; Prince exits to a9/a10'),
  _PerftCase('R09', '11/11/11/11/11/10k/11/10A/5K5/11 -- w - 30', <int>[
    14,
    48,
    636,
  ], 'Adventitious King enters own citadel from k3'),
  _PerftCase('R10', '11/11/3r7/11/11/11/11/11/5K5/10k A- b - 30', <int>[
    2,
    22,
  ], 'wc occupied blocks black King; A in wc attacks k1'),
  _PerftCase('R11', '11/11/4r5k/11/11/1P9/11/11/11/4K6 -- w - 00', <int>[
    13,
    298,
    3823,
  ], 'two royals: check response not required'),
  _PerftCase('R12', '11/11/4r5k/11/11/1V9/11/11/11/4K6 -- w - 00', <int>[
    4,
    92,
    772,
  ], 'sole royal: must answer check'),
  _PerftCase('R13', "11/5'K5/11/10r/11/k10/11/11/11/10K -- w - 00", <int>[
    3,
    72,
    468,
  ], 'promoting King pawn to Prince resolves check'),
  _PerftCase('R14', '11/5r5/10k/11/11/5K5/11/11/11/11 -P b - 00', <int>[
    20,
    209,
  ], 'f9xf5 captures King leaving sole Prince in bc -> draw'),
  _PerftCase('R15', "'X10/1k9/11/11/11/r10/11/11/11/10K -- b - 10", <int>[
    25,
    69,
  ], 'waiting pawn cannot be captured and blocks a-file'),
  _PerftCase('R16', "e4k4'X/11/2'r8/11/3r1n5/4V6/11/11/11/K10 -- w - 10", <int>[
    9,
    239,
  ], 'placement only on e5 (replaces own V, fork) and b9 (traps a10 E)'),
  _PerftCase('R17', "5k4'X/11/'w10/3r7/5n5/4K6/11/11/11/11 -- w - 10", <int>[
    4,
    121,
  ], 'no placement on King square'),
  _PerftCase('R18', "3r7/2'X8/11/11/11/k10/11/5V5/11/10K -- w - 10", <int>[
    9,
    197,
  ], '2nd arrival teleports to f3 removing own V; c9xd10 removes 2 pieces'),
  _PerftCase('R19', "3r7/2'X8/11/11/11/k10/11/5K5/11/11 -- w - 10", <int>[
    8,
    192,
  ], 'King on f3 blocks 2nd arrival push and capture'),
  _PerftCase('R20', "11/2'X8/11/11/11/k10/11/11/11/10K -- w - 20", <int>[
    4,
    20,
  ], '3rd arrival promotes to Adventitious King'),
  _PerftCase('R21', "11/10k/5r5/11/11/11/1'G9/R6E3/11/5K5 -- w X 00", <int>[
    9,
    210,
  ], 'King Exchange with a3, b4, h3'),
  _PerftCase('R22', "11/10k/5r5/11/11/11/1'G9/R6E3/11/5K5 -- w - 00", <int>[
    6,
    138,
  ], 'King Exchange right exhausted'),
  _PerftCase('R23', "5K5/11/11/11/5r5/1'R9/10k/V10/11/11 -- w X 00", <int>[
    5,
    120,
  ], 'King on f10 cannot exchange with pawn, can with a3 V'),
  _PerftCase('R24', "10k/3R7/11/11/11/2'r8/2'G8/11/11/K8R1 -- b x 00", <int>[
    1,
    40,
  ], 'not stalemate: sole legal move is King Exchange'),
  _PerftCase('R25', "10k/3R7/11/11/11/2'r8/2'G8/11/11/K8R1 -- b - 00", <int>[
    0,
  ], 'stalemate: White wins'),
  _PerftCase('R26', '10k/11/11/11/11/11/11/11/10R/K8R1 -- b - 00', <int>[
    0,
  ], 'checkmate'),
  _PerftCase('R27', "10k/11/11/6't4/11/3n7/11/11/10R/K8R1 -- b x 00", <int>[
    2,
    80,
  ], 'not checkmate: two King Exchanges available'),
  _PerftCase(
    'R28',
    "T3wE'X4/K1'T6'n1/Pg1CV1Z1'E2/3g3'V3/11/1'c9/'g7Z2/ez8k/1n3n1'e1'k1/'C4'N2'x1'R -- w xCc 11",
    <int>[42, 1532, 63287],
    'mixed 1',
  ),
  _PerftCase(
    'R29',
    "3'Xe1zV3/'Gt9/7t'r'n1/2z2'g1v3/g2C2't'e1'w1/1'c1K2Zp1T1/1'e1rV2'KCg1/1Z2'v1z3k/2'k7C/7'x3 -P w XCc 11",
    <int>[40, 1953, 74410],
    'mixed 2',
  ),
  _PerftCase(
    'R30',
    "K5't1k2/1E9/5'g5/5R5/11/6N1e2/2'g2'w2'n't1/4n2'C3/3'c1w3'GA/2'x1c1w4 -- w XxCc 31",
    <int>[33, 924, 31122],
    'mixed 3',
  ),
  _PerftCase(
    'R31',
    "11/C1r5C'X1/K7'k2/zv2n3'r2/1V1V'R5'g/3C1k1'gW2/5g4'T/11/1'w1'Z2'Z'k3/3r'xZ4p -- w Xc 01",
    <int>[31, 1652, 49530],
    'mixed 4',
  ),
];

const List<_TransitionCase> _transitionCases = <_TransitionCase>[
  _TransitionCase(
    'H01',
    '11/11/K10/11/11/5P4k/11/11/11/3r7 -- w C 00',
    'a8-bc:f5',
    '11/11/11/11/11/5K4k/11/11/11/3r7 -P b - 00',
    'King to f5, Prince to bc, swap right consumed',
  ),
  _TransitionCase(
    'H02',
    "11/5'K5/11/10r/11/k10/11/11/11/10K -- w - 00",
    'f9-f10',
    '5P5/11/11/10r/11/k10/11/11/11/10K -- b - 00',
    'King pawn promotes to Prince',
  ),
  _TransitionCase(
    'H03',
    '11/5r5/10k/11/11/5K5/11/11/11/11 -P b - 00',
    'f9-f5',
    '11/11/10k/11/11/5r5/11/11/11/11 -P w - 00',
    'sole Prince in bc -> draw',
  ),
  _TransitionCase(
    'H04',
    "e4k4'X/11/2'r8/11/3r1n5/4V6/11/11/11/K10 -- w - 10",
    'k10@e5',
    "e4k5/11/2'r8/11/3r1n5/4'X6/11/11/11/K10 -- b - 10",
    'own Vizier removed by placement',
  ),
  _TransitionCase(
    'H05',
    "3r7/2'X8/11/11/11/k10/11/5V5/11/10K -- w - 10",
    'c9-d10',
    "11/11/11/11/11/k10/11/5'X5/11/10K -- b - 20",
    '2nd arrival to f3, d10 Rook and f3 Vizier removed',
  ),
  _TransitionCase(
    'H06',
    "11/2'X8/11/11/11/k10/11/11/11/10K -- w - 20",
    'c9-c10',
    '2A8/11/11/11/11/k10/11/11/11/10K -- b - 30',
    '3rd arrival promotes to Adventitious King',
  ),
  _TransitionCase(
    'H07',
    "11/10k/5r5/11/11/11/1'G9/R6E3/11/5K5 -- w X 00",
    'f1<>b4',
    "11/10k/5r5/11/11/11/1K9/R6E3/11/5'G5 -- b - 00",
    'King Exchange swaps f1 and b4, right consumed',
  ),
  _TransitionCase(
    'H08',
    "11/2'X8/11/11/11/k10/11/11/11/10K -- w - 00",
    'c9-c10',
    "2'X8/11/11/11/11/k10/11/11/11/10K -- b - 10",
    '1st arrival becomes waiting pawn, arrivals = 1',
  ),
];

String _flipMoveSpec(String spec) {
  String flipSq(String s) => Squares.name(Squares.rotate180(Squares.parse(s)));

  if (spec.contains(':')) {
    final parts = spec.split(':');
    final main = parts[0].split('-');
    return '${flipSq(main[0])}-${flipSq(main[1])}:${flipSq(parts[1])}';
  }
  if (spec.contains('@')) {
    final parts = spec.split('@');
    return '${flipSq(parts[0])}@${flipSq(parts[1])}';
  }
  if (spec.contains('<>')) {
    final parts = spec.split('<>');
    return '${flipSq(parts[0])}<>${flipSq(parts[1])}';
  }
  final parts = spec.split('-');
  return '${flipSq(parts[0])}-${flipSq(parts[1])}';
}

Set<String> _pieceMovesFromF5(int whiteKind, {Map<String, int>? extra}) {
  final pos = Position.empty();
  pos.setPiece(Squares.parse('f5'), Piece.make(PieceColor.white, whiteKind));
  pos.setPiece(
    Squares.parse('a1'),
    Piece.make(PieceColor.white, PieceKind.king),
  );
  pos.setPiece(
    Squares.parse('k1'),
    Piece.make(PieceColor.black, PieceKind.king),
  );
  if (extra != null) {
    for (final entry in extra.entries) {
      pos.setPiece(Squares.parse(entry.key), entry.value);
    }
  }
  pos.rebuildDerivedState();
  final f5 = Squares.parse('f5');
  final moves = pos.generateLegalMoves();
  return moves
      .where((m) => Move.from(m) == f5)
      .map((m) => Squares.name(Move.to(m)))
      .toSet();
}

void main() {
  group('Section 3.3 Reference Perft (R01-R31)', () {
    for (final tc in _referenceCases) {
      test('${tc.id}: ${tc.note}', () {
        final pos = Position.fromTfen(tc.tfen);
        expect(pos.toTfen(), tc.tfen, reason: 'TFEN round-trip for ${tc.id}');
        for (int depth = 1; depth <= tc.expected.length; depth++) {
          final nodes = pos.perft(depth);
          expect(
            nodes,
            tc.expected[depth - 1],
            reason: '${tc.id} perft($depth) mismatch',
          );
        }
      });
    }
  });

  group('Section 3.4 Move Transitions (H01-H08)', () {
    for (final tc in _transitionCases) {
      test('${tc.id}: ${tc.note}', () {
        final pos = Position.fromTfen(tc.beforeTfen);
        final move = pos.parseCoordinateMove(tc.moveSpec);
        expect(move, isNotNull, reason: '${tc.id} move ${tc.moveSpec} legal');
        pos.makeMove(move!);
        expect(pos.toTfen(), tc.afterTfen, reason: '${tc.id} post-move TFEN');
        pos.unmakeMove();
        expect(pos.toTfen(), tc.beforeTfen, reason: '${tc.id} unmake TFEN');
      });
    }
  });

  group('Terminal Outcomes (R14, R25, R26)', () {
    test('R25 reports stalemate -> White wins', () {
      final pos = Position.fromTfen(
        "10k/3R7/11/11/11/2'r8/2'G8/11/11/K8R1 -- b - 00",
      );
      final outcome = pos.evaluateOutcome();
      expect(outcome.isGameOver, isTrue);
      expect(outcome.status, GameStatus.whiteWins);
      expect(outcome.reason, GameEndReason.stalemate);
    });

    test('R26 reports checkmate -> White wins', () {
      final pos = Position.fromTfen(
        '10k/11/11/11/11/11/11/11/10R/K8R1 -- b - 00',
      );
      final outcome = pos.evaluateOutcome();
      expect(outcome.isGameOver, isTrue);
      expect(outcome.status, GameStatus.whiteWins);
      expect(outcome.reason, GameEndReason.checkmate);
    });

    test('R14 after f9xf5 reports citadel draw', () {
      final pos = Position.fromTfen(
        '11/5r5/10k/11/11/5K5/11/11/11/11 -P b - 00',
      );
      final move = pos.parseCoordinateMove('f9-f5')!;
      pos.makeMove(move);
      final outcome = pos.evaluateOutcome();
      expect(outcome.isGameOver, isTrue);
      expect(outcome.status, GameStatus.draw);
      expect(outcome.reason, GameEndReason.citadelDraw);
      expect(pos.generateLegalMoves(), isEmpty);
    });
  });

  group('Section 3.5 Empty-board Piece Movements', () {
    test('Giraffe f5', () {
      expect(
        _pieceMovesFromF5(PieceKind.giraffe),
        'e1 g1 a4 b4 j4 k4 a6 b6 j6 k6 e9 g9 e10 g10'.split(' ').toSet(),
      );
    });

    test('Giraffe f5 with own piece on g6', () {
      expect(
        _pieceMovesFromF5(
          PieceKind.giraffe,
          extra: <String, int>{
            'g6': Piece.make(PieceColor.white, PieceKind.vizier),
          },
        ),
        'e1 g1 a4 b4 j4 k4 a6 b6 e9 e10'.split(' ').toSet(),
      );
    });

    test('Giraffe f5 with enemy piece on e8', () {
      expect(
        _pieceMovesFromF5(
          PieceKind.giraffe,
          extra: <String, int>{
            'e8': Piece.make(PieceColor.black, PieceKind.vizier),
          },
        ),
        'e1 g1 a4 b4 j4 k4 a6 b6 j6 k6 g9 g10'.split(' ').toSet(),
      );
    });

    test('Giraffe f5 with enemy piece on e9', () {
      expect(
        _pieceMovesFromF5(
          PieceKind.giraffe,
          extra: <String, int>{
            'e9': Piece.make(PieceColor.black, PieceKind.vizier),
          },
        ),
        'e1 g1 a4 b4 j4 k4 a6 b6 j6 k6 e9 g9 g10'.split(' ').toSet(),
      );
    });

    test('Picket f5', () {
      expect(
        _pieceMovesFromF5(PieceKind.picket),
        'b1 j1 c2 i2 d3 h3 d7 h7 c8 i8 b9 j9 a10 k10'.split(' ').toSet(),
      );
    });

    test('Picket f5 with piece on g6', () {
      expect(
        _pieceMovesFromF5(
          PieceKind.picket,
          extra: <String, int>{
            'g6': Piece.make(PieceColor.black, PieceKind.vizier),
          },
        ),
        'b1 j1 c2 i2 d3 h3 d7 c8 b9 a10'.split(' ').toSet(),
      );
    });

    test('Camel f5', () {
      expect(
        _pieceMovesFromF5(PieceKind.camel),
        'e2 g2 c4 i4 c6 i6 e8 g8'.split(' ').toSet(),
      );
    });

    test('Elephant f5', () {
      expect(
        _pieceMovesFromF5(PieceKind.elephant),
        'd3 h3 d7 h7'.split(' ').toSet(),
      );
    });

    test('War Engine f5', () {
      expect(
        _pieceMovesFromF5(PieceKind.warEngine),
        'f3 d5 h5 f7'.split(' ').toSet(),
      );
    });
  });

  group('Section 3.6 180-Degree Color-Swap Symmetry (R01-R31 & H01-H08)', () {
    for (final tc in _referenceCases) {
      test('Symmetry ${tc.id}', () {
        final flipped = Position.flipTfen180(tc.tfen);
        expect(
          Position.flipTfen180(flipped),
          tc.tfen,
          reason: 'Double flip restores TFEN for ${tc.id}',
        );
        final pos = Position.fromTfen(flipped);
        expect(pos.toTfen(), flipped);
        for (int depth = 1; depth <= tc.expected.length; depth++) {
          expect(
            pos.perft(depth),
            tc.expected[depth - 1],
            reason: 'Symmetry ${tc.id} perft($depth) mismatch',
          );
        }
      });
    }

    for (final tc in _transitionCases) {
      test('Symmetry ${tc.id}', () {
        final flippedBefore = Position.flipTfen180(tc.beforeTfen);
        final flippedAfter = Position.flipTfen180(tc.afterTfen);
        final flippedMove = _flipMoveSpec(tc.moveSpec);
        final pos = Position.fromTfen(flippedBefore);
        final move = pos.parseCoordinateMove(flippedMove);
        expect(move, isNotNull, reason: 'Symmetry ${tc.id} move $flippedMove');
        pos.makeMove(move!);
        expect(pos.toTfen(), flippedAfter);
        pos.unmakeMove();
        expect(pos.toTfen(), flippedBefore);
      });
    }
  });
}
