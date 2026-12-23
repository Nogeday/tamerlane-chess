# Progress

## Current Phase
- Phase 5: Web preview build and live browser integration verification — starting next.

## Completed Phases
- Phase 0: Environment setup complete — Temurin JDK 17.0.21.1, Flutter 3.50.4 (Dart 3.14.4), Android SDK 36 (`platform-tools`, `platforms;android-36`, `build-tools;36.0.0`, `ndk;28.2.13676358`).
- Phase 1: Project skeleton complete — package identity, Gradle heap `-Xmx4G`, offline manifest (`INTERNET` removed), Riverpod/shared_preferences/audioplayers/flutter_launcher_icons, bundled fonts & WAV audio, docs & forbidden-import test.
- Phase 2: Pure Dart Tamerlane Chess rules engine (`lib/engine/`) complete — R01-R31, H01-H08, 3.5 movement, 3.6 symmetry, 200-game fuzzing, `perft(5) = 9709736` (1.24 s).
- Phase 3: AI engine (`lib/ai/`) complete — Negamax + alpha-beta + ID + Q-search + Zobrist TT + Tamerlane eval, `IsolateAiRunner` & `WebAiRunner`, `build/arena` Hard vs Easy: **20.0 / 20**.
- Phase 4: Data layer (`lib/data/`), custom-painted 12 pieces + 11 scaled pawns + 8-pointed Seljuk star, 12.4-unit interactive board (`InteractiveViewer` 1x–2.5x, 0.75-square snap, 1x drag-drop, <=200 ms animation), all 5 screens + engine-driven piece info sheet + DEV_TOOLS `/#/dev?tfen=` route, 108/108 tests passing (including 1.3x text-scale overflow checks), 26 PNGs generated in `docs/screens/` and visually audited & refined (stroke-under-fill for crisp Black Picket/War Engine at 29 dp, unified pawn pedestals, matched tile heights, MaterialIcons font loaded).

## Next Steps
1. Phase 5: Build web preview (`--no-web-resources-cdn --dart-define=DEV_TOOLS=true`), serve locally, and play/verify all acceptance scenarios in live browser with screenshots saved under `docs/screens/` (20+ moves vs Easy, R05 citadel panel & swap, R16 placement & own-piece confirmation, R21 King Exchange, R14 citadel draw, R25 & R26 game over panels, reload persistence, Undo during AI thinking).
2. Phase 6: Adaptive launcher icons generated from piece painter code, release keystore & APK build, `aapt2`/`apksigner` checks, `README.md`, GitHub Release.

## Known Issues
- None.
