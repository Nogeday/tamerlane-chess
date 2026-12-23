import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ai/ai.dart';
import '../data/audio_service.dart';
import '../data/saved_game.dart';
import '../data/settings.dart';
import '../data/stats.dart';
import '../data/storage.dart';
import '../engine/engine.dart';
import 'strings_tr.dart';
import 'widgets/tamerlane_board.dart';

/// Must be overridden at app startup in [ProviderScope].
final appStorageProvider = Provider<AppStorage>((ref) {
  throw StateError('appStorageProvider must be overridden');
});

/// Injectable AI runner factory for testing and platform isolation.
final aiRunnerFactoryProvider = Provider<AiRunner Function()>((ref) {
  return createAiRunner;
});

/// Minimum AI reply delay (500 ms in production so moves are noticeable;
/// overridable to Duration.zero in unit/widget tests).
final aiMinDelayProvider = Provider<Duration>((ref) {
  return const Duration(milliseconds: 500);
});

final feedbackServiceProvider = Provider<FeedbackService>((ref) {
  final service = FeedbackService();
  ref.onDispose(service.dispose);
  return service;
});

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(appStorageProvider).loadSettings();

  Future<void> setSoundEnabled(bool v) async {
    state = state.copyWith(soundEnabled: v);
    await ref.read(appStorageProvider).saveSettings(state);
  }

  Future<void> setHapticsEnabled(bool v) async {
    state = state.copyWith(hapticsEnabled: v);
    await ref.read(appStorageProvider).saveSettings(state);
  }

  Future<void> setCheckeredBoard(bool v) async {
    state = state.copyWith(checkeredBoard: v);
    await ref.read(appStorageProvider).saveSettings(state);
  }

  Future<void> setModernDrawRules(bool v) async {
    state = state.copyWith(modernDrawRules: v);
    await ref.read(appStorageProvider).saveSettings(state);
  }
}

final statsProvider = NotifierProvider<StatsNotifier, GameStats>(
  StatsNotifier.new,
);

class StatsNotifier extends Notifier<GameStats> {
  @override
  GameStats build() => ref.read(appStorageProvider).loadStats();

  Future<void> record(AiDifficulty difficulty, {required int outcome}) async {
    state = state.recordResult(difficulty, outcome: outcome);
    await ref.read(appStorageProvider).saveStats(state);
  }

  Future<void> reset() async {
    state = const GameStats();
    await ref.read(appStorageProvider).saveStats(state);
  }
}

/// Holds the currently verified autosaved game (or null if none / corrupt).
final savedGameProvider = NotifierProvider<SavedGameNotifier, SavedGame?>(
  SavedGameNotifier.new,
);

class SavedGameNotifier extends Notifier<SavedGame?> {
  SavedGame? _initial;

  void seedInitial(SavedGame? game) {
    _initial = game;
  }

  @override
  SavedGame? build() => _initial;

  Future<void> save(SavedGame game) async {
    state = game;
    await ref.read(appStorageProvider).saveGame(game);
  }

  Future<void> clear() async {
    state = null;
    await ref.read(appStorageProvider).clearSavedGame();
  }
}

/// One played move entry for the move list and captured piece tracking.
final class MoveLogEntry {
  const MoveLogEntry({
    required this.ply,
    required this.side,
    required this.move,
    required this.coordSpec,
    required this.notationTr,
    required this.removedPieces,
    required this.zobristHexAfter,
  });

  final int ply;
  final int side;
  final int move;
  final String coordSpec;
  final String notationTr;
  final List<int> removedPieces;
  final String zobristHexAfter;
}

/// Configuration for starting or resuming a game session.
final class GameSessionConfig {
  const GameSessionConfig({
    required this.mode,
    this.aiDifficulty = AiDifficulty.medium,
    this.humanColor = PieceColor.white,
    this.allowKingExchange = true,
    this.autoFlipTwoPlayer = false,
    this.initialTfen = Position.initialTfen,
    this.initialMoves = const <String>[],
    this.isDevSandbox = false,
  });

  factory GameSessionConfig.fromSaved(SavedGame saved) {
    return GameSessionConfig(
      mode: saved.mode,
      aiDifficulty: saved.aiDifficulty,
      humanColor: saved.humanColor,
      allowKingExchange: saved.allowKingExchange,
      autoFlipTwoPlayer: saved.autoFlipTwoPlayer,
      initialTfen: saved.initialTfen,
      initialMoves: saved.moves,
    );
  }

