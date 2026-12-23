import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tamerlane_chess/ai/ai.dart';
import 'package:tamerlane_chess/data/audio_service.dart';
import 'package:tamerlane_chess/data/saved_game.dart';
import 'package:tamerlane_chess/data/storage.dart';
import 'package:tamerlane_chess/engine/engine.dart';
import 'package:tamerlane_chess/main.dart';
import 'package:tamerlane_chess/ui/pieces/piece_painter.dart';
import 'package:tamerlane_chess/ui/providers.dart';
import 'package:tamerlane_chess/ui/screens/game_screen.dart';
import 'package:tamerlane_chess/ui/screens/home_screen.dart';
import 'package:tamerlane_chess/ui/screens/new_game_screen.dart';
import 'package:tamerlane_chess/ui/screens/rules_screen.dart';
import 'package:tamerlane_chess/ui/screens/settings_screen.dart';
import 'package:tamerlane_chess/ui/strings_tr.dart';
import 'package:tamerlane_chess/ui/theme.dart';
import 'package:tamerlane_chess/ui/widgets/piece_info_sheet.dart';

Future<AppStorage> _makeStorage([
  Map<String, Object> initial = const {},
]) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  return AppStorage(prefs);
}

void main() {
  testWidgets('TamerlaneApp renders HomeScreen with Turkish menu entries', (
    WidgetTester tester,
  ) async {
    final storage = await _makeStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appStorageProvider.overrideWithValue(storage),
          feedbackServiceProvider.overrideWithValue(
            FeedbackService(enabled: false),
          ),
        ],
        child: const TamerlaneApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsTr.appTitle), findsOneWidget);
    expect(find.text(StringsTr.menuVsAi), findsOneWidget);
    expect(find.text(StringsTr.menuTwoPlayer), findsOneWidget);
    expect(find.text(StringsTr.menuRules), findsOneWidget);
    expect(find.text(StringsTr.menuSettings), findsOneWidget);
    expect(find.text(StringsTr.menuContinue), findsNothing);
  });

  test(
    'Corrupt saved game is silently cleared on startup verification',
    () async {
      final storage = await _makeStorage(<String, Object>{
        'tamerlane_saved_game_v1': '{"version":1,"mode":"twoPlayer","initialTfen":"bad","moves":["a1-a2"]}',
      });
      final loaded = await storage.loadVerifiedGame();
      expect(loaded, isNull);

      // Valid saved game roundtrips cleanly.
      const valid = SavedGame(
        mode: GameMode.twoPlayer,
        aiDifficulty: AiDifficulty.easy,
        humanColor: PieceColor.white,
        allowKingExchange: true,
        autoFlipTwoPlayer: false,
        initialTfen: Position.initialTfen,
        moves: <String>['a3-a4', 'a8-a7'],
      );
      await storage.saveGame(valid);
      final reloaded = await storage.loadVerifiedGame();
      expect(reloaded, isNotNull);
      expect(reloaded!.moves, <String>['a3-a4', 'a8-a7']);
    },
  );

  testWidgets(
    'All screens render cleanly at 1.3x text scale on 360x800 without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = await _makeStorage();
      final screens = <Widget>[
        const HomeScreen(),
        const NewGameScreen(initialMode: GameMode.vsAi),
        const GameScreen(),
        const RulesScreen(initialTab: 0),
        const RulesScreen(initialTab: 1),
        const SettingsScreen(),
      ];

      for (final screen in screens) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appStorageProvider.overrideWithValue(storage),
              feedbackServiceProvider.overrideWithValue(
                FeedbackService(enabled: false),
              ),
              activeGameConfigProvider.overrideWith(() {
                return _SeededGameConfig(
                  const GameSessionConfig(
                    mode: GameMode.twoPlayer,
                    initialTfen: Position.initialTfen,
                    initialMoves: <String>['a3-a4', 'k8-k7'],
                  ),
                );
              }),
            ],
            child: MaterialApp(
              theme: AppTheme.build(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.3)),
                child: child!,
              ),
              home: screen,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Piece info sheet shows engine diagram and modern chess notes for Vizier & Elephant',
    (WidgetTester tester) async {
      for (final kind in const <int>[PieceKind.vizier, PieceKind.elephant]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.build(),
            home: Scaffold(
              body: PieceInfoSheet(piece: Piece.make(PieceColor.white, kind)),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(StringsTr.pieceName(kind)), findsOneWidget);
        expect(find.text(StringsTr.pieceCardModernNoteTitle), findsOneWidget);
        expect(
          find.text(StringsTr.modernChessDifference(kind)!),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets(
    'R25 stalemate shows game over panel and Tahtaya bak dismisses it',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = await _makeStorage();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appStorageProvider.overrideWithValue(storage),
            feedbackServiceProvider.overrideWithValue(
              FeedbackService(enabled: false),
            ),
            activeGameConfigProvider.overrideWith(() {
              return _SeededGameConfig(
                const GameSessionConfig(
                  mode: GameMode.twoPlayer,
                  initialTfen:
                      "10k/3R7/11/11/11/2'r8/2'G8/11/11/K8R1 -- b - 00",
                  isDevSandbox: true,
                ),
              );
            }),
          ],
          child: MaterialApp(theme: AppTheme.build(), home: const GameScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Beyaz Kazandı'), findsAtLeastNWidgets(1));
      expect(
        find.text(StringsTr.outcomeReason(GameEndReason.stalemate)),
        findsOneWidget,
      );
      await tester.tap(find.text(StringsTr.viewBoard));
      await tester.pumpAndSettle();
      expect(find.text(StringsTr.viewBoard), findsNothing);
    },
  );

  testWidgets('R21 shows King Exchange button and confirms swap with partner', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final storage = await _makeStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appStorageProvider.overrideWithValue(storage),
          feedbackServiceProvider.overrideWithValue(
            FeedbackService(enabled: false),
          ),
          activeGameConfigProvider.overrideWith(() {
            return _SeededGameConfig(
              const GameSessionConfig(
                mode: GameMode.twoPlayer,
                initialTfen: "11/10k/5r5/11/11/11/1'G9/R6E3/11/5K5 -- w X 00",
                isDevSandbox: true,
              ),
            );
          }),
        ],
        child: MaterialApp(theme: AppTheme.build(), home: const GameScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsTr.kingExchangeButton), findsOneWidget);
    await tester.tap(find.text(StringsTr.kingExchangeButton));
    await tester.pumpAndSettle();
    expect(find.text(StringsTr.kingExchangePrompt), findsOneWidget);
  });

  testWidgets(
    'Piece remains visible on destination square after move animation completes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = await _makeStorage();
      final container = ProviderContainer(
        overrides: [
          appStorageProvider.overrideWithValue(storage),
          feedbackServiceProvider.overrideWithValue(
            FeedbackService(enabled: false),
          ),
        ],
      );
      addTearDown(container.dispose);

      container
          .read(activeGameConfigProvider.notifier)
          .setConfig(
            const GameSessionConfig(
              mode: GameMode.twoPlayer,
              initialTfen: "e4k4'X/11/2'r8/11/3r1n5/4V6/11/11/11/K10 -- w - 10",
              isDevSandbox: true,
            ),
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(theme: AppTheme.build(), home: const GameScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Commit placement k10@e5 and pump past the 170ms animation duration.
      final ctrl = container.read(gameControllerProvider.notifier);
      final stateBefore = container.read(gameControllerProvider);
      final move = stateBefore.position.parseCoordinateMove('k10@e5')!;
      ctrl.commitMove(move);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Verify e5 Semantics widget actually renders a TamerlanePieceWidget child.
      final e5Finder = find.bySemanticsLabel('e5, Beyaz Piyonların Piyonu');
      expect(e5Finder, findsOneWidget);
      expect(
        find.descendant(
          of: e5Finder,
          matching: find.byType(TamerlanePieceWidget),
        ),
        findsOneWidget,
      );

      // Switching activeGameConfigProvider cleanly rebuilds GameController without error.
      container
          .read(activeGameConfigProvider.notifier)
          .setConfig(
            const GameSessionConfig(
              mode: GameMode.twoPlayer,
              initialTfen: '10k/11/11/11/11/11/11/11/10R/K8R1 -- b - 00',
              isDevSandbox: true,
            ),
          );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Beyaz Kazandı'), findsAtLeastNWidgets(1));
    },
  );
}

class _SeededGameConfig extends ActiveGameConfigNotifier {
  _SeededGameConfig(this._seed);
  final GameSessionConfig _seed;

  @override
  GameSessionConfig? build() => _seed;
}
