import 'dart:convert';

import '../ai/ai.dart';

final class DifficultyStats {
  const DifficultyStats({this.wins = 0, this.losses = 0, this.draws = 0});

  final int wins;
  final int losses;
  final int draws;

  int get total => wins + losses + draws;

  DifficultyStats addWin() =>
      DifficultyStats(wins: wins + 1, losses: losses, draws: draws);

  DifficultyStats addLoss() =>
      DifficultyStats(wins: wins, losses: losses + 1, draws: draws);

  DifficultyStats addDraw() =>
      DifficultyStats(wins: wins, losses: losses, draws: draws + 1);

  Map<String, int> toJson() => <String, int>{
    'wins': wins,
    'losses': losses,
    'draws': draws,
  };

  static DifficultyStats fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return const DifficultyStats();
    return DifficultyStats(
      wins: (raw['wins'] as int?) ?? 0,
      losses: (raw['losses'] as int?) ?? 0,
      draws: (raw['draws'] as int?) ?? 0,
    );
  }
}

/// Win / loss / draw statistics per AI difficulty, stored as versioned JSON.
final class GameStats {
  const GameStats({
    this.easy = const DifficultyStats(),
    this.medium = const DifficultyStats(),
    this.hard = const DifficultyStats(),
  });

  static const int currentVersion = 1;

  final DifficultyStats easy;
  final DifficultyStats medium;
  final DifficultyStats hard;

  DifficultyStats forDifficulty(AiDifficulty difficulty) {
    switch (difficulty) {
      case AiDifficulty.easy:
        return easy;
      case AiDifficulty.medium:
        return medium;
      case AiDifficulty.hard:
        return hard;
    }
  }

  GameStats recordResult(AiDifficulty difficulty, {required int outcome}) {
    // outcome: +1 win, -1 loss, 0 draw
    DifficultyStats update(DifficultyStats s) {
      if (outcome > 0) return s.addWin();
      if (outcome < 0) return s.addLoss();
      return s.addDraw();
    }

    switch (difficulty) {
      case AiDifficulty.easy:
        return GameStats(easy: update(easy), medium: medium, hard: hard);
      case AiDifficulty.medium:
        return GameStats(easy: easy, medium: update(medium), hard: hard);
      case AiDifficulty.hard:
        return GameStats(easy: easy, medium: medium, hard: update(hard));
    }
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'version': currentVersion,
    'easy': easy.toJson(),
    'medium': medium.toJson(),
    'hard': hard.toJson(),
  };

  String encode() => jsonEncode(toJson());

  static GameStats decode(String? raw) {
    if (raw == null || raw.isEmpty) return const GameStats();
    try {
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return const GameStats();
      final version = map['version'];
      if (version is! int || version > currentVersion) {
        return const GameStats();
      }
      return GameStats(
        easy: DifficultyStats.fromJson(map['easy']),
        medium: DifficultyStats.fromJson(map['medium']),
        hard: DifficultyStats.fromJson(map['hard']),
      );
    } catch (_) {
      return const GameStats();
    }
  }
}