  final GameMode mode;
  final AiDifficulty aiDifficulty;
  final int humanColor;
  final bool allowKingExchange;
  final bool autoFlipTwoPlayer;
  final String initialTfen;
  final List<String> initialMoves;
  final bool isDevSandbox;
}

/// Immutable snapshot consumed by [GameScreen].
final class GameUiState {
  const GameUiState({
    required this.config,
    required this.position,
    required this.legalMoves,
    required this.moveLog,
    required this.capturedWhite,
    required this.capturedBlack,
    required this.outcome,
    required this.flipped,
    required this.selectedSquare,
    required this.highlights,
    required this.kingExchangeMode,
    required this.isAiThinking,
    required this.gameOverOverlayDismissed,
    required this.lastMoveFrom,
    required this.lastMoveTo,
    required this.animatedFrom,
    required this.animatedTo,
    required this.animatedPiece,
    required this.animationKey,
    this.noticeText,
    this.noticeSeq = 0,
  });

  final GameSessionConfig config;
  final Position position;
  final List<int> legalMoves;
  final List<MoveLogEntry> moveLog;
  final List<int> capturedWhite;
  final List<int> capturedBlack;
  final GameOutcome outcome;
  final bool flipped;
  final int? selectedSquare;
  final Map<int, TargetHighlightKind> highlights;
  final bool kingExchangeMode;
  final bool isAiThinking;
  final bool gameOverOverlayDismissed;
  final int? lastMoveFrom;
  final int? lastMoveTo;
  final int? animatedFrom;
  final int? animatedTo;
  final int? animatedPiece;
  final int animationKey;
  final String? noticeText;
  final int noticeSeq;

  bool get isHumanTurn {
    if (outcome.isGameOver) return false;
    if (config.mode == GameMode.twoPlayer) return true;
    return position.sideToMove == config.humanColor && !isAiThinking;
  }

  bool get canKingExchange {
    if (!isHumanTurn) return false;
    for (final m in legalMoves) {
      if (Move.type(m) == MoveType.kingExchange) return true;
    }
    return false;
  }

  bool get hasWaitingPawn {
    if (!isHumanTurn) return false;
    for (final m in legalMoves) {
      if (Move.type(m) == MoveType.placement) return true;
    }
    return false;
  }

  bool get canUndo {
    if (outcome.isGameOver) return false;
    if (moveLog.isEmpty) return false;
    if (config.mode == GameMode.twoPlayer) return true;
    // In vs AI: can undo as long as human has made at least one move.
    return moveLog.any((e) => e.side == config.humanColor);
  }

  int? get checkedSquare {
    if (outcome.isGameOver && outcome.reason == GameEndReason.citadelDraw) {
      return null;
    }
    if (!position.isInCheck(position.sideToMove)) return null;
    return position.soleRoyalSquare(position.sideToMove);
  }

  bool get sideHasBackupRoyal => position.royalCount(position.sideToMove) >= 2;

  GameUiState copyWith({
    Position? position,
    List<int>? legalMoves,
    List<MoveLogEntry>? moveLog,
    List<int>? capturedWhite,
    List<int>? capturedBlack,
    GameOutcome? outcome,
    bool? flipped,
    int? Function()? selectedSquare,
    Map<int, TargetHighlightKind>? highlights,
    bool? kingExchangeMode,
    bool? isAiThinking,
    bool? gameOverOverlayDismissed,
    int? Function()? lastMoveFrom,
    int? Function()? lastMoveTo,
    int? Function()? animatedFrom,
    int? Function()? animatedTo,
    int? Function()? animatedPiece,
    int? animationKey,
    String? Function()? noticeText,
    int? noticeSeq,
  }) {
    return GameUiState(
      config: config,
      position: position ?? this.position,
      legalMoves: legalMoves ?? this.legalMoves,
      moveLog: moveLog ?? this.moveLog,
      capturedWhite: capturedWhite ?? this.capturedWhite,
      capturedBlack: capturedBlack ?? this.capturedBlack,
      outcome: outcome ?? this.outcome,
      flipped: flipped ?? this.flipped,
      selectedSquare: selectedSquare != null
          ? selectedSquare()
          : this.selectedSquare,
      highlights: highlights ?? this.highlights,
      kingExchangeMode: kingExchangeMode ?? this.kingExchangeMode,
      isAiThinking: isAiThinking ?? this.isAiThinking,
      gameOverOverlayDismissed:
          gameOverOverlayDismissed ?? this.gameOverOverlayDismissed,
      lastMoveFrom: lastMoveFrom != null ? lastMoveFrom() : this.lastMoveFrom,
      lastMoveTo: lastMoveTo != null ? lastMoveTo() : this.lastMoveTo,
      animatedFrom: animatedFrom != null ? animatedFrom() : this.animatedFrom,
      animatedTo: animatedTo != null ? animatedTo() : this.animatedTo,
      animatedPiece: animatedPiece != null
          ? animatedPiece()
          : this.animatedPiece,
      animationKey: animationKey ?? this.animationKey,
      noticeText: noticeText != null ? noticeText() : this.noticeText,
      noticeSeq: noticeSeq ?? this.noticeSeq,
    );
  }
}

