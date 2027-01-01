import 'package:flutter/material.dart';

import '../levels/level_repository.dart';
import '../services/progress_service.dart';
import 'game_screen.dart';
import 'progress_scope.dart';
import 'ui_style.dart';
import 'widgets.dart';

class LevelSelectScreen extends StatelessWidget {
  const LevelSelectScreen({super.key});

  /// How many locked levels to show past the player's current one.
  static const int lookahead = 15;

  static const int _columns = 4;
  static const double _starSize = 14;
  static const double _timerSize = 14;

  @override
  Widget build(BuildContext context) {
    final progress = ProgressScope.of(context);
    final unlocked = progress.unlockedLevel;
    final last = unlocked + lookahead;
    final tutorialEnd = LevelRepository.tutorialCount;
    final routeStart = tutorialEnd + 1;

    Widget tile(BuildContext context, int level) {
      final open = level <= unlocked;
      final stars = progress.stars(level);
      final timed = LevelRepository.isTimed(level);
      final label = [
        'Level $level',
        if (!open) 'locked' else if (level == unlocked) 'current',
        if (open && stars > 0) '$stars ${stars == 1 ? 'star' : 'stars'}',
        if (timed) 'timed' else if (open) 'no timer',
      ].join(', ');
      return ClayButton(
        color: open
            ? (level == unlocked ? AppColors.accent : AppColors.secondary)
            : AppColors.panel,
        radius: Radii.xl,
        lip: Clay.smallLip,
        semanticLabel: label,
        onPressed: open
            ? () => pushScreen(context, GameScreen(levelNumber: level))
            : null,
        child: ExcludeSemantics(
          child: Center(
            child: open || timed
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClayLabel('$level', fontSize: FontSizes.heading),
                      if (open && stars > 0)
                        StarRow(stars: stars, size: _starSize),
                      if (timed)
                        IconTheme(
                          data: const IconThemeData(
                            size: _timerSize,
                            color: Colors.white,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!open) const Icon(Icons.lock_rounded),
                              const Icon(Icons.timer_rounded),
                            ],
                          ),
                        ),
                    ],
                  )
                : const Icon(Icons.lock_rounded, color: Colors.white),
          ),
        ),
      );
    }

    List<Widget> stage(String title, int start, int end) => [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(Gap.xl),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _columns,
            mainAxisSpacing: Gap.l,
            crossAxisSpacing: Gap.l,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, i) => tile(context, start + i),
            childCount: end - start + 1,
            semanticIndexOffset: start - ProgressService.firstLevel,
          ),
        ),
      ),
    ];

    return ScreenFrame(
      title: 'Levels',
      child: CustomScrollView(
        semanticChildCount: last - ProgressService.firstLevel + 1,
        slivers: [
          ...stage(
            'Tutorial · Levels ${ProgressService.firstLevel}–$tutorialEnd',
            ProgressService.firstLevel,
            last < tutorialEnd ? last : tutorialEnd,
          ),
          if (last >= routeStart)
            ...stage('Main route · Level $routeStart onward', routeStart, last),
          const SliverToBoxAdapter(child: SizedBox(height: Gap.xl)),
        ],
      ),
    );
  }
}
