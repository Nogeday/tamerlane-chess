import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/saved_game.dart';
import 'data/storage.dart';
import 'engine/engine.dart';
import 'ui/providers.dart';
import 'ui/screens/game_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/strings_tr.dart';
import 'ui/theme.dart';

/// Enabled only during development web previews via `--dart-define=DEV_TOOLS=true`.
/// Completely compiled out in Android release builds.
const bool kDevTools = bool.fromEnvironment('DEV_TOOLS');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDevTools) {
    SemanticsBinding.instance.ensureSemantics();
  }

  final prefs = await SharedPreferences.getInstance();
  final storage = AppStorage(prefs);
  final verifiedSaved = await storage.loadVerifiedGame();

  runApp(
    ProviderScope(
      overrides: [
        appStorageProvider.overrideWithValue(storage),
        savedGameProvider.overrideWith(() {
          final notifier = SavedGameNotifier();
          notifier.seedInitial(verifiedSaved);
          return notifier;
        }),
      ],
      child: const TamerlaneApp(),
    ),
  );
}

class TamerlaneApp extends ConsumerWidget {
  const TamerlaneApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: StringsTr.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      onGenerateInitialRoutes: (initialRouteName) => <Route<dynamic>>[
        _buildRoute(RouteSettings(name: initialRouteName)),
      ],
      onGenerateRoute: _buildRoute,
    );
  }

  Route<dynamic> _buildRoute(RouteSettings settings) {
    final name = settings.name ?? '/';
    final uri = Uri.tryParse(name);

    if (kDevTools && uri != null && uri.path == '/dev') {
      final rawTfen = uri.queryParameters['tfen'];
      if (rawTfen != null && rawTfen.isNotEmpty) {
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) =>
              _DevPositionLoader(key: ValueKey<String>(rawTfen), tfen: rawTfen),
        );
      }
    }

    if (uri != null && uri.path == '/game') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const _GameRouteLoader(),
      );
    }

    return MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/'),
      builder: (_) => const HomeScreen(),
    );
  }
}

/// Resumes the active game session or falls back to the verified saved game
/// (supporting seamless page reload on `/#/game`), or returns to [HomeScreen]
/// if no valid game exists.
class _GameRouteLoader extends ConsumerStatefulWidget {
  const _GameRouteLoader();

  @override
  ConsumerState<_GameRouteLoader> createState() => _GameRouteLoaderState();
}

class _GameRouteLoaderState extends ConsumerState<_GameRouteLoader> {
  bool _ready = false;
  bool _hasGame = false;

  @override
  void initState() {
    super.initState();
    final active = ref.read(activeGameConfigProvider);
    if (active != null) {
      _hasGame = true;
      _ready = true;
    } else {
      final saved = ref.read(savedGameProvider);
      if (saved != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ref
              .read(activeGameConfigProvider.notifier)
              .setConfig(GameSessionConfig.fromSaved(saved));
          setState(() {
            _hasGame = true;
            _ready = true;
          });
        });
      } else {
        _hasGame = false;
        _ready = true;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }
    if (!_hasGame) return const HomeScreen();
    return const GameScreen();
  }
}

/// Development-only route `/#/dev?tfen=<encoded>` launching a custom TFEN
/// position directly in Two-Player mode (tree-shaken out of release builds).
class _DevPositionLoader extends ConsumerStatefulWidget {
  const _DevPositionLoader({super.key, required this.tfen});

  final String tfen;

  @override
  ConsumerState<_DevPositionLoader> createState() => _DevPositionLoaderState();
}

class _DevPositionLoaderState extends ConsumerState<_DevPositionLoader> {
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    try {
      // Validate TFEN before mounting GameScreen.
      final parsed = Position.fromTfen(widget.tfen);
      final normalized = parsed.toTfen();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(activeGameConfigProvider.notifier)
            .setConfig(
              GameSessionConfig(
                mode: GameMode.twoPlayer,
                allowKingExchange: true,
                initialTfen: normalized,
                isDevSandbox: true,
              ),
            );
        setState(() => _ready = true);
      });
    } catch (e) {
      _error = e.toString();
      _ready = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('DEV TFEN')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Geçersiz TFEN: $_error'),
          ),
        ),
      );
    }
    return const GameScreen();
  }
}
