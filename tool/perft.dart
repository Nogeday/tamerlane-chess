import 'dart:io';

import 'package:tamerlane_chess/engine/engine.dart';

/// CLI perft runner for the Tamerlane Chess rules engine.
/// Usage:
///   dart run tool/perft.dart [maxDepth] [tfen]
void main(List<String> args) {
  final maxDepth = args.isNotEmpty ? (int.tryParse(args[0]) ?? 4) : 4;
  final tfen = args.length >= 2
      ? args.sublist(1).join(' ')
      : Position.initialTfen;
  final pos = Position.fromTfen(tfen);

  stdout.writeln('TFEN: ${pos.toTfen()}');
  for (int depth = 1; depth <= maxDepth; depth++) {
    final sw = Stopwatch()..start();
    final nodes = pos.perft(depth);
    sw.stop();
    final ms = sw.elapsedMilliseconds;
    final nps = ms > 0 ? (nodes * 1000 ~/ ms) : nodes;
    stdout.writeln('perft($depth) = $nodes  ($ms ms, $nps nps)');
  }
}
