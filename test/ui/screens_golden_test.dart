import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tamerlane_chess/ai/ai.dart';
import 'package:tamerlane_chess/data/audio_service.dart';
import 'package:tamerlane_chess/data/saved_game.dart';
import 'package:tamerlane_chess/data/stats.dart';
import 'package:tamerlane_chess/data/storage.dart';
import 'package:tamerlane_chess/engine/engine.dart';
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

Future<void> _loadBundledFonts() async {
  Future<ByteData> readAsset(String path) async {
    final bytes = File(path).readAsBytesSync();
    return ByteData.view(bytes.buffer);
  }

  final elMessiri = FontLoader('ElMessiri')
    ..addFont(readAsset('assets/fonts/ElMessiri-Variable.ttf'));
  await elMessiri.load();

  final ibmPlex = FontLoader('IBMPlexSans')
    ..addFont(readAsset('assets/fonts/IBMPlexSans-Variable.ttf'))
    ..addFont(readAsset('assets/fonts/IBMPlexSans-Italic-Variable.ttf'));
  await ibmPlex.load();

  // Also load MaterialIcons font from the Flutter SDK cache so AppBar / button
  // icons render cleanly in screenshot captures.
  final home = Platform.environment['HOME'] ?? '';
  final candidates = <String>[
    '$home/dev-sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '${File(Platform.resolvedExecutable).parent.parent.parent.parent.path}/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ];
  for (final p in candidates) {
    if (File(p).existsSync()) {
      final icons = FontLoader('MaterialIcons')..addFont(readAsset(p));
      await icons.load();
      break;
    }
  }
}

Future<void> _captureWidgetPng(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String outputPath,
) async {
  await tester.runAsync(() async {
    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final outFile = File(outputPath);
    outFile.parent.createSync(recursive: true);
    outFile.writeAsBytesSync(byteData!.buffer.asUint8List());
  });
}

Future<AppStorage> _makeSampleStorage() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final storage = AppStorage(prefs);
  await storage.saveStats(
    const GameStats(
      easy: DifficultyStats(wins: 6, draws: 1, losses: 1),
      medium: DifficultyStats(wins: 3, draws: 2, losses: 2),
      hard: DifficultyStats(wins: 1, draws: 1, losses: 3),
    ),
  );
  await storage.saveGame(
    const SavedGame(
      mode: GameMode.vsAi,
      aiDifficulty: AiDifficulty.medium,
      humanColor: PieceColor.white,
      allowKingExchange: true,
      autoFlipTwoPlayer: false,
      initialTfen: Position.initialTfen,
      moves: <String>['f3-f4', 'f8-f7', 'b2-c4', 'j9-i7'],
    ),
  );
  return storage;
}

class _SeededGameConfig extends ActiveGameConfigNotifier {
  _SeededGameConfig(this._seed);
  final GameSessionConfig _seed;

  @override
  GameSessionConfig? build() => _seed;
}

class _SeededSavedGame extends SavedGameNotifier {
  _SeededSavedGame(this._seed);
  final SavedGame? _seed;

  @override
  SavedGame? build() => _seed;
}

