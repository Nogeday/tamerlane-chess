import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../ai/ai.dart';
import '../../data/saved_game.dart';
import '../../engine/engine.dart';
import '../providers.dart';
import '../strings_tr.dart';
import '../theme.dart';

enum _ColorChoice { white, black, random }

class NewGameScreen extends ConsumerStatefulWidget {
  const NewGameScreen({super.key, required this.initialMode});

  final GameMode initialMode;

  @override
  ConsumerState<NewGameScreen> createState() => _NewGameScreenState();
}

class _NewGameScreenState extends ConsumerState<NewGameScreen> {
  late GameMode _mode;
  AiDifficulty _difficulty = AiDifficulty.medium;
  _ColorChoice _colorChoice = _ColorChoice.white;
  bool _allowKingExchange = true;
  bool _autoFlipTwoPlayer = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  void _start() {
    final int humanColor;
    switch (_colorChoice) {
      case _ColorChoice.white:
        humanColor = PieceColor.white;
        break;
      case _ColorChoice.black:
        humanColor = PieceColor.black;
        break;
      case _ColorChoice.random:
        humanColor = Random().nextBool() ? PieceColor.white : PieceColor.black;
        break;
    }

    final config = GameSessionConfig(
      mode: _mode,
      aiDifficulty: _difficulty,
      humanColor: humanColor,
      allowKingExchange: _allowKingExchange,
      autoFlipTwoPlayer: _autoFlipTwoPlayer,
      initialTfen: Position.initialTfen,
    );

    ref.read(activeGameConfigProvider.notifier).setConfig(config);
    // Persist immediately so refreshing mid-opening retains the new match.
    ref
        .read(savedGameProvider.notifier)
        .save(
          SavedGame(
            mode: config.mode,
            aiDifficulty: config.aiDifficulty,
            humanColor: config.humanColor,
            allowKingExchange: config.allowKingExchange,
            autoFlipTwoPlayer: config.autoFlipTwoPlayer,
            initialTfen: config.initialTfen,
            moves: const <String>[],
          ),
        );

    Navigator.of(context).pushReplacementNamed('/game');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(StringsTr.newGameTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _SectionLabel(StringsTr.modeLabel),
                  const SizedBox(height: 8),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(
                          child: _ChoiceTile(
                            label: StringsTr.menuVsAi,
                            selected: _mode == GameMode.vsAi,
                            onTap: () => setState(() => _mode = GameMode.vsAi),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ChoiceTile(
                            label: StringsTr.menuTwoPlayer,
                            selected: _mode == GameMode.twoPlayer,
                            onTap: () =>
                                setState(() => _mode = GameMode.twoPlayer),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_mode == GameMode.vsAi) ...<Widget>[
                    _SectionLabel(StringsTr.difficultyLabel),
                    const SizedBox(height: 8),
                    Column(
                      children: <Widget>[
                        for (final diff in AiDifficulty.values) ...<Widget>[
                          _ChoiceTile(
                            label: StringsTr.difficultyName(diff),
                            subtitle: StringsTr.difficultyDescription(diff),
                            selected: _difficulty == diff,
                            onTap: () => setState(() => _difficulty = diff),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SectionLabel(StringsTr.colorLabel),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _ChoiceTile(
                            label: StringsTr.colorWhite,
                            selected: _colorChoice == _ColorChoice.white,
                            onTap: () => setState(
                              () => _colorChoice = _ColorChoice.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ChoiceTile(
                            label: StringsTr.colorBlack,
                            selected: _colorChoice == _ColorChoice.black,
                            onTap: () => setState(
                              () => _colorChoice = _ColorChoice.black,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ChoiceTile(
                            label: StringsTr.colorRandom,
                            selected: _colorChoice == _ColorChoice.random,
                            onTap: () => setState(
                              () => _colorChoice = _ColorChoice.random,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                  _ToggleCard(
                    title: StringsTr.kingExchangeLabel,
                    subtitle: StringsTr.kingExchangeSubtitle,
                    value: _allowKingExchange,
                    onChanged: (v) => setState(() => _allowKingExchange = v),
                  ),
                  if (_mode == GameMode.twoPlayer) ...<Widget>[
                    const SizedBox(height: 12),
                    _ToggleCard(
                      title: StringsTr.autoFlipLabel,
                      subtitle: StringsTr.autoFlipSubtitle,
                      value: _autoFlipTwoPlayer,
                      onChanged: (v) => setState(() => _autoFlipTwoPlayer = v),
                    ),
                  ],
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: _start,
                    child: const Text(StringsTr.startGame),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTheme.bodyStyle(
        size: 13,
        weight: 600,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceRaised : AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.border,
            width: selected ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: AppTheme.bodyStyle(
                size: 14,
                weight: selected ? 600 : 500,
                color: selected ? AppColors.accent : AppColors.textPrimary,
              ),
            ),
            if (subtitle != null) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: AppTheme.bodyStyle(
                  size: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ToggleCard extends StatelessWidget {
  const _ToggleCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: AppTheme.bodyStyle(size: 14, weight: 600)),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTheme.bodyStyle(
                    size: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.accent,
            activeTrackColor: AppColors.accent.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}
