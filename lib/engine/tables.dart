import 'dart:typed_data';

import 'squares.dart';

/// Precomputed static movement and attack lookup tables for the 11x10+2 board.
///
/// Citadels appear ONLY in [kingNeighbors] (and [citadelAdjacent]) so non-royal
/// pieces are structurally unable to enter, cross, or threaten a citadel.
final class MoveTables {
  MoveTables._() {
    _initLeapers();
    _initRays();
    _initGiraffe();
  }

  static final MoveTables instance = MoveTables._();

  /// King / Prince / Adventitious King main-board neighbors (length 112).
  /// For main board squares: up to 8 adjacent main board squares (NO citadels).
  /// For citadels: the 3 adjacent main-board squares.
  late final List<Uint8List> kingBoardNeighbors;

  /// Full royalty adjacency including citadels, used for attack detection.
  /// For k1,k2,k3 includes wc; for a8,a9,a10 includes bc; for wc/bc the 3 neighbors.
  late final List<Uint8List> kingAttackNeighbors;

  /// Adjacent citadel for a main board square, or [Squares.none] if not adjacent.
  late final Int16List adjacentCitadel;

  late final List<Uint8List> ferzTargets;
  late final List<Uint8List> vizierTargets;
  late final List<Uint8List> knightTargets;
  late final List<Uint8List> elephantTargets;
  late final List<Uint8List> camelTargets;
  late final List<Uint8List> warEngineTargets;

  /// Pawn capture targets by color `[color][sq]` (main board only).
  late final List<List<Uint8List>> pawnCaptureTargets;

  /// Pawn attack sources by attacker color `[attackerColor][targetSq]`:
  /// squares from which a pawn of `attackerColor` attacks `targetSq`.
  late final List<List<Uint8List>> pawnAttackSources;

  /// 4 orthogonal rays per main-board square (up, down, left, right).
  late final List<List<Uint8List>> rookRays;

  /// 4 diagonal rays per main-board square (length >= 2 only, since Picket
  /// requires at least 2 squares; index 0 is the mandatory empty first step).
  late final List<List<Uint8List>> picketRays;

  /// Up to 8 Giraffe paths per main-board square.
  /// Each path has length >= 4: `[diagSq, ortho1, ortho2, land0, land1, ...]`.
  /// `path[0]`, `path[1]`, `path[2]` must all be empty; landing squares begin at index 3.
  late final List<List<Uint8List>> giraffePaths;

  /// Reverse Giraffe attack lookup: for each target square `sq` (0..109),
  /// up to 4 orthogonal rays `ray` of empty squares, paired with the 2 diagonal
  /// attacker squares at each step `k >= 2` (i.e. 3rd empty square along the ray:
  /// `orthoSteps[0]`, `orthoSteps[1]`, `orthoSteps[2]` empty -> attackers at `k=2`, etc.).
  late final List<List<GiraffeReverseRay>> giraffeReverseRays;