/// Action the UI must confirm (bottom sheet / dialog) before committing a move.
sealed class PendingMovePrompt {
  const PendingMovePrompt();
}

final class CitadelPrompt extends PendingMovePrompt {
  const CitadelPrompt({required this.drawMove, required this.swapMoves});

  final int drawMove;
  final List<({int move, int partnerSq, int partnerPiece})> swapMoves;
}

final class OwnPieceRemovalPrompt extends PendingMovePrompt {
  const OwnPieceRemovalPrompt({
    required this.move,
    required this.isSecondArrival,
    required this.removedSq,
    required this.removedPiece,
  });

  final int move;
  final bool isSecondArrival;
  final int removedSq;
  final int removedPiece;
}

final class KingExchangePrompt extends PendingMovePrompt {
  const KingExchangePrompt({
    required this.move,
    required this.partnerSq,
    required this.partnerPiece,
  });

  final int move;
  final int partnerSq;
  final int partnerPiece;
}

/// Active game session provider.
final activeGameConfigProvider =
    NotifierProvider<ActiveGameConfigNotifier, GameSessionConfig?>(
      ActiveGameConfigNotifier.new,
    );

class ActiveGameConfigNotifier extends Notifier<GameSessionConfig?> {
  @override
  GameSessionConfig? build() => null;

  void setConfig(GameSessionConfig config) {
    state = config;
  }
}

/// Main game state controller powering [GameScreen].
final gameControllerProvider =
    NotifierProvider.autoDispose<GameController, GameUiState>(
      GameController.new,
    );

class GameController extends Notifier<GameUiState> {
  AiRunner? _aiRunner;
  int _aiRequestSeq = 0;
  bool _statsRecorded = false;
  bool _disposed = false;

  final Map<String, int> _repetitionCounts = <String, int>{};

  @override
  GameUiState build() {
    _disposed = false;
    _statsRecorded = false;
    _aiRequestSeq = 0;
    _repetitionCounts.clear();

    final cfg =
        ref.watch(activeGameConfigProvider) ??
        const GameSessionConfig(mode: GameMode.twoPlayer);

    ref.onDispose(() {
      _disposed = true;
      _aiRequestSeq++;
      final runner = _aiRunner;
      _aiRunner = null;
      if (runner != null) {
        unawaited(runner.dispose());
      }
    });

    final pos = Position.fromTfen(
      cfg.initialTfen,
      allowKingExchange: cfg.allowKingExchange,
    );
    _repetitionCounts[pos.zobristHex] = 1;

    final log = <MoveLogEntry>[];
    final capWhite = <int>[];
    final capBlack = <int>[];
    int? lastFrom;
    int? lastTo;

    for (final spec in cfg.initialMoves) {
      final m = pos.parseCoordinateMove(spec);
      if (m == null) break;
      final entry = _applyMoveAndRecord(pos, m, log.length);
      log.add(entry);
      for (final p in entry.removedPieces) {
        if (Piece.isWhite(p)) {
          capWhite.add(p);
        } else {
          capBlack.add(p);
        }
      }
      lastFrom = Move.from(m);
      lastTo = Move.type(m) == MoveType.secondArrivalTeleport
          ? Move.aux(m)
          : Move.to(m);
      _repetitionCounts[entry.zobristHexAfter] =
          (_repetitionCounts[entry.zobristHexAfter] ?? 0) + 1;
    }

    final settings = ref.read(settingsProvider);
    final outcome = pos.evaluateOutcome(
      modernDrawRules: settings.modernDrawRules,
      repetitionCounts: _repetitionCounts,
    );
    final legal = outcome.isGameOver ? const <int>[] : pos.generateLegalMoves();

    final initialFlipped = cfg.mode == GameMode.vsAi
        ? cfg.humanColor == PieceColor.black
        : (cfg.autoFlipTwoPlayer && pos.sideToMove == PieceColor.black);

    final initialState = GameUiState(
      config: cfg,
      position: pos,
      legalMoves: legal,
      moveLog: log,
      capturedWhite: capWhite,
      capturedBlack: capBlack,
      outcome: outcome,
      flipped: initialFlipped,
      selectedSquare: null,
      highlights: const <int, TargetHighlightKind>{},
      kingExchangeMode: false,
      isAiThinking: false,
      gameOverOverlayDismissed: false,
      lastMoveFrom: lastFrom,
      lastMoveTo: lastTo,
      animatedFrom: null,
      animatedTo: null,
      animatedPiece: null,
      animationKey: 0,
    );

    // Trigger AI move if it is already AI's turn at start/resume.
    if (!outcome.isGameOver &&
        cfg.mode == GameMode.vsAi &&
        pos.sideToMove != cfg.humanColor) {
      Future<void>.microtask(_triggerAiTurn);
    }

    return initialState;
  }

