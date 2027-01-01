import 'package:flutter/material.dart';

import '../core/vehicle_kind.dart';
import '../levels/level_repository.dart';
import '../services/progress_service.dart';
import 'game_screen.dart';
import 'menu_scene.dart';
import '../game/palette.dart' show pavementColor, lotColor;
import 'level_select_screen.dart';
import 'progress_scope.dart';
import 'settings_screen.dart';
import 'ui_style.dart';
import 'widgets.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  static const double _trophySize = 18;
  static const double _sideButtonWidth = 122;
  static const double _titleStroke = 8;

  @override
  Widget build(BuildContext context) {
    final progress = ProgressScope.of(context);
    final today = DateTime.now();
    final streak = progress.dailyStreak(today);
    final dailyDone = progress.dailyDone(today);
    return ScreenFrame(
      background: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [pavementColor, lotColor],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.l, Gap.xl, 0),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: Gap.m,
                runSpacing: Gap.s,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.card,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => _jumpToLevel(context),
                    icon: const Icon(Icons.school_rounded),
                    label: const Text('Practice'),
                  ),
                  InfoChip(
                    icon: Icons.monetization_on,
                    iconColor: AppColors.gold,
                    text: '${progress.coins}',
                    semanticLabel: '${progress.coins} coins',
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Long-press the title to practise any level (progress is
                // kept).
                Flexible(
                  child: MenuScene(
                    title: GestureDetector(
                      key: const Key('menu-title'),
                      onLongPress: () => _jumpToLevel(context),
                      child: Semantics(
                        header: true,
                        hint: 'Long press to practice a level',
                        child: const OutlinedText(
                          'Bus Escape',
                          fontSize: FontSizes.hero,
                          strokeWidth: _titleStroke,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(Gap.s),
                  child: _LevelPreview(number: progress.unlockedLevel),
                ),
                BigButton(
                  label: 'Play',
                  subtitle: 'Level ${progress.unlockedLevel}',
                  icon: Icons.play_arrow_rounded,
                  onPressed: () => pushScreen(
                    context,
                    GameScreen(levelNumber: progress.unlockedLevel),
                  ),
                ),
                const SizedBox(height: Gap.xl),
                BigButton(
                  key: const Key('daily-button'),
                  label: 'Daily Challenge',
                  icon: Icons.calendar_today_rounded,
                  color: AppColors.go,
                  trailing: dailyDone
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: Colors.white,
                          semanticLabel: 'done today',
                          shadows: labelShadows,
                        )
                      : null,
                  onPressed: () =>
                      pushScreen(context, GameScreen(daily: DateTime.now())),
                ),
                if (streak > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: Gap.m),
                    child: InfoChip(
                      icon: streak >= ProgressService.streakRewardEvery
                          ? Icons.emoji_events_rounded
                          : Icons.local_fire_department_rounded,
                      iconColor: AppColors.gold,
                      iconSize: _trophySize,
                      text: '$streak-day streak',
                    ),
                  ),
                const SizedBox(height: Gap.xl),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SideButton(
                      label: 'Levels',
                      icon: Icons.grid_view_rounded,
                      color: AppColors.secondary,
                      onPressed: () =>
                          pushScreen(context, const LevelSelectScreen()),
                    ),
                    const SizedBox(width: Gap.xl),
                    _SideButton(
                      label: 'Settings',
                      icon: Icons.settings_rounded,
                      color: AppColors.muted,
                      onPressed: () =>
                          pushScreen(context, const SettingsScreen()),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Half-width menu button with an icon above its label.
class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  static const double _height = 76;
  static const double _iconSize = 28;

  @override
  Widget build(BuildContext context) {
    return ClayButton(
      color: color,
      onPressed: onPressed,
      width: MenuScreen._sideButtonWidth,
      height: _height,
      radius: Radii.card,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: _iconSize,
            shadows: labelShadows,
          ),
          ClayLabel(label, fontSize: FontSizes.label),
        ],
      ),
    );
  }
}

Future<void> _jumpToLevel(BuildContext context) async {
  final current = ProgressScope.read(context).unlockedLevel;
  final choice = await showDialog<({int level, bool untimed})>(
    context: context,
    builder: (_) => _JumpDialog(current),
  );
  if (choice == null || !context.mounted) return;
  await pushScreen(
    context,
    GameScreen(
      levelNumber: choice.level,
      practice: true,
      untimedPractice: choice.untimed,
    ),
  );
}

/// Asks for a level number. Practice runs never touch saved progress.
class _JumpDialog extends StatefulWidget {
  const _JumpDialog(this.current);

  final int current;

  @override
  State<_JumpDialog> createState() => _JumpDialogState();
}

class _JumpDialogState extends State<_JumpDialog> {
  final _controller = TextEditingController();
  bool _untimed = false;

  int? get _level {
    final n = int.tryParse(_controller.text.trim());
    if (n == null || n < ProgressService.firstLevel || n > _maxLevel) {
      return null;
    }
    return n;
  }

  /// Highest level the practice box accepts.
  static const int _maxLevel = 9999;

  @override
  void initState() {
    super.initState();
    if (widget.current > _maxLevel) return;
    final text = widget.current.toString();
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection(baseOffset: 0, extentOffset: text.length),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _start() {
    final n = _level;
    if (n == null) return;
    Navigator.of(context).pop((
      level: n,
      untimed: _untimed && LevelRepository.isTimed(n),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Practice a level'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('jump-field'),
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Level number (${ProgressService.firstLevel}-$_maxLevel)',
              helperText: 'Practice uses a copy of your coins and boosters.\n'
                  'Progress and stars are not saved.',
              helperMaxLines: 4,
            ),
            onChanged: (_) => setState(() => _untimed = false),
            onSubmitted: (_) => _start(),
          ),
          if (LevelRepository.isTimed(_level ?? 0))
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Practice without a timer'),
              value: _untimed,
              onChanged: (value) => setState(() => _untimed = value ?? false),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const Key('jump-go'),
          onPressed: _start,
          child: const Text('Start'),
        ),
      ],
    );
  }
}

class _LevelPreview extends StatelessWidget {
  const _LevelPreview({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final level = LevelRepository.levelFor(number);
    final seconds = LevelRepository.timeLimitFor(number, level);
    final clock = seconds == null ? 'No timer' : '${seconds.ceil()} seconds';
    final colors = {for (final bus in level.buses) bus.colorIndex};
    final services = [
      if (colors.contains(policeColor)) 'Police cars',
      if (colors.contains(fireColor)) 'Fire trucks',
      if (colors.contains(ambulanceColor)) 'Ambulances',
    ];
    final details = [
      '${level.buses.length} vehicles · ${level.laneSlots} lane slots · $clock',
      if (services.isNotEmpty) services.join(' · '),
    ];
    return Text(
      details.join('\n'),
      textAlign: TextAlign.center,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
    );
  }
}
