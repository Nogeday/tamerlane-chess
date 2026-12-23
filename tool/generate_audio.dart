import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// Generates four short offline WAV sound effects into assets/audio/.
/// Run with: `dart run tool/generate_audio.dart`
void main() {
  final outDir = Directory('assets/audio');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  _writeWav('assets/audio/move.wav', _buildMoveSound());
  _writeWav('assets/audio/capture.wav', _buildCaptureSound());
  _writeWav('assets/audio/check.wav', _buildCheckSound());
  _writeWav('assets/audio/game_over.wav', _buildGameOverSound());

  stdout.writeln('Generated 4 WAV files in assets/audio/.');
}

const int _sampleRate = 44100;

List<double> _buildMoveSound() {
  // Subtle matte wooden tap (~85 ms).
  final n = (_sampleRate * 0.085).round();
  final samples = List<double>.filled(n, 0.0);
  final rng = Random(42);
  double lp = 0.0;
  for (int i = 0; i < n; i++) {
    final t = i / _sampleRate;
    final env = exp(-t * 58.0) * (1.0 - exp(-t * 900.0));
    final body =
        sin(2 * pi * (240.0 - 90.0 * t) * t) * 0.65 +
        sin(2 * pi * 510.0 * t) * 0.25 * exp(-t * 80.0);
    final rawNoise = (rng.nextDouble() * 2.0 - 1.0);
    lp = lp * 0.72 + rawNoise * 0.28;
    final click = lp * exp(-t * 140.0) * 0.35;
    samples[i] = (body + click) * env * 0.7;
  }
  return samples;
}

List<double> _buildCaptureSound() {
  // Crisper double-wood strike (~135 ms).
  final n = (_sampleRate * 0.135).round();
  final samples = List<double>.filled(n, 0.0);
  final rng = Random(137);
  double lp = 0.0;
  for (int i = 0; i < n; i++) {
    final t = i / _sampleRate;
    final env1 = exp(-t * 42.0) * (1.0 - exp(-t * 1200.0));
    final hit1 =
        (sin(2 * pi * (310.0 - 120.0 * t) * t) * 0.55 +
            sin(2 * pi * 680.0 * t) * 0.30 * exp(-t * 55.0)) *
        env1;

    final t2 = t - 0.018;
    double hit2 = 0.0;
    if (t2 > 0) {
      final env2 = exp(-t2 * 48.0) * (1.0 - exp(-t2 * 900.0));
      hit2 = sin(2 * pi * 195.0 * t2) * 0.45 * env2;
    }

    final rawNoise = (rng.nextDouble() * 2.0 - 1.0);
    lp = lp * 0.62 + rawNoise * 0.38;
    final snap = lp * exp(-t * 110.0) * 0.42;

    samples[i] = (hit1 + hit2 + snap) * 0.75;
  }
  return samples;
}

List<double> _buildCheckSound() {
  // Calm resonant two-pulse brass/bell alert (~260 ms).
  final n = (_sampleRate * 0.26).round();
  final samples = List<double>.filled(n, 0.0);
  for (int i = 0; i < n; i++) {
    final t = i / _sampleRate;
    double s = 0.0;
    // Pulse 1: A4 (440 Hz) + soft octave overtone.
    final env1 = exp(-t * 18.0) * (1.0 - exp(-t * 600.0));
    s +=
        (sin(2 * pi * 440.0 * t) * 0.55 +
            sin(2 * pi * 880.0 * t) * 0.18 * exp(-t * 28.0)) *
        env1;

    // Pulse 2 at 90 ms: E5 (659.25 Hz).
    final t2 = t - 0.09;
    if (t2 > 0) {
      final env2 = exp(-t2 * 16.0) * (1.0 - exp(-t2 * 600.0));
      s +=
          (sin(2 * pi * 659.25 * t2) * 0.55 +
              sin(2 * pi * 1318.5 * t2) * 0.15 * exp(-t2 * 26.0)) *
          env2;
    }
    samples[i] = s * 0.62;
  }
  return samples;
}

List<double> _buildGameOverSound() {
  // Dignified warm 3-note modal cadence (~680 ms): D4 -> A4 -> D5.
  final n = (_sampleRate * 0.68).round();
  final samples = List<double>.filled(n, 0.0);
  const notes = <(double, double)>[
    (0.00, 293.66), // D4
    (0.14, 440.00), // A4
    (0.28, 587.33), // D5
  ];

  for (int i = 0; i < n; i++) {
    final t = i / _sampleRate;
    double s = 0.0;
    for (final (start, freq) in notes) {
      final dt = t - start;
      if (dt > 0) {
        final env = exp(-dt * 6.5) * (1.0 - exp(-dt * 350.0));
        final tone =
            sin(2 * pi * freq * dt) * 0.50 +
            sin(2 * pi * freq * 2.0 * dt) * 0.14 * exp(-dt * 14.0) +
            sin(2 * pi * freq * 3.0 * dt) * 0.05 * exp(-dt * 22.0);
        s += tone * env;
      }
    }
    samples[i] = s * 0.48;
  }
  return samples;
}

void _writeWav(String path, List<double> samples) {
  final numSamples = samples.length;
  final dataSize = numSamples * 2;
  final fileSize = 36 + dataSize;
  final bytes = ByteData(44 + dataSize);

  void writeAscii(int offset, String s) {
    for (int i = 0; i < s.length; i++) {
      bytes.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  writeAscii(0, 'RIFF');
  bytes.setUint32(4, fileSize, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little); // PCM header size
  bytes.setUint16(20, 1, Endian.little); // PCM format
  bytes.setUint16(22, 1, Endian.little); // Mono
  bytes.setUint32(24, _sampleRate, Endian.little);
  bytes.setUint32(28, _sampleRate * 2, Endian.little); // Byte rate
  bytes.setUint16(32, 2, Endian.little); // Block align
  bytes.setUint16(34, 16, Endian.little); // Bits per sample
  writeAscii(36, 'data');
  bytes.setUint32(40, dataSize, Endian.little);

  for (int i = 0; i < numSamples; i++) {
    final clamped = samples[i].clamp(-1.0, 1.0);
    final pcm = (clamped * 32767.0).round().clamp(-32768, 32767);
    bytes.setInt16(44 + i * 2, pcm, Endian.little);
  }

  File(path).writeAsBytesSync(bytes.buffer.asUint8List());
}
