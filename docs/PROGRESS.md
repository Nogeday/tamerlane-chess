# Progress

## Current Phase
- Complete — All phases (0 through 6) and Section 8 delivery verifications completed.

## Completed Phases
- Phase 0: Environment setup — Temurin JDK 17.0.21.1, Flutter 3.50.4 (Dart 3.14.4), Android SDK 36 (`platform-tools`, `platforms;android-36`, `build-tools;36.0.0`, `ndk;28.2.13676358`).
- Phase 1: Project skeleton — `tamerlane_chess` (`io.github.nogeday.tamerlane_chess`, `1.0.0+1`), Gradle heap `-Xmx4G`, offline AndroidManifest (`INTERNET` removed), Riverpod/shared_preferences/audioplayers/flutter_launcher_icons, bundled OFL fonts & WAV audio, docs & forbidden-import test.
- Phase 2: Pure Dart Tamerlane Chess rules engine (`lib/engine/`) — R01-R31, H01-H08, 3.5 movement, 3.6 symmetry, 200-game fuzzing, `perft(5) = 9709736` (1.24 s).
- Phase 3: AI engine (`lib/ai/`) — Negamax + alpha-beta + ID + Q-search + Zobrist TT + Tamerlane eval, `IsolateAiRunner` & `WebAiRunner`, `build/arena` Hard vs Easy: **20.0 / 20 (W:20 D:0 L:0)**.
- Phase 4: Full UI, custom-painted 12 pieces + 11 scaled pawns + Seljuk star, 12.4-unit interactive board, engine-driven piece card, rules & sandbox, persistence/stats, 26 golden screenshots visually audited & refined.
- Phase 5: Live Web (`DEV_TOOLS=true`) E2E verification in browser (12 E2E screenshots archived in `docs/screens/e2e/`): 32 half-moves vs Easy, reload persistence, Undo during AI thinking, R05/R16/R21/R14/R25/R26; 2 bugs found and fixed with regression test.
- Phase 6: Adaptive Android & Web launcher icons generated from `TamerlanePiecePainter` + `buildSeljukStarPath`, release keystore (`$HOME/dev-sdk/keys/tamerlane-release.jks`) & gitignored `android/key.properties` (`chmod 600`), signed release APK `release/tamerlane-chess-v1.apk` (49.9 MB) verified with `aapt2 dump badging` (`io.github.nogeday.tamerlane_chess`, `targetSdkVersion=36`, label `Timur Satrancı`, no `INTERNET` permission) and `apksigner verify` (v2 signature valid), `README.md`, GitHub Release `v1.0.0`.

## Known Issues
- No physical Android device was attached to `adb devices`, so installation/runtime verification on a physical phone was not performed ("gerçek cihazda denenmedi").
