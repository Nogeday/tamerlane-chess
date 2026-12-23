import 'dart:convert';

import '../ai/ai.dart';
import '../engine/engine.dart';

enum GameMode { vsAi, twoPlayer }

/// Persisted game record: starting TFEN + canonical move list + match settings.
///
/// Always validated on load by replaying every move through [Position].
final class SavedGame {
  const SavedGame({
    required this.mode,
    required this.aiDifficulty,
    required this.humanColor,
    required this.allowKingExchange,
    required this.autoFlipTwoPlayer,
    required this.initialTfen,
    required this.moves,
  });

  static const int currentVersion = 1;

  final GameMode mode;
  final AiDifficulty aiDifficulty;
  final int humanColor; // 0 = white, 1 = black (relevant for vsAi)
  final bool allowKingExchange;
  final bool autoFlipTwoPlayer;
  final String initialTfen;
  final List<String> moves;

  Map<String, Object?> toJson() => <String, Object?>{
    'version': currentVersion,
    'mode': mode.name,
    'aiDifficulty': aiDifficulty.name,
    'humanColor': humanColor,
    'allowKingExchange': allowKingExchange,
    'autoFlipTwoPlayer': autoFlipTwoPlayer,
    'initialTfen': initialTfen,
    'moves': moves,
  };

  String encode() => jsonEncode(toJson());

  /// Decodes AND replays every move through the rules engine.
  /// Returns `null` if the JSON or any move is corrupt or illegal.
  static SavedGame? decodeAndVerify(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return null;
      final version = map['version'];
      if (version is! int || version > currentVersion) return null;

      final modeName = map['mode'] as String?;
      final mode = GameMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => throw const FormatException('Invalid mode'),
      );

      final diffName = map['aiDifficulty'] as String?;
      final difficulty = AiDifficulty.values.firstWhere(
        (d) => d.name == diffName,
        orElse: () => AiDifficulty.medium,
      );

      final humanColor = map['humanColor'] as int? ?? PieceColor.white;
      if (humanColor != PieceColor.white && humanColor != PieceColor.black) {
        return null;
      }

      final allowKingExchange = map['allowKingExchange'] as bool? ?? true;
      final autoFlipTwoPlayer = map['autoFlipTwoPlayer'] as bool? ?? false;
      final initialTfen = map['initialTfen'] as String?;
      if (initialTfen == null || initialTfen.isEmpty) return null;

      final rawMoves = map['moves'];
      if (rawMoves is! List) return null;
      final moves = rawMoves.map((e) => e.toString()).toList(growable: false);

      // Replay through rules engine to verify complete legality.
      final pos = Position.fromTfen(
        initialTfen,
        allowKingExchange: allowKingExchange,
      );
      for (final spec in moves) {
        final m = pos.parseCoordinateMove(spec);
        if (m == null) return null;
        pos.makeMove(m);
      }

      return SavedGame(
        mode: mode,
        aiDifficulty: difficulty,
        humanColor: humanColor,
        allowKingExchange: allowKingExchange,
        autoFlipTwoPlayer: autoFlipTwoPlayer,
        initialTfen: initialTfen,
        moves: moves,
      );
    } catch (_) {
      return null;
    }
  }
}