  void _initLeapers() {
    kingBoardNeighbors = List<Uint8List>.generate(
      Squares.totalSquares,
      (sq) => _buildKingBoardNeighbors(sq),
    );
    kingAttackNeighbors = List<Uint8List>.generate(
      Squares.totalSquares,
      (sq) => _buildKingAttackNeighbors(sq),
    );
    adjacentCitadel = Int16List(Squares.totalSquares)
      ..fillRange(0, Squares.totalSquares, Squares.none);
    adjacentCitadel[Squares.k1] = Squares.citadelWhite;
    adjacentCitadel[Squares.k2] = Squares.citadelWhite;
    adjacentCitadel[Squares.k3] = Squares.citadelWhite;
    adjacentCitadel[Squares.a8] = Squares.citadelBlack;
    adjacentCitadel[Squares.a9] = Squares.citadelBlack;
    adjacentCitadel[Squares.a10] = Squares.citadelBlack;

    ferzTargets = _buildLeaperTable(const <(int, int)>[
      (-1, -1),
      (1, -1),
      (-1, 1),
      (1, 1),
    ]);
    vizierTargets = _buildLeaperTable(const <(int, int)>[
      (-1, 0),
      (1, 0),
      (0, -1),
      (0, 1),
    ]);
    knightTargets = _buildLeaperTable(const <(int, int)>[
      (-2, -1),
      (-2, 1),
      (-1, -2),
      (-1, 2),
      (1, -2),
      (1, 2),
      (2, -1),
      (2, 1),
    ]);
    elephantTargets = _buildLeaperTable(const <(int, int)>[
      (-2, -2),
      (2, -2),
      (-2, 2),
      (2, 2),
    ]);
    camelTargets = _buildLeaperTable(const <(int, int)>[
      (-3, -1),
      (-3, 1),
      (-1, -3),
      (-1, 3),
      (1, -3),
      (1, 3),
      (3, -1),
      (3, 1),
    ]);
    warEngineTargets = _buildLeaperTable(const <(int, int)>[
      (-2, 0),
      (2, 0),
      (0, -2),
      (0, 2),
    ]);

    pawnCaptureTargets = List<List<Uint8List>>.generate(2, (color) {
      final dr = color == 0 ? 1 : -1;
      return List<Uint8List>.generate(Squares.mainBoardCount, (sq) {
        final f = Squares.file(sq);
        final r = Squares.rank(sq);
        final list = <int>[];
        if (Squares.isValidCoords(f - 1, r + dr)) {
          list.add(Squares.fromFileRank(f - 1, r + dr));
        }
        if (Squares.isValidCoords(f + 1, r + dr)) {
          list.add(Squares.fromFileRank(f + 1, r + dr));
        }
        return Uint8List.fromList(list);
      });
    });

    pawnAttackSources = List<List<Uint8List>>.generate(2, (attackerColor) {
      // White pawns move +1 rank, so they attack sq from rank - 1.
      // Black pawns move -1 rank, so they attack sq from rank + 1.
      final dr = attackerColor == 0 ? -1 : 1;
      return List<Uint8List>.generate(Squares.mainBoardCount, (sq) {
        final f = Squares.file(sq);
        final r = Squares.rank(sq);
        final list = <int>[];
        if (Squares.isValidCoords(f - 1, r + dr)) {
          list.add(Squares.fromFileRank(f - 1, r + dr));
        }
        if (Squares.isValidCoords(f + 1, r + dr)) {
          list.add(Squares.fromFileRank(f + 1, r + dr));
        }
        return Uint8List.fromList(list);
      });
    });
  }

  Uint8List _buildKingBoardNeighbors(int sq) {
    if (sq == Squares.citadelWhite) {
      return Uint8List.fromList(<int>[Squares.k1, Squares.k2, Squares.k3]);
    }
    if (sq == Squares.citadelBlack) {
      return Uint8List.fromList(<int>[Squares.a8, Squares.a9, Squares.a10]);
    }
    final f = Squares.file(sq);
    final r = Squares.rank(sq);
    final out = <int>[];
    for (int dr = -1; dr <= 1; dr++) {
      for (int df = -1; df <= 1; df++) {
        if (df == 0 && dr == 0) continue;
        if (Squares.isValidCoords(f + df, r + dr)) {
          out.add(Squares.fromFileRank(f + df, r + dr));
        }
      }
    }
    return Uint8List.fromList(out);
  }

  Uint8List _buildKingAttackNeighbors(int sq) {
    final base = _buildKingBoardNeighbors(sq).toList();
    if (sq == Squares.k1 || sq == Squares.k2 || sq == Squares.k3) {
      base.add(Squares.citadelWhite);
    } else if (sq == Squares.a8 || sq == Squares.a9 || sq == Squares.a10) {
      base.add(Squares.citadelBlack);
    }
    return Uint8List.fromList(base);
  }

  List<Uint8List> _buildLeaperTable(List<(int, int)> offsets) {
    return List<Uint8List>.generate(Squares.mainBoardCount, (sq) {
      final f = Squares.file(sq);
      final r = Squares.rank(sq);
      final out = <int>[];
      for (final (df, dr) in offsets) {
        if (Squares.isValidCoords(f + df, r + dr)) {
          out.add(Squares.fromFileRank(f + df, r + dr));
        }
      }
      return Uint8List.fromList(out);
    });
  }

  void _initRays() {
    const orthoDirs = <(int, int)>[(1, 0), (-1, 0), (0, 1), (0, -1)];
    const diagDirs = <(int, int)>[(1, 1), (1, -1), (-1, 1), (-1, -1)];

    rookRays = List<List<Uint8List>>.generate(Squares.mainBoardCount, (sq) {
      final f = Squares.file(sq);
      final r = Squares.rank(sq);
      final rays = <Uint8List>[];
      for (final (df, dr) in orthoDirs) {
        final ray = <int>[];
        int nf = f + df;
        int nr = r + dr;
        while (Squares.isValidCoords(nf, nr)) {
          ray.add(Squares.fromFileRank(nf, nr));
          nf += df;
          nr += dr;
        }
        if (ray.isNotEmpty) {
          rays.add(Uint8List.fromList(ray));
        }
      }
      return rays;
    });

    picketRays = List<List<Uint8List>>.generate(Squares.mainBoardCount, (sq) {
      final f = Squares.file(sq);
      final r = Squares.rank(sq);
      final rays = <Uint8List>[];
      for (final (df, dr) in diagDirs) {
        final ray = <int>[];
        int nf = f + df;
        int nr = r + dr;
        while (Squares.isValidCoords(nf, nr)) {
          ray.add(Squares.fromFileRank(nf, nr));
          nf += df;
          nr += dr;
        }
        // Picket requires at least 2 squares along the diagonal.
        if (ray.length >= 2) {
          rays.add(Uint8List.fromList(ray));
        }
      }
      return rays;
    });
  }

