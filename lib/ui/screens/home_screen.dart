import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/saved_game.dart';
import '../pieces/seljuk_star.dart';
import '../providers.dart';
import '../strings_tr.dart';
import '../theme.dart';
import 'new_game_screen.dart';
import 'rules_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedGame = ref.watch(savedGameProvider);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide =
                constraints.maxWidth >= 720 &&
                constraints.maxWidth > constraints.maxHeight;
            if (isWide) {
              return Row(
                children: <Widget>[
                  Expanded(
                    flex: 5,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(32),
                        child: _buildHeader(compact: false),
                      ),
                    ),
                  ),
                  Container(width: 1, color: AppColors.border),
                  Expanded(
                    flex: 5,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(32),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 380),
                          child: _buildMenuButtons(context, ref, savedGame),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _buildHeader(compact: constraints.maxHeight < 680),
                      const SizedBox(height: 32),
                      _buildMenuButtons(context, ref, savedGame),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader({required bool compact}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SeljukStarWidget(
          size: compact ? 64 : 84,
          color: AppColors.accent,
          strokeWidth: 1.5,
        ),
        SizedBox(height: compact ? 16 : 24),
        Text(
          StringsTr.appTitle,
          textAlign: TextAlign.center,
          style: AppTheme.headingStyle(size: compact ? 30 : 36, weight: 700),
        ),
        const SizedBox(height: 8),
        Text(
          StringsTr.appSubtitle,
          textAlign: TextAlign.center,
          style: AppTheme.bodyStyle(
            size: 14,
            weight: 400,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildMenuButtons(
    BuildContext context,
    WidgetRef ref,
    SavedGame? savedGame,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (savedGame != null) ...<Widget>[
          _PrimaryMenuButton(
            label: StringsTr.menuContinue,
            subtitle: _savedSummary(savedGame),
            onPressed: () {
              ref
                  .read(activeGameConfigProvider.notifier)
                  .setConfig(GameSessionConfig.fromSaved(savedGame));
              Navigator.of(context).pushNamed('/game');
            },
          ),
          const SizedBox(height: 12),
        ],
        if (savedGame == null)
          _PrimaryMenuButton(
            label: StringsTr.menuVsAi,
            onPressed: () => _openNewGame(context, GameMode.vsAi),
          )
        else
          _SecondaryMenuButton(
            label: StringsTr.menuVsAi,
            onPressed: () => _openNewGame(context, GameMode.vsAi),
          ),
        const SizedBox(height: 12),
        _SecondaryMenuButton(
          label: StringsTr.menuTwoPlayer,
          onPressed: () => _openNewGame(context, GameMode.twoPlayer),
        ),
        const SizedBox(height: 12),
        _SecondaryMenuButton(
          label: StringsTr.menuRules,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const RulesScreen()),
            );
          },
        ),
        const SizedBox(height: 12),
        _SecondaryMenuButton(
          label: StringsTr.menuSettings,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            );
          },
        ),
      ],
    );
  }

  String _savedSummary(SavedGame saved) {
    final modeText = saved.mode == GameMode.vsAi
        ? '${StringsTr.menuVsAi} • ${StringsTr.difficultyName(saved.aiDifficulty)}'
        : StringsTr.menuTwoPlayer;
    return '$modeText • ${saved.moves.length} hamle';
  }

  void _openNewGame(BuildContext context, GameMode mode) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => NewGameScreen(initialMode: mode)),
    );
  }
}

class _PrimaryMenuButton extends StatelessWidget {
  const _PrimaryMenuButton({
    required this.label,
    this.subtitle,
    required this.onPressed,
  });

  final String label;
  final String? subtitle;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.background,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTheme.bodyStyle(
              size: 16,
              weight: 700,
              color: AppColors.background,
            ),
          ),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: AppTheme.bodyStyle(
                size: 12,
                weight: 500,
                color: AppColors.background.withValues(alpha: 0.8),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SecondaryMenuButton extends StatelessWidget {
  const _SecondaryMenuButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppTheme.bodyStyle(size: 15, weight: 500),
      ),
    );
  }
}
