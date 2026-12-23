# Progress

## Current Phase
- Phase 4: Data layer (`lib/data/`), custom-painted pieces & board, full Turkish UI (`lib/ui/`), and screenshot generation & visual audit (`docs/screens/`) — starting next.

## Completed Phases
- Phase 0: Environment setup complete — Temurin JDK 17.0.21.1, Flutter 3.50.4 (Dart 3.14.4), Android SDK 36 (`platform-tools`, `platforms;android-36`, `build-tools;36.0.0`, `ndk;28.2.13676358`).
- Phase 1: Project skeleton complete — package identity, Gradle heap `-Xmx4G`, offline manifest (`INTERNET` removed), Riverpod/shared_preferences/audioplayers/flutter_launcher_icons, bundled fonts & WAV audio, docs & forbidden-import test.
- Phase 2: Pure Dart Tamerlane Chess rules engine (`lib/engine/`) complete — 95/95 tests passing including R01-R31, H01-H08, Section 3.5 piece movement, Section 3.6 180° symmetry, 200-game fuzzing, and `tool/perft.dart` (`perft(4) = 365893` in 50 ms, `perft(5) = 9709736` in 1.24 s).
- Phase 3: AI engine (`lib/ai/`) complete — Negamax + alpha-beta + iterative deepening + quiescence + Zobrist TT + MVV-LVA/killers/history + Tamerlane evaluation (material, Giraffe/Picket openness & mobility, pawn advancement, citadel awareness, repetition penalty), long-lived `IsolateAiRunner` (`runner_io.dart`) & yielding depth-2 `WebAiRunner` (`runner_web.dart`), 101/101 tests passing, `build/arena` Hard vs Easy: **20.0 / 20 (W:20 D:0 L:0)**.

## Next Steps
1. Phase 4: Implement `lib/data/` persistence/settings/stats, audio/haptics controller, `CustomPainter` 12 piece silhouettes + 11 scaled-silhouette pawns + Seljuk 8-pointed star ornament, interactive 12.4-unit board (`InteractiveViewer` 1x–2.5x, 0.75-square snap, tap-tap & 1x drag-drop, all special move dialogs/sheets), all 5 screens + piece detail sheet (engine-driven diagram) + DEV_TOOLS `/#/dev?tfen=` route, generate and visually inspect `docs/screens/`.
2. Phase 5: Live web preview testing in browser across all acceptance scenarios.
3. Phase 6: Adaptive launcher icons generated from piece painter code, release keystore & APK build, `aapt2`/`apksigner` checks, `README.md`, GitHub Release.

## Known Issues
- None.