  void _initGiraffe() {
    const diagDirs = <(int, int)>[(1, 1), (1, -1), (-1, 1), (-1, -1)];

    giraffePaths = List<List<Uint8List>>.generate(Squares.mainBoardCount, (sq) {
      final f = Squares.file(sq);
      final r = Squares.rank(sq);
      final paths = <Uint8List>[];
      for (final (dx, dy) in diagDirs) {
        final df0 = f + dx;
        final dr0 = r + dy;
        if (!Squares.isValidCoords(df0, dr0)) continue;
        final diagSq = Squares.fromFileRank(df0, dr0);

        // Outward horizontal continuation: (dx, 0)
        final horiz = <int>[diagSq];
        int nf = df0 + dx;
        while (Squares.isValidCoords(nf, dr0)) {
          horiz.add(Squares.fromFileRank(nf, dr0));
          nf += dx;
        }
        if (horiz.length >= 4) {
          paths.add(Uint8List.fromList(horiz));
        }

        // Outward vertical continuation: (0, dy)
        final vert = <int>[diagSq];
        int nr = dr0 + dy;
        while (Squares.isValidCoords(df0, nr)) {
          vert.add(Squares.fromFileRank(df0, nr));
          nr += dy;
        }
        if (vert.length >= 4) {
          paths.add(Uint8List.fromList(vert));
        }
      }
      return paths;
    });

    // Reverse Giraffe lookup: from target sq, walk k >= 3 empty steps in an
    // orthogonal direction (odx, ody), then step 1 diagonal further in the same
    // axis (odx, ±1) or (±1, ody) to find an attacking Giraffe.
    const orthoDirs = <(int, int)>[(1, 0), (-1, 0), (0, 1), (0, -1)];
    giraffeReverseRays = List<List<GiraffeReverseRay>>.generate(
      Squares.mainBoardCount,
      (sq) {
        final f = Squares.file(sq);
        final r = Squares.rank(sq);
        final rays = <GiraffeReverseRay>[];
        for (final (odx, ody) in orthoDirs) {
          final steps = <int>[];
          final diagA = <int>[];
          final diagB = <int>[];
          int nf = f + odx;
          int nr = r + ody;
          int stepIdx = 0;
          while (Squares.isValidCoords(nf, nr)) {
            steps.add(Squares.fromFileRank(nf, nr));
            if (stepIdx >= 2) {
              // At stepIdx == 2, this is the 3rd empty square (corner D).
              // Check the two diagonal attacker squares continuing outward.
              int a = Squares.none;
              int b = Squares.none;
              if (odx != 0) {
                if (Squares.isValidCoords(nf + odx, nr - 1)) {
                  a = Squares.fromFileRank(nf + odx, nr - 1);
                }
                if (Squares.isValidCoords(nf + odx, nr + 1)) {
                  b = Squares.fromFileRank(nf + odx, nr + 1);
                }
              } else {
                if (Squares.isValidCoords(nf - 1, nr + ody)) {
                  a = Squares.fromFileRank(nf - 1, nr + ody);
                }
                if (Squares.isValidCoords(nf + 1, nr + ody)) {
                  b = Squares.fromFileRank(nf + 1, nr + ody);
                }
              }
              diagA.add(a);
              diagB.add(b);
            } else {
              diagA.add(Squares.none);
              diagB.add(Squares.none);
            }
            nf += odx;
            nr += ody;
            stepIdx++;
          }
          // Trim trailing steps that have no valid attacker squares at all.
          while (steps.isNotEmpty &&
              diagA.last == Squares.none &&
              diagB.last == Squares.none) {
            steps.removeLast();
            diagA.removeLast();
            diagB.removeLast();
          }
          if (steps.length >= 3) {
            rays.add(
              GiraffeReverseRay(
                Uint8List.fromList(steps),
                Int16List.fromList(diagA),
                Int16List.fromList(diagB),
              ),
            );
          }
        }
        return rays;
      },
    );
  }
}

final class GiraffeReverseRay {
  const GiraffeReverseRay(this.emptySteps, this.attackerA, this.attackerB);

  final Uint8List emptySteps;
  final Int16List attackerA;
  final Int16List attackerB;
}
