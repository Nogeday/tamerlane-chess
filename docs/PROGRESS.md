# Progress

## Current Phase
- Phase 3: AI search engine (`lib/ai/`), isolate/web runners, and arena benchmark — starting next.

## Completed Phases
- Phase 0: Environment setup complete — Temurin JDK 17.0.21.1, Flutter 3.50.4 (Dart 3.14.4), Android SDK 36 (`platform-tools`, `platforms;android-36`, `build-tools;36.0.0`, `ndk;28.2.13676358`).
- Phase 1: Project skeleton complete — package identity, Gradle heap `-Xmx4G`, offline manifest (`INTERNET` removed), Riverpod/shared_preferences/audioplayers/flutter_launcher_icons, bundled fonts & WAV audio, docs & forbidden-import test.
- Phase 2: Pure Dart Tamerlane Chess rules engine (`lib/engine/`) complete — 95/95 tests passing including R01-R31, H01-H08, Section 3.5 piece movement, Section 3.6 180° symmetry (all R & H cases), 200-game fixed-seed fuzzing, Turkish notation, and `tool/perft.dart` (`perft(4) = 365893` in 50 ms).

## Next Steps
1. Phase 3: Implement Negamax + alpha-beta + iterative deepening + quiescence + Zobrist TT + move ordering + Tamerlane evaluation (`lib/ai/`), conditional `runner_io.dart` (long-lived isolate) & `runner_web.dart` (yielding depth <= 2), AI tests, and `tool/arena.dart`.
2. Phase 4: Implement `lib/data/` persistence/settings/stats, custom-painted pieces & board, all Turkish UI screens, screenshot generation (`docs/screens/`) & visual inspection.
3. Phase 5: Web preview integration testing across all acceptance scenarios.
4. Phase 6: Adaptive launcher icons, release keystore & APK build, `aapt2`/`apksigner` verification, `README.md`, GitHub Release.

## Known Issues
- None.
