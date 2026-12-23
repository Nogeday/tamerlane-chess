import 'package:shared_preferences/shared_preferences.dart';

import 'saved_game.dart';
import 'settings.dart';
import 'stats.dart';

/// SharedPreferences-backed persistence layer for settings, stats, and autosave.
final class AppStorage {
  AppStorage(this._prefs);

  static const String _settingsKey = 'tamerlane_settings_v1';
  static const String _statsKey = 'tamerlane_stats_v1';
  static const String _savedGameKey = 'tamerlane_saved_game_v1';

  final SharedPreferences _prefs;

  AppSettings loadSettings() =>
      AppSettings.decode(_prefs.getString(_settingsKey));

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_settingsKey, settings.encode());
  }

  GameStats loadStats() => GameStats.decode(_prefs.getString(_statsKey));

  Future<void> saveStats(GameStats stats) async {
    await _prefs.setString(_statsKey, stats.encode());
  }

  /// Loads and replays the autosaved game through the engine.
  /// If corrupted, silently deletes it and returns `null`.
  Future<SavedGame?> loadVerifiedGame() async {
    final raw = _prefs.getString(_savedGameKey);
    if (raw == null || raw.isEmpty) return null;
    final verified = SavedGame.decodeAndVerify(raw);
    if (verified == null) {
      await _prefs.remove(_savedGameKey);
      return null;
    }
    return verified;
  }

  Future<void> saveGame(SavedGame game) async {
    await _prefs.setString(_savedGameKey, game.encode());
  }

  Future<void> clearSavedGame() async {
    await _prefs.remove(_savedGameKey);
  }
}
