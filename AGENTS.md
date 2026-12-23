# AGENTS.md — Tamerlane Chess

## Primary References
- Game rules & reference test vectors (single source of truth): `docs/RULES.md`
- Phase progress & known issues: `docs/PROGRESS.md`
- Architecture & edge-case decisions: `docs/DECISIONS.md`

## Environment & Commands
Always load SDK paths before running Flutter/Dart/Android commands:
```bash
source "$HOME/dev-sdk/env.sh"
```
- Format: `dart format .`
- Analyze: `flutter analyze` (must report 0 issues)
- Tests: `flutter test` (all must pass)
- Perft CLI: `dart run tool/perft.dart`
- Arena CLI: `dart compile exe tool/arena.dart -o build/arena && ./build/arena`
- Web preview: `flutter build web --no-web-resources-cdn --dart-define=DEV_TOOLS=true`
- Release APK: `flutter build apk --release`

## Layer Boundaries
- `lib/engine/`: Pure Dart rules engine only. NEVER import `flutter`, `dart:ui`, or `dart:io`. Enforced by test.
- `lib/ai/`: Pure Dart search + conditional isolate/web runner (`runner_io.dart`, `runner_web.dart`).
- `lib/data/`: Persistence (`shared_preferences` versioned JSON), settings, stats. No SQLite.
- `lib/ui/`: Screens, board, `CustomPainter` pieces, theme. All Turkish UI strings in `lib/ui/strings_tr.dart`. Code & comments in English.
- `tool/`: Perft, arena, audio/icon generators.
- `test/`: `engine/`, `ai/`, `ui/`.

## Hard Rules
- Never delete, skip, or modify expected values in reference tests (R01-R31, H01-H08, 3.5, 3.6).
- Never leave `TODO`, `FIXME`, `UnimplementedError`, placeholder screens/graphics, or fake data.
- Keep app 100% offline: bundle fonts, audio, graphics; no `INTERNET` permission in release AndroidManifest.
- Never commit `PROMPT.md`, `release/`, `android/key.properties`, keystores, passwords, or tokens.
- Never run `sudo`, `git push --force`, global git config changes, or modify `~/.bashrc`.
- Only write inside this workspace and `$HOME/dev-sdk` (plus tool caches).

## End-of-Phase Checklist
1. `dart format .`
2. `flutter analyze` (0 issues)
3. `flutter test` (100% pass)
4. Update `docs/PROGRESS.md`
5. Commit (`feat:`, `test:`, `docs:`) and `git push`