void main() {
  setUpAll(() async {
    await _loadBundledFonts();
  });

  testWidgets(
    'Generates docs/screens/pieces.png (12 pieces + 11 pawns, 2 colors, 2 squares, 29dp & 56dp)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1160, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final key = GlobalKey();
      final allKinds = <int>[...PieceKind.allNonPawns, ...PieceKind.allPawns];

      Widget cell(int piece, Color bg, double dp) {
        return Container(
          width: dp,
          height: dp,
          color: bg,
          alignment: Alignment.center,
          child: TamerlanePieceWidget(piece: piece, size: dp * 0.92),
        );
      }

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(),
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            backgroundColor: AppColors.background,
            body: RepaintBoundary(
              key: key,
              child: Container(
                color: AppColors.background,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Timur Satrancı — Taş Kataloğu (12 Ana Taş + 11 Piyon)',
                      style: AppTheme.headingStyle(size: 24, weight: 700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Solda 29 dp (telefon tahta boyutu), sağda 56 dp (kart boyutu) • Beyaz/Siyah × Açık/Koyu kare',
                      style: AppTheme.bodyStyle(
                        size: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 8,
                              childAspectRatio: 4.5,
                            ),
                        itemCount: allKinds.length,
                        itemBuilder: (context, idx) {
                          final k = allKinds[idx];
                          final wp = Piece.make(PieceColor.white, k);
                          final bp = Piece.make(PieceColor.black, k);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: <Widget>[
                                SizedBox(
                                  width: 138,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        StringsTr.pieceName(k),
                                        style: AppTheme.bodyStyle(
                                          size: 13,
                                          weight: 600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        PieceKind.turkishSymbol(k),
                                        style: AppTheme.bodyStyle(
                                          size: 11,
                                          color: AppColors.accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // 29 dp samples (4 cells: W-light, W-dark, B-light, B-dark)
                                cell(wp, AppColors.lightSquare, 29),
                                cell(wp, AppColors.darkSquare, 29),
                                cell(bp, AppColors.lightSquare, 29),
                                cell(bp, AppColors.darkSquare, 29),
                                const SizedBox(width: 12),
                                // 56 dp samples
                                cell(wp, AppColors.lightSquare, 56),
                                cell(wp, AppColors.darkSquare, 56),
                                cell(bp, AppColors.lightSquare, 56),
                                cell(bp, AppColors.darkSquare, 56),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _captureWidgetPng(tester, key, 'docs/screens/pieces.png');
      expect(File('docs/screens/pieces.png').existsSync(), isTrue);
    },
  );

  testWidgets(
    'Generates all app screens across 360x800, 412x915, 800x1280, 1280x800',
    (WidgetTester tester) async {
      final storage = await _makeSampleStorage();
      final saved = await storage.loadVerifiedGame();
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const viewports = <({String tag, Size size})>[
        (tag: '360x800', size: Size(360, 800)),
        (tag: '412x915', size: Size(412, 915)),
        (tag: '800x1280', size: Size(800, 1280)),
        (tag: '1280x800', size: Size(1280, 800)),
      ];

      final screenBuilders = <({String name, Widget Function() build})>[
        (name: 'home', build: () => const HomeScreen()),
        (
          name: 'new_game',
          build: () => const NewGameScreen(initialMode: GameMode.vsAi),
        ),
        (name: 'game', build: () => const GameScreen()),
        (name: 'rules', build: () => const RulesScreen(initialTab: 0)),
        (name: 'rules_pieces', build: () => const RulesScreen(initialTab: 1)),
        (name: 'settings', build: () => const SettingsScreen()),
      ];

      for (final vp in viewports) {
        tester.view.physicalSize = vp.size;
        tester.view.devicePixelRatio = 1.0;

        for (final screen in screenBuilders) {
          final key = GlobalKey();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appStorageProvider.overrideWithValue(storage),
                feedbackServiceProvider.overrideWithValue(
                  FeedbackService(enabled: false),
                ),
                savedGameProvider.overrideWith(() => _SeededSavedGame(saved)),
                activeGameConfigProvider.overrideWith(() {
                  return _SeededGameConfig(
                    const GameSessionConfig(
                      mode: GameMode.twoPlayer,
                      allowKingExchange: true,
                      initialTfen: Position.initialTfen,
                      initialMoves: <String>[
                        'f3-f4',
                        'f8-f7',
                        'b2-c4',
                        'j9-i7',
                        'e3-e4',
                        'g8-g7',
                      ],
                      isDevSandbox: true,
                    ),
                  );
                }),
              ],
              child: MaterialApp(
                theme: AppTheme.build(),
                debugShowCheckedModeBanner: false,
                home: RepaintBoundary(key: key, child: screen.build()),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '${screen.name} at ${vp.tag} threw layout exception',
          );

          final path = 'docs/screens/${screen.name}_${vp.tag}.png';
          await _captureWidgetPng(tester, key, path);
          expect(File(path).existsSync(), isTrue);
        }
      }

      // Also render Piece Info Card (Vizier) to visually verify engine diagram + modern note.
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      final cardKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(),
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(
            key: cardKey,
            child: Scaffold(
              backgroundColor: AppColors.surface,
              body: PieceInfoSheet(
                piece: Piece.make(PieceColor.white, PieceKind.vizier),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _captureWidgetPng(
        tester,
        cardKey,
        'docs/screens/piece_card_360x800.png',
      );
      expect(File('docs/screens/piece_card_360x800.png').existsSync(), isTrue);
    },
  );
}
