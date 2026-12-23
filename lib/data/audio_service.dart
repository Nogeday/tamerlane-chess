import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

enum SoundEvent { move, capture, check, gameOver }

/// Offline audio (bundled WAV assets) and haptic feedback controller.
class FeedbackService {
  FeedbackService({bool enabled = true}) : _supported = enabled;

  final bool _supported;
  AudioPlayer? _player;

  Future<void> play(
    SoundEvent event, {
    required bool soundEnabled,
    required bool hapticsEnabled,
  }) async {
    if (hapticsEnabled) {
      try {
        switch (event) {
          case SoundEvent.move:
            await HapticFeedback.lightImpact();
            break;
          case SoundEvent.capture:
          case SoundEvent.check:
          case SoundEvent.gameOver:
            await HapticFeedback.mediumImpact();
            break;
        }
      } catch (_) {
        // Ignore on platforms without haptics.
      }
    }

    if (!soundEnabled || !_supported) return;

    final asset = switch (event) {
      SoundEvent.move => 'audio/move.wav',
      SoundEvent.capture => 'audio/capture.wav',
      SoundEvent.check => 'audio/check.wav',
      SoundEvent.gameOver => 'audio/game_over.wav',
    };

    try {
      _player ??= AudioPlayer();
      await _player!.stop();
      await _player!.play(AssetSource(asset));
    } catch (_) {
      // Gracefully ignore audio errors in headless/test environments.
    }
  }

  Future<void> dispose() async {
    try {
      await _player?.dispose();
    } catch (_) {
      // Ignore disposal errors.
    }
    _player = null;
  }
}
