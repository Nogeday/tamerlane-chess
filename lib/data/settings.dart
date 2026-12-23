import 'dart:convert';

/// User preferences persisted as versioned JSON in SharedPreferences.
final class AppSettings {
  const AppSettings({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.checkeredBoard = true,
    this.modernDrawRules = false,
  });

  static const int currentVersion = 1;

  final bool soundEnabled;
  final bool hapticsEnabled;
  final bool checkeredBoard;
  final bool modernDrawRules;

  AppSettings copyWith({
    bool? soundEnabled,
    bool? hapticsEnabled,
    bool? checkeredBoard,
    bool? modernDrawRules,
  }) {
    return AppSettings(
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      checkeredBoard: checkeredBoard ?? this.checkeredBoard,
      modernDrawRules: modernDrawRules ?? this.modernDrawRules,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'version': currentVersion,
    'soundEnabled': soundEnabled,
    'hapticsEnabled': hapticsEnabled,
    'checkeredBoard': checkeredBoard,
    'modernDrawRules': modernDrawRules,
  };

  String encode() => jsonEncode(toJson());

  static AppSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return const AppSettings();
      final version = map['version'];
      if (version is! int || version > currentVersion) {
        return const AppSettings();
      }
      return AppSettings(
        soundEnabled: map['soundEnabled'] as bool? ?? true,
        hapticsEnabled: map['hapticsEnabled'] as bool? ?? true,
        checkeredBoard: map['checkeredBoard'] as bool? ?? true,
        modernDrawRules: map['modernDrawRules'] as bool? ?? false,
      );
    } catch (_) {
      return const AppSettings();
    }
  }
}