  AiRunner _ensureAiRunner() {
    return _aiRunner ??= ref.read(aiRunnerFactoryProvider)();
  }

  MoveLogEntry _applyMoveAndRecord(Position pos, int move, int ply) {
    final side = pos.sideToMove;
    final notation = pos.formatMoveTr(move);
    final coordSpec = Move.toCoordinateString(move);
    final removed = <int>[];

    final type = Move.type(move);
    final toSq = Move.to(move);
    if (type == MoveType.normal || type == MoveType.placement) {
      final t = pos.board[toSq];
      if (t != Piece.empty) removed.add(t);
    } else if (type == MoveType.secondArrivalTeleport) {
      final t = pos.board[toSq];
      if (t != Piece.empty) removed.add(t);
      final h = pos.board[Move.aux(move)];
      if (h != Piece.empty) removed.add(h);
    }

    pos.makeMove(move);
    return MoveLogEntry(
      ply: ply,
      side: side,
      move: move,
      coordSpec: coordSpec,
      notationTr: notation,
      removedPieces: removed,
      zobristHexAfter: pos.zobristHex,
    );
  }

  /// Handles tapping square [sq]. Returns a [PendingMovePrompt] if the move
  /// requires an explicit user confirmation sheet/dialog.
  PendingMovePrompt? handleSquareTap(int sq) {
    if (!state.isHumanTurn) return null;

    if (state.kingExchangeMode) {
      final exMove = _findKingExchangeTo(sq);
      if (exMove != null) {
        return KingExchangePrompt(
          move: exMove,
          partnerSq: sq,
          partnerPiece: state.position.board[sq],
        );
      }
      // Tapping elsewhere exits King Exchange mode.
      state = state.copyWith(
        kingExchangeMode: false,
        selectedSquare: () => null,
        highlights: const <int, TargetHighlightKind>{},
      );
      return null;
    }

    final selected = state.selectedSquare;
    if (selected != null) {
      final promptOrNull = _tryResolveMove(selected, sq);
      if (promptOrNull != null) return promptOrNull;
      if (selected == sq) {
        _clearSelection();
        return null;
      }
    }

    // Try selecting a piece belonging to sideToMove that has legal moves.
    final piece = state.position.board[sq];
    if (piece != Piece.empty &&
        Piece.color(piece) == state.position.sideToMove) {
      _selectSquare(sq);
      return null;
    }

    _clearSelection();
    return null;
  }

  /// Handles 1x drag-and-drop direct move from [fromSq] to [toSq].
  PendingMovePrompt? handleDirectMove(int fromSq, int toSq) {
    if (!state.isHumanTurn) return null;
    return _tryResolveMove(fromSq, toSq);
  }

  /// Enters or exits King Exchange partner selection mode.
  void toggleKingExchangeMode() {
    if (!state.canKingExchange) return;
    if (state.kingExchangeMode) {
      _clearSelection();
      return;
    }
    final royalSq = state.position.soleRoyalSquare(state.position.sideToMove);
    final highlights = <int, TargetHighlightKind>{};
    for (final m in state.legalMoves) {
      if (Move.type(m) == MoveType.kingExchange) {
        highlights[Move.to(m)] = TargetHighlightKind.kingExchangePartner;
      }
    }
    state = state.copyWith(
      kingExchangeMode: true,
      selectedSquare: () => royalSq >= 0 ? royalSq : null,
      highlights: highlights,
    );
  }

