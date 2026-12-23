# Progress

## Current Phase
- Phase 6: Adaptive Android launcher icons, release keystore & APK build, `aapt2`/`apksigner` checks, `README.md`, and GitHub Release — starting next.

## Completed Phases
- Phase 0: Environment setup complete — Temurin JDK 17.0.21.1, Flutter 3.50.4 (Dart 3.14.4), Android SDK 36 (`platform-tools`, `platforms;android-36`, `build-tools;36.0.0`, `ndk;28.2.13676358`).
- Phase 1: Project skeleton complete — package identity, Gradle heap `-Xmx4G`, offline manifest (`INTERNET` removed), Riverpod/shared_preferences/audioplayers/flutter_launcher_icons, bundled fonts & WAV audio, docs & forbidden-import test.
- Phase 2: Pure Dart Tamerlane Chess rules engine (`lib/engine/`) complete — R01-R31, H01-H08, 3.5 movement, 3.6 symmetry, 200-game fuzzing, `perft(5) = 9709736` (1.24 s).
- Phase 3: AI engine (`lib/ai/`) complete — Negamax + alpha-beta + ID + Q-search + Zobrist TT + Tamerlane eval, `IsolateAiRunner` & `WebAiRunner`, `build/arena` Hard vs Easy: **20.0 / 20**.
- Phase 4: Full UI, custom pieces, data persistence, 108 tests, 26 golden screenshots visually audited & refined.
- Phase 5: Live Web (`DEV_TOOLS=true`) browser integration testing complete with 12 E2E screenshots archived in `docs/screens/e2e/`:
  - 32 half-moves (16 full moves) live vs Easy AI
  - Page reload persistence on `/#/game` and `"Devam Et"` resume from HomeScreen
  - Undo during AI thinking (no stale reply)
  - R05 Citadel entry sheet & swap (`Ş=Hisar(Şz)`)
  - R16 Waiting pawn placement & own-piece confirmation (`pp@e5`)
  - R21 King Exchange (`Ş<>pFz`)
  - R14 Citadel draw after `f9xf5`
  - R25 Stalemate & R26 Checkmate Game Over panels
  - Fixed 2 bugs found during live E2E (post-animation board rebuild in `TamerlaneBoard` & `_repetitionCounts` re-init in `GameController`), added regression test (109/109 tests passing), re-verified cleanly in browser.

## Next Steps
1. Phase 6: Generate adaptive launcher icons (foreground, background, monochrome) directly from `TamerlanePiecePainter` + `buildSeljukStarPath`, run `dart run flutter_launcher_icons`, create release keystore (`$HOME/dev-sdk/keys/tamerlane-release.jks`) & `android/key.properties` (`chmod 600`, gitignored), build `flutter build apk --release` -> `release/tamerlane-chess-v1.apk`, run `aapt2 dump badging` & `apksigner verify` & `adb devices`, write `README.md`, final verification of all Section 8 checklist items, push & `gh release create v1.0.0`.

## Known Issues
- None.
