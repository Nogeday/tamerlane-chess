import 'dart:async';
import 'dart:isolate';

import '../engine/engine.dart';
import 'eval.dart';
import 'runner_interface.dart';
import 'search.dart';

/// Creates the native IO (Android/Linux/macOS/Windows) isolate-backed runner.
AiRunner createAiRunner() => IsolateAiRunner();

/// Single long-lived background isolate runner.
///
/// Because an isolate cannot read messages while running a CPU-bound search,
/// [cancelAndReset] immediately kills the isolate and respawns a clean one;
/// any stale response with an old `requestId` is ignored.
final class IsolateAiRunner implements AiRunner {
  Isolate? _isolate;
  ReceivePort? _receivePort;
  SendPort? _workerSendPort;
  Completer<SendPort?>? _readyCompleter;

  int _activeRequestId = 0;
  Completer<AiResponse?>? _pendingCompleter;
  bool _disposed = false;

  Future<void> _ensureWorker() async {
    if (_disposed) return;
    if (_workerSendPort != null && _isolate != null) return;
    if (_readyCompleter != null) {
      await _readyCompleter!.future;
      return;
    }

    final completer = Completer<SendPort?>();
    _readyCompleter = completer;

    final port = ReceivePort();
    _receivePort = port;

    port.listen((dynamic message) {
      if (message is SendPort) {
        _workerSendPort = message;
        if (!completer.isCompleted) {
          completer.complete(message);
        }
        return;
      }

      if (message is Map<String, Object?>) {
        final reqId = message['requestId'] as int? ?? -1;
        if (reqId != _activeRequestId) {
          // Stale response — ignore.
          return;
        }
        final pending = _pendingCompleter;
        _pendingCompleter = null;
        if (pending != null && !pending.isCompleted) {
          pending.complete(
            AiResponse(
              requestId: reqId,
              bestMove: message['bestMove'] as int? ?? Move.none,
              score: message['score'] as int? ?? 0,
              depth: message['depth'] as int? ?? 0,
              nodes: message['nodes'] as int? ?? 0,
              elapsedMs: message['elapsedMs'] as int? ?? 0,
            ),
          );
        }
      }
    });

    _isolate = await Isolate.spawn(_workerEntry, port.sendPort);
    await completer.future;
  }

  @override
  Future<AiResponse?> computeMove(AiRequest request) async {
    if (_disposed) return null;

    // If a search is already in flight, cancel it cleanly first.
    if (_pendingCompleter != null && !_pendingCompleter!.isCompleted) {
      await cancelAndReset();
    }

    await _ensureWorker();
    if (_disposed || _workerSendPort == null) return null;

    _activeRequestId = request.requestId;
    final completer = Completer<AiResponse?>();
    _pendingCompleter = completer;

    _workerSendPort!.send(<String, Object?>{
      'requestId': request.requestId,
      'tfen': request.tfen,
      'difficulty': request.difficulty.index,
      'allowKingExchange': request.allowKingExchange,
      'modernDrawRules': request.modernDrawRules,
      'historyKeys': request.historyKeys,
      'timeLimitMs': request.timeLimitMs,
      'maxDepth': request.maxDepth,
    });

    return completer.future;
  }

  @override
  Future<bool> evaluateDrawOffer({
    required String tfen,
    required bool allowKingExchange,
    required List<String> historyKeys,
  }) async {
    return Isolate.run(
      () => AiRunner.evaluateDrawOfferSync(
        tfen: tfen,
        allowKingExchange: allowKingExchange,
        historyKeys: historyKeys,
      ),
    );
  }

  @override
  Future<void> cancelAndReset() async {
    _activeRequestId++;
    final pending = _pendingCompleter;
    _pendingCompleter = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete(null);
    }

    _killWorker();
    if (!_disposed) {
      // Pre-warm a fresh isolate for the next move.
      unawaited(_ensureWorker());
    }
  }

  void _killWorker() {
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _receivePort?.close();
    _receivePort = null;
    _workerSendPort = null;
    final ready = _readyCompleter;
    _readyCompleter = null;
    if (ready != null && !ready.isCompleted) {
      ready.complete(null);
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _activeRequestId++;
    final pending = _pendingCompleter;
    _pendingCompleter = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete(null);
    }
    _killWorker();
  }
}

void _workerEntry(SendPort mainSendPort) {
  final workerPort = ReceivePort();
  mainSendPort.send(workerPort.sendPort);

  final engine = SearchEngine(ttPowerOfTwo: 16);

  workerPort.listen((dynamic message) {
    if (message is! Map<String, Object?>) return;

    final reqId = message['requestId'] as int;
    final tfen = message['tfen'] as String;
    final diffIdx = message['difficulty'] as int;
    final allowKingExchange = message['allowKingExchange'] as bool? ?? true;
    final modernDrawRules = message['modernDrawRules'] as bool? ?? false;
    final rawHistory = message['historyKeys'] as List<dynamic>? ?? const [];
    final timeLimitMs = message['timeLimitMs'] as int?;
    final maxDepth = message['maxDepth'] as int?;

    final difficulty = AiDifficulty.values[diffIdx];
    final pos = Position.fromTfen(tfen, allowKingExchange: allowKingExchange);
    final historySet = rawHistory.map((e) => e.toString()).toSet();

    final result = engine.search(
      pos,
      SearchOptions(
        difficulty: difficulty,
        timeLimitMs: timeLimitMs,
        maxDepth: maxDepth,
        modernDrawRules: modernDrawRules,
        historyKeys: historySet,
      ),
    );

    mainSendPort.send(<String, Object?>{
      'requestId': reqId,
      'bestMove': result.bestMove,
      'score': result.score,
      'depth': result.depth,
      'nodes': result.nodes,
      'elapsedMs': result.elapsedMs,
    });
  });
}