  void _selectSquare(int sq) {
    final highlights = <int, TargetHighlightKind>{};
    for (final m in state.legalMoves) {
      if (Move.from(m) != sq) continue;
      final t = Move.type(m);
      if (t == MoveType.kingExchange) continue; // Handled via dedicated button.
      final dst = Move.to(m);
      if (t == MoveType.placement) {
        highlights[dst] = TargetHighlightKind.placement;
      } else if (t == MoveType.citadelDraw || t == MoveType.citadelSwap) {
        highlights[dst] = TargetHighlightKind.citadel;
      } else if (state.position.board[dst] != Piece.empty) {
        highlights[dst] = TargetHighlightKind.capture;
      } else {
        highlights[dst] = TargetHighlightKind.quiet;
      }
    }

    if (highlights.isEmpty) {
      _clearSelection();
      return;
    }

    state = state.copyWith(
      kingExchangeMode: false,
      selectedSquare: () => sq,
      highlights: highlights,
    );
  }

  void _clearSelection() {
    if (state.selectedSquare == null &&
        state.highlights.isEmpty &&
        !state.kingExchangeMode) {
      return;
    }
    state = state.copyWith(
      kingExchangeMode: false,
      selectedSquare: () => null,
      highlights: const <int, TargetHighlightKind>{},
    );
  }

  int? _findKingExchangeTo(int partnerSq) {
    for (final m in state.legalMoves) {
      if (Move.type(m) == MoveType.kingExchange && Move.to(m) == partnerSq) {
        return m;
      }
    }
    return null;
  }

  /// Checks if `(fromSq -> toSq)` matches one or more legal moves.
  /// - If citadel entry: returns [CitadelPrompt] (never ends game on accidental tap).
  /// - If placement / 2nd arrival removes own piece: returns [OwnPieceRemovalPrompt].
  /// - Otherwise executes the move immediately and returns `null`.
  PendingMovePrompt? _tryResolveMove(int fromSq, int toSq) {
    final matching = <int>[];
    for (final m in state.legalMoves) {
      if (Move.from(m) == fromSq &&
          Move.to(m) == toSq &&
          Move.type(m) != MoveType.kingExchange) {
        matching.add(m);
      }
    }
    if (matching.isEmpty) return null;

    // 1. Opponent citadel entry (draw and optional swap choices).
    final drawMove = matching.cast<int?>().firstWhere(
      (m) => m != null && Move.type(m) == MoveType.citadelDraw,
      orElse: () => null,
    );
    if (drawMove != null) {
      final swaps = <({int move, int partnerSq, int partnerPiece})>[];
      for (final m in matching) {
        if (Move.type(m) == MoveType.citadelSwap) {
          final pSq = Move.aux(m);
          swaps.add((
            move: m,
            partnerSq: pSq,
            partnerPiece: state.position.board[pSq],
          ));
        }
      }
      return CitadelPrompt(drawMove: drawMove, swapMoves: swaps);
    }

    final move = matching.first;
    final us = state.position.sideToMove;

    // 2. Waiting pawn placement onto own piece -> explicit confirmation.
    if (Move.type(move) == MoveType.placement) {
      final occ = state.position.board[toSq];
      if (occ != Piece.empty && Piece.color(occ) == us) {
        return OwnPieceRemovalPrompt(
          move: move,
          isSecondArrival: false,
          removedSq: toSq,
          removedPiece: occ,
        );
      }
    }

    // 3. Pawn of Pawns 2nd arrival when f3/f8 holds own piece -> explicit confirmation.
    if (Move.type(move) == MoveType.secondArrivalTeleport) {
      final homeSq = Move.aux(move);
      final occ = state.position.board[homeSq];
      if (occ != Piece.empty && Piece.color(occ) == us) {
        return OwnPieceRemovalPrompt(
          move: move,
          isSecondArrival: true,
          removedSq: homeSq,
          removedPiece: occ,
        );
      }
    }

    commitMove(move);
    return null;
  }

