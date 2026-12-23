import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../ai/ai.dart';
import '../../data/stats.dart';
import '../providers.dart';
import '../strings_tr.dart';
import '../theme.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final stats = ref.watch(statsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(StringsTr.settingsTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    StringsTr.preferencesSection,
                    style: AppTheme.headingStyle(size: 20, weight: 600),
                  ),
                  const SizedBox(height: 12),
                  _SettingSwitchTile(
                    title: StringsTr.soundSetting,
                    subtitle: StringsTr.soundSubtitle,
                    value: settings.soundEnabled,
                    onChanged: (v) =>
                        ref.read(settingsProvider.notifier).setSoundEnabled(v),
                  ),
                  const SizedBox(height: 8),
                  _SettingSwitchTile(
                    title: StringsTr.hapticsSetting,
                    subtitle: StringsTr.hapticsSubtitle,
                    value: settings.hapticsEnabled,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .setHapticsEnabled(v),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          StringsTr.boardPatternSetting,
                          style: AppTheme.bodyStyle(size: 14, weight: 600),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: _PatternOption(
                                label: StringsTr.boardCheckered,
                                selected: settings.checkeredBoard,
                                onTap: () => ref
                                    .read(settingsProvider.notifier)
                                    .setCheckeredBoard(true),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _PatternOption(
                                label: StringsTr.boardPlain,
                                selected: !settings.checkeredBoard,
                                onTap: () => ref
                                    .read(settingsProvider.notifier)
                                    .setCheckeredBoard(false),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _SettingSwitchTile(
                    title: StringsTr.modernDrawSetting,
                    subtitle: StringsTr.modernDrawSubtitle,
                    value: settings.modernDrawRules,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .setModernDrawRules(v),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    StringsTr.statsSection,
                    style: AppTheme.headingStyle(size: 20, weight: 600),
                  ),
                  const SizedBox(height: 12),
                  _StatsTable(stats: stats),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => _confirmReset(context, ref),
                      child: const Text(StringsTr.resetStats),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(StringsTr.resetStats),
        content: const Text(StringsTr.resetStatsConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(StringsTr.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(StringsTr.confirm),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(statsProvider.notifier).reset();
    }
  }
}

class _SettingSwitchTile extends StatelessWidget {
  const _SettingSwitchTile({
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

class _PatternOption extends StatelessWidget {
  const _PatternOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceRaised : AppColors.background,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.border,
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTheme.bodyStyle(
            size: 13,
            weight: selected ? 600 : 400,
            color: selected ? AppColors.accent : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _StatsTable extends StatelessWidget {
  const _StatsTable({required this.stats});

  final GameStats stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: 4,
                  child: Text(
                    StringsTr.difficultyLabel,
                    style: AppTheme.bodyStyle(
                      size: 12,
                      weight: 600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                _StatHeaderCell(StringsTr.statsWin),
                _StatHeaderCell(StringsTr.statsDraw),
                _StatHeaderCell(StringsTr.statsLoss),
              ],
            ),
          ),
          const Divider(),
          for (final diff in AiDifficulty.values) ...<Widget>[
            _StatsRow(
              label: StringsTr.difficultyName(diff),
              stats: stats.forDifficulty(diff),
            ),
            if (diff != AiDifficulty.hard) const Divider(),
          ],
        ],
      ),
    );
  }
}

class _StatHeaderCell extends StatelessWidget {
  const _StatHeaderCell(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: 2,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTheme.bodyStyle(
          size: 12,
          weight: 600,
          color: AppColors.textSecondary,
          tabular: true,
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.label, required this.stats});

  final String label;
  final DifficultyStats stats;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: AppTheme.bodyStyle(size: 14, weight: 500),
            ),
          ),
          _StatValueCell('${stats.wins}'),
          _StatValueCell('${stats.draws}'),
          _StatValueCell('${stats.losses}'),
        ],
      ),
    );
  }
}

class _StatValueCell extends StatelessWidget {
  const _StatValueCell(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: 2,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTheme.bodyStyle(size: 14, weight: 600, tabular: true),
      ),
    );
  }
}
