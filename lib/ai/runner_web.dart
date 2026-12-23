import '../engine/engine.dart';
import 'runner_interface.dart';
import 'search.dart';

/// Creates the Web cooperative-yielding runner (max depth 2, yields between
/// root moves so Flutter Web never freezes).
AiRunner createAiRunner() => WebAiRunner();

final class WebAiRunner implements AiRunner {
  final SearchEngine _engine = SearchEngine(ttPowerOfTwo: 14);
  int _activeRequestId = 0;
  bool _disposed = false;

  @override
  Future<AiResponse?> computeMove(AiRequest request) async {
    if (_disposed) return null;
    _activeRequestId = request.requestId;
    final myId = request.requestId;

    final pos = Position.fromTfen(
      request.tfen,
      allowKingExchange: request.allowKingExchange,
    );

    final cappedDepth = (request.maxDepth ?? 2).clamp(1, 2);
    final res = await _engine.searchYielding(
      pos,
      SearchOptions(
        difficulty: request.difficulty,
        maxDepth: cappedDepth,
        timeLimitMs: request.timeLimitMs ?? 1500,
        modernDrawRules: request.modernDrawRules,
        historyKeys: request.historyKeys.toSet(),
      ),
      isCancelled: () => _disposed || _activeRequestId != myId,
    );

    if (_disposed || _activeRequestId != myId) {
      return null;
    }

    return AiResponse(
      requestId: myId,
      bestMove: res.bestMove,
      score: res.score,
      depth: res.depth,
      nodes: res.nodes,
      elapsedMs: res.elapsedMs,
    );
  }

  @override
  Future<bool> evaluateDrawOffer({
    required String tfen,
    required bool allowKingExchange,
    required List<String> historyKeys,
  }) async {
    await Future<void>.delayed(Duration.zero);
    return AiRunner.evaluateDrawOfferSync(
      tfen: tfen,
      allowKingExchange: allowKingExchange,
      historyKeys: historyKeys,
    );
  }

  @override
  Future<void> cancelAndReset() async {
    _activeRequestId++;
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _activeRequestId++;
  }
}