  /// Commits a verified legal [move], updates autosave/audio/haptics, and
  /// schedules the AI reply when playing vs AI.
  void commitMove(int move) {
    if (state.outcome.isGameOver) return;
    if (!state.legalMoves.contains(move)) return;

    final pos = state.position.clone();
    final moverPiece = pos.board[Move.from(move)];
    final entry = _applyMoveAndRecord(pos, move, state.moveLog.length);

    _repetitionCounts[entry.zobristHexAfter] =
        (_repetitionCounts[entry.zobristHexAfter] ?? 0) + 1;

    final newLog = <MoveLogEntry>[...state.moveLog, entry];
    final capWhite = List<int>.of(state.capturedWhite);
    final capBlack = List<int>.of(state.capturedBlack);
    String? royalNotice;

    for (final p in entry.removedPieces) {
      if (Piece.isWhite(p)) {
        capWhite.add(p);
      } else {
        capBlack.add(p);
      }
      if (Piece.isRoyal(p)) {
        final remaining = pos.royalCount(Piece.color(p));
        royalNotice = StringsTr.royalCapturedNotice(
          StringsTr.pieceName(Piece.kind(p)),
          remaining,
        );
      }
    }

    final settings = ref.read(settingsProvider);
    final outcome = pos.evaluateOutcome(
      modernDrawRules: settings.modernDrawRules,
      repetitionCounts: _repetitionCounts,
    );
    final nextLegal = outcome.isGameOver
        ? const <int>[]
        : pos.generateLegalMoves();

    final animFrom = Move.from(move);
    final animTo = Move.type(move) == MoveType.secondArrivalTeleport
        ? Move.aux(move)
        : Move.to(move);

    final nextFlipped =
        state.config.mode == GameMode.twoPlayer &&
            state.config.autoFlipTwoPlayer
        ? pos.sideToMove == PieceColor.black
        : state.flipped;

    state = state.copyWith(
      position: pos,
      legalMoves: nextLegal,
      moveLog: newLog,
      capturedWhite: capWhite,
      capturedBlack: capBlack,
      outcome: outcome,
      flipped: nextFlipped,
      selectedSquare: () => null,
      highlights: const <int, TargetHighlightKind>{},
      kingExchangeMode: false,
      isAiThinking: false,
      gameOverOverlayDismissed: false,
      lastMoveFrom: () => animFrom,
      lastMoveTo: () => animTo,
      animatedFrom: () => animFrom,
      animatedTo: () => animTo,
      animatedPiece: () => moverPiece,
      animationKey: state.animationKey + 1,
      noticeText: royalNotice != null ? () => royalNotice : null,
      noticeSeq: royalNotice != null ? state.noticeSeq + 1 : state.noticeSeq,
    );

    // Sound & haptic feedback.
    final SoundEvent soundEvent;
    if (outcome.isGameOver) {
      soundEvent = SoundEvent.gameOver;
    } else if (pos.isInCheck(pos.sideToMove)) {
      soundEvent = SoundEvent.check;
    } else if (entry.removedPieces.isNotEmpty) {
      soundEvent = SoundEvent.capture;
    } else {
      soundEvent = SoundEvent.move;
    }
    unawaited(
      ref
          .read(feedbackServiceProvider)
          .play(
            soundEvent,
            soundEnabled: settings.soundEnabled,
            hapticsEnabled: settings.hapticsEnabled,
          ),
    );

    // Autosave or record final stats.
    if (outcome.isGameOver) {
      _handleGameOverPersistence(outcome);
    } else {
      _autosaveCurrentGame();
      if (state.config.mode == GameMode.vsAi &&
          pos.sideToMove != state.config.humanColor) {
        unawaited(_triggerAiTurn());
      }
    }
  }

  void _autosaveCurrentGame() {
    if (state.config.isDevSandbox) return;
    final saved = SavedGame(
      mode: state.config.mode,
      aiDifficulty: state.config.aiDifficulty,
      humanColor: state.config.humanColor,
      allowKingExchange: state.config.allowKingExchange,
      autoFlipTwoPlayer: state.config.autoFlipTwoPlayer,
      initialTfen: state.config.initialTfen,
      moves: state.moveLog.map((e) => e.coordSpec).toList(growable: false),
    );
    unawaited(ref.read(savedGameProvider.notifier).save(saved));
  }

  void _handleGameOverPersistence(GameOutcome outcome) {
    if (!state.config.isDevSandbox) {
      unawaited(ref.read(savedGameProvider.notifier).clear());
    }
    if (state.config.mode == GameMode.vsAi &&
        !state.config.isDevSandbox &&
        !_statsRecorded) {
      _statsRecorded = true;
      int statOutcome = 0;
      if (outcome.status == GameStatus.whiteWins) {
        statOutcome = state.config.humanColor == PieceColor.white ? 1 : -1;
      } else if (outcome.status == GameStatus.blackWins) {
        statOutcome = state.config.humanColor == PieceColor.black ? 1 : -1;
      }
      unawaited(
        ref
            .read(statsProvider.notifier)
            .record(state.config.aiDifficulty, outcome: statOutcome),
      );
    }
  }

