import '../engine/engine.dart';
import 'eval.dart';
import 'search.dart';

/// Request sent to an [AiRunner] implementation.
final class AiRequest {
  const AiRequest({
    required this.requestId,
    required this.tfen,
    required this.difficulty,
    this.allowKingExchange = true,
    this.modernDrawRules = false,
    this.historyKeys = const <String>[],
    this.timeLimitMs,
    this.maxDepth,
  });

  final int requestId;
  final String tfen;
  final AiDifficulty difficulty;
  final bool allowKingExchange;
  final bool modernDrawRules;
  final List<String> historyKeys;
  final int? timeLimitMs;
  final int? maxDepth;
}

/// Response returned by an [AiRunner] implementation.
final class AiResponse {
  const AiResponse({
    required this.requestId,
    required this.bestMove,
    required this.score,
    required this.depth,
    required this.nodes,
    required this.elapsedMs,
  });

  final int requestId;
  final int bestMove;
  final int score;
  final int depth;
  final int nodes;
  final int elapsedMs;
}

/// Platform-abstracted AI runner: long-lived isolate on IO/Android, yielding
/// depth-2 cooperative loop on Web.
abstract class AiRunner {
  /// Starts computing the best move for [request]. Returns `null` if cancelled
  /// or superseded by a newer request.
  Future<AiResponse?> computeMove(AiRequest request);

  /// Evaluates whether the AI should accept a draw offer (`score <= 0`).
  Future<bool> evaluateDrawOffer({
    required String tfen,
    required bool allowKingExchange,
    required List<String> historyKeys,
  });

  /// Immediately cancels any in-flight search (killing & respawning the worker
  /// isolate on IO platforms) so Undo, New Game, or screen exit is instant.
  Future<void> cancelAndReset();

  /// Releases resources permanently.
  Future<void> dispose();

  /// Helper to run synchronous draw-offer check.
  static bool evaluateDrawOfferSync({
    required String tfen,
    required bool allowKingExchange,
    required List<String> historyKeys,
  }) {
    final pos = Position.fromTfen(tfen, allowKingExchange: allowKingExchange);
    return SearchEngine(ttPowerOfTwo: 14)
        .shouldAcceptDrawOffer(pos, historyKeys: historyKeys.toSet());
  }
}