  Future<void> _triggerAiTurn() async {
    if (_disposed || state.outcome.isGameOver) return;
    if (state.config.mode != GameMode.vsAi) return;
    if (state.position.sideToMove == state.config.humanColor) return;

    final reqId = ++_aiRequestSeq;
    state = state.copyWith(isAiThinking: true);

    final runner = _ensureAiRunner();
    final settings = ref.read(settingsProvider);
    final minDelay = ref.read(aiMinDelayProvider);
    final sw = Stopwatch()..start();

    final historyKeys = <String>[
      Position.fromTfen(
        state.config.initialTfen,
        allowKingExchange: state.config.allowKingExchange,
      ).zobristHex,
      for (final e in state.moveLog) e.zobristHexAfter,
    ];

    final response = await runner.computeMove(
      AiRequest(
        requestId: reqId,
        tfen: state.position.toTfen(),
        difficulty: state.config.aiDifficulty,
        allowKingExchange: state.config.allowKingExchange,
        modernDrawRules: settings.modernDrawRules,
        historyKeys: historyKeys,
      ),
    );

    if (_disposed || reqId != _aiRequestSeq || response == null) {
      return;
    }

    // Enforce minimum 500 ms display latency so the player perceives AI's move.
    final remaining = minDelay - sw.elapsed;
    if (remaining > Duration.zero) {
      await Future<void>.delayed(remaining);
    }
    if (_disposed || reqId != _aiRequestSeq) return;

    if (response.bestMove != Move.none &&
        state.legalMoves.contains(response.bestMove)) {
      commitMove(response.bestMove);
    } else if (state.legalMoves.isNotEmpty) {
      commitMove(state.legalMoves.first);
    } else {
      state = state.copyWith(isAiThinking: false);
    }
  }

  /// Undoes 1 ply (two-player) or back to the human's last turn (vs AI),
  /// including while AI is actively thinking.
  Future<void> undo() async {
    if (!state.canUndo) return;

    // Immediately abort any running AI computation & respawn clean worker.
    _aiRequestSeq++;
    if (_aiRunner != null) {
      await _aiRunner!.cancelAndReset();
    }
    if (_disposed) return;

    int pliesToRevert;
    if (state.config.mode == GameMode.twoPlayer) {
      pliesToRevert = 1;
    } else {
      // If currently AI's turn (AI thinking), undo 1 ply (human's last move).
      // If currently human's turn, undo 2 plies (AI's reply + human's move).
      if (state.position.sideToMove != state.config.humanColor) {
        pliesToRevert = 1;
      } else {
        pliesToRevert = state.moveLog.length >= 2 ? 2 : 1;
      }
    }

    final remainingCount = (state.moveLog.length - pliesToRevert).clamp(
      0,
      state.moveLog.length,
    );
    final keptSpecs = state.moveLog
        .take(remainingCount)
        .map((e) => e.coordSpec)
        .toList(growable: false);

    // Replay cleanly from initialTfen so board, rights, Zobrist, repetition
    // counts, and captured pieces stay 100% consistent.
    final pos = Position.fromTfen(
      state.config.initialTfen,
      allowKingExchange: state.config.allowKingExchange,
    );
    _repetitionCounts
      ..clear()
      ..[pos.zobristHex] = 1;

    final newLog = <MoveLogEntry>[];
    final capWhite = <int>[];
    final capBlack = <int>[];
    int? lastFrom;
    int? lastTo;

    for (final spec in keptSpecs) {
      final m = pos.parseCoordinateMove(spec);
      if (m == null) break;
      final entry = _applyMoveAndRecord(pos, m, newLog.length);
      newLog.add(entry);
      for (final p in entry.removedPieces) {
        if (Piece.isWhite(p)) {
          capWhite.add(p);
        } else {
          capBlack.add(p);
        }
      }
      lastFrom = Move.from(m);
      lastTo = Move.type(m) == MoveType.secondArrivalTeleport
          ? Move.aux(m)
          : Move.to(m);
      _repetitionCounts[entry.zobristHexAfter] =
          (_repetitionCounts[entry.zobristHexAfter] ?? 0) + 1;
    }

    final settings = ref.read(settingsProvider);
    final outcome = pos.evaluateOutcome(
      modernDrawRules: settings.modernDrawRules,
      repetitionCounts: _repetitionCounts,
    );
    final legal = outcome.isGameOver ? const <int>[] : pos.generateLegalMoves();
    final nextFlipped =
        state.config.mode == GameMode.twoPlayer &&
            state.config.autoFlipTwoPlayer
        ? pos.sideToMove == PieceColor.black
        : state.flipped;

    state = state.copyWith(
      position: pos,
      legalMoves: legal,
      moveLog: newLog,
      capturedWhite: capWhite,
      capturedBlack: capBlack,
      outcome: outcome,
      flipped: nextFlipped,
      selectedSquare: () => null,
      highlights: const <int, TargetHighlightKind>{},
      kingExchangeMode: false,
      isAiThinking: false,
      lastMoveFrom: () => lastFrom,
      lastMoveTo: () => lastTo,
      animatedFrom: () => null,
      animatedTo: () => null,
      animatedPiece: () => null,
    );

    _autosaveCurrentGame();
  }

  void toggleFlip() {
    state = state.copyWith(flipped: !state.flipped);
  }

  void dismissGameOverOverlay() {
    state = state.copyWith(gameOverOverlayDismissed: true);
  }

  void showGameOverOverlay() {
    state = state.copyWith(gameOverOverlayDismissed: false);
  }

  Future<void> resign() async {
    if (state.outcome.isGameOver) return;
    _aiRequestSeq++;
    if (_aiRunner != null) {
      await _aiRunner!.cancelAndReset();
    }
    if (_disposed) return;

    final resigningColor = state.config.mode == GameMode.vsAi
        ? state.config.humanColor
        : state.position.sideToMove;
    final winnerStatus = resigningColor == PieceColor.white
        ? GameStatus.blackWins
        : GameStatus.whiteWins;
    final outcome = GameOutcome(winnerStatus, GameEndReason.resignation);

    state = state.copyWith(
      outcome: outcome,
      legalMoves: const <int>[],
      selectedSquare: () => null,
      highlights: const <int, TargetHighlightKind>{},
      kingExchangeMode: false,
      isAiThinking: false,
      gameOverOverlayDismissed: false,
    );

    final settings = ref.read(settingsProvider);
    unawaited(
      ref
          .read(feedbackServiceProvider)
          .play(
            SoundEvent.gameOver,
            soundEnabled: settings.soundEnabled,
            hapticsEnabled: settings.hapticsEnabled,
          ),
    );
    _handleGameOverPersistence(outcome);
  }

  /// Accepts a draw by mutual agreement (two-player or AI accepted).
  Future<void> agreeDraw() async {
    if (state.outcome.isGameOver) return;
    _aiRequestSeq++;
    if (_aiRunner != null) {
      await _aiRunner!.cancelAndReset();
    }
    if (_disposed) return;

    const outcome = GameOutcome(GameStatus.draw, GameEndReason.agreement);
    state = state.copyWith(
      outcome: outcome,
      legalMoves: const <int>[],
      selectedSquare: () => null,
      highlights: const <int, TargetHighlightKind>{},
      kingExchangeMode: false,
      isAiThinking: false,
      gameOverOverlayDismissed: false,
    );

    final settings = ref.read(settingsProvider);
    unawaited(
      ref
          .read(feedbackServiceProvider)
          .play(
            SoundEvent.gameOver,
            soundEnabled: settings.soundEnabled,
            hapticsEnabled: settings.hapticsEnabled,
          ),
    );
    _handleGameOverPersistence(outcome);
  }

  /// Offers draw to the AI. Returns `true` if AI accepts (eval <= 0).
  Future<bool> offerDrawToAi() async {
    if (state.outcome.isGameOver || state.config.mode != GameMode.vsAi) {
      return false;
    }
    final aiColor = PieceColor.opponent(state.config.humanColor);
    // Evaluate from AI's perspective even if it is currently the human's turn.
    final evalPos = state.position.clone();
    final historyKeys = <String>[
      for (final e in state.moveLog) e.zobristHexAfter,
    ];
    final runner = _ensureAiRunner();

    bool accept;
    if (evalPos.sideToMove == aiColor) {
      accept = await runner.evaluateDrawOffer(
        tfen: evalPos.toTfen(),
        allowKingExchange: state.config.allowKingExchange,
        historyKeys: historyKeys,
      );
    } else {
      // Static + 1-ply negation: evaluate from sideToMove (human); AI's score
      // is the negative of human's score, so AI <= 0 iff human >= 0.
      final humanScore = SearchEngine(ttPowerOfTwo: 14)
          .search(
            evalPos,
            SearchOptions(
              difficulty: AiDifficulty.medium,
              maxDepth: 2,
              timeLimitMs: 250,
              historyKeys: historyKeys.toSet(),
            ),
          )
          .score;
      final aiScore = -humanScore;
      accept = aiScore <= 0;
    }

    if (_disposed) return false;
    if (accept) {
      await agreeDraw();
      return true;
    }

    state = state.copyWith(
      noticeText: () => StringsTr.drawOfferDeclined,
      noticeSeq: state.noticeSeq + 1,
    );
    return false;
  }

  /// Cancels any active isolate search when leaving the screen cleanly.
  Future<void> suspendOnExit() async {
    _aiRequestSeq++;
    if (_aiRunner != null) {
      await _aiRunner!.cancelAndReset();
    }
  }
}
