import 'package:bus_escape_game/core/core.dart';
import 'package:bus_escape_game/game/bus_escape_game.dart';
import 'package:bus_escape_game/game/departing_bus.dart';
import 'package:bus_escape_game/levels/level_repository.dart';
import 'package:bus_escape_game/main.dart';
import 'package:bus_escape_game/services/feedback_service.dart';
import 'package:bus_escape_game/services/progress_service.dart';
import 'package:bus_escape_game/ui/widgets.dart' show BoosterTile, ClayButton;
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProgressService> loadProgress(
  WidgetTester tester, [
  Map<String, Object> initial = const {},
]) async {
  SharedPreferences.setMockInitialValues(initial);
  return (await tester.runAsync(ProgressService.load))!;
}

void main() {
  testWidgets('menu shows the current level and starts the game', (
    tester,
  ) async {
    final progress = await loadProgress(tester, {'unlocked': 3});
    await tester.pumpWidget(BusEscapeApp(progress: progress));
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Level 3'), findsOneWidget);

    expect(find.text('3 vehicles · 5 lane slots · No timer'), findsOneWidget);

    await tester.tap(find.text('Play'));
    // Flame ticks forever, so pumpAndSettle would never return here.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(GameWidget<BusEscapeGame>), findsOneWidget);
    expect(find.text('Level 3'), findsWidgets); // outlined text draws twice
    expect(find.text('Moves 0'), findsOneWidget);
  });

  testWidgets('Play previews the generated timed board', (tester) async {
    final progress = await loadProgress(tester, {'unlocked': 13});
    await tester.pumpWidget(BusEscapeApp(progress: progress));
    final level = LevelRepository.levelFor(13);
    final seconds = LevelRepository.timeLimitFor(13, level)!.ceil();
    expect(
      find.text(
        '${level.buses.length} vehicles · ${level.laneSlots} lane slots · '
        '$seconds seconds',
      ),
      findsOneWidget,
    );
    expect(progress.unlockedLevel, 13);
  });

  testWidgets('Play previews only service vehicles on the actual board', (
    tester,
  ) async {
    final board = Iterable.generate(300, (i) => LevelRepository.levelFor(i + 1))
        .firstWhere((level) {
          final colors = level.buses.map((bus) => bus.colorIndex);
          return colors.where(isServiceColor).toSet().length == 2;
        });
    final progress = await loadProgress(tester, {'unlocked': board.id});
    await tester.pumpWidget(BusEscapeApp(progress: progress));
    final expected = [
      for (final entry in const {
        policeColor: 'Police cars',
        fireColor: 'Fire trucks',
        ambulanceColor: 'Ambulances',
      }.entries)
        if (board.buses.any((bus) => bus.colorIndex == entry.key)) entry.value,
    ].join(' · ');
    final preview = tester.widget<Text>(find.textContaining('lane slots'));
    expect(preview.data!.split('\n').last, expected);
    expect(find.bySemanticsLabel(RegExp(expected)), findsOneWidget);
    expect(progress.unlockedLevel, board.id);
    expect(progress.coins, ProgressService.startingCoins);

    await tester.tap(find.text('Play'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final game = tester
        .widget<GameWidget<BusEscapeGame>>(
          find.byType(GameWidget<BusEscapeGame>),
        )
        .game!;
    expect(game.level.toJson(), board.toJson());
  });

  testWidgets('daily challenge starts from the menu and leaves levels alone', (
    tester,
  ) async {
    final progress = await loadProgress(tester, {'unlocked': 3});
    await tester.pumpWidget(BusEscapeApp(progress: progress));
    await tester.tap(find.byKey(const Key('daily-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(GameWidget<BusEscapeGame>), findsOneWidget);
    expect(find.text('Daily Challenge'), findsWidgets);
    expect(progress.unlockedLevel, 3);
  });

  testWidgets('a timed level shows a clock and ends when it runs out', (
    tester,
  ) async {
    final progress = await loadProgress(tester, {'unlocked': 13});
    final game = await pumpGameScreen(tester, progress, 13);
    expect(game.timeLeft.value, isNotNull);
    expect(find.byKey(const Key('time-chip')), findsOneWidget);

    game.update(game.timeLeft.value! + 1.0);
    await tester.pump();
    expect(game.timeUp.value, isTrue);
    expect(find.text("Time's up!"), findsOneWidget);
    expect(find.byKey(const Key('result-undo')), findsNothing);

    // Taps do nothing once the clock has run out.
    final before = game.session.state.moves;
    game.tapBus(game.session.state.buses.first.id);
    expect(game.session.state.moves, before);
  });

  testWidgets('untimed levels have no clock', (tester) async {
    final progress = await loadProgress(tester, {'unlocked': 12});
    final game = await pumpGameScreen(tester, progress, 12);
    expect(game.timeLeft.value, isNull);
    expect(find.byKey(const Key('time-chip')), findsNothing);
  });

  testWidgets('Practice is accessible and the title shortcut still works', (
    tester,
  ) async {
    final progress = await loadProgress(tester, {'unlocked': 13});
    await tester.pumpWidget(BusEscapeApp(progress: progress));
    final practice = find.bySemanticsLabel('Practice');
    expect(practice, findsOneWidget);
    expect(tester.getSize(practice).height, greaterThanOrEqualTo(48));
    await tester.tap(practice);
    await tester.pumpAndSettle();
    expect(find.text('Practice a level'), findsOneWidget);
    final field = find.byKey(const Key('jump-field'));
    expect(tester.widget<TextField>(field).controller!.text, '13');
    await tester.enterText(field, '12');
    await tester.pumpAndSettle();
    expect(find.text('Practice without a timer'), findsNothing);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Play'), findsOneWidget);
    await tester.longPress(find.byKey(const Key('menu-title')));
    await tester.pumpAndSettle();
    expect(find.text('Practice a level'), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, '13');
    expect(progress.unlockedLevel, 13);
  });

  testWidgets('Practice starts timed levels by default without saving', (
    tester,
  ) async {
    final progress = await loadProgress(tester, {
      'coins': 517,
      'booster_hint': 2,
      'stars_1': 3,
    });
    final prefs = await SharedPreferences.getInstance();
    Map<String, Object?> saved() => {
      for (final key in prefs.getKeys()) key: prefs.get(key),
    };
    final before = saved();
    await tester.pumpWidget(BusEscapeApp(progress: progress));
    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('jump-field')), '13');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('jump-go')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final game = tester
        .widget<GameWidget<BusEscapeGame>>(
          find.byType(GameWidget<BusEscapeGame>),
        )
        .game!;
    expect(game.timeLeft.value, isNotNull); // level 13 is a timed level
    expect(find.text('Practice 13'), findsWidgets);

    final board = game.session.state;
    final clear = board.buses.where((bus) => Rules.canExit(board, bus)).length;
    await tester.tap(find.byKey(const Key('pause-button')));
    await tester.pump(const Duration(milliseconds: 400));
    final remaining = game.timeLeft.value;
    expect(find.textContaining('Clear paths ·'), findsNothing);
    await tester.tap(find.text('Count clear paths'));
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.textContaining('Clear paths · $clear of ${board.buses.length}'),
      findsOneWidget,
    );
    expect(game.timeLeft.value, remaining);
    expect(game.session.state, same(board));
    expect(saved(), before);
    await tester.tap(find.text('Resume'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Clear paths ·'), findsNothing);

    expect(progress.tipSeen('timed'), isFalse);

    final hint = find.byKey(const Key('booster-hint'));
    await tester.tap(hint);
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.hintedBusId, isNotNull);
    expect(tester.widget<BoosterTile>(hint).count, 1);
    expect(progress.boosterCount(Booster.hint), 2);

    final slots = game.session.state.lane.length;
    game.onUnlockRequested!();
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.session.state.lane.length, slots + 1);
    expect(find.text('${517 - ProgressService.slotUnlockCost}'), findsWidgets);
    expect(saved(), before);

    // Running the clock out must not touch saved progress.
    game.update(game.timeLeft.value! + 1.0);
    await tester.pump();
    expect(progress.unlockedLevel, 1);
    expect(saved(), before);
  });

  testWidgets('untimed practice keeps the board and saves nothing', (
    tester,
  ) async {
    final progress = await loadProgress(tester, {'unlocked': 13, 'coins': 517});
    final prefs = await SharedPreferences.getInstance();
    Map<String, Object?> saved() => {
      for (final key in prefs.getKeys()) key: prefs.get(key),
    };
    final before = saved();
    await tester.pumpWidget(BusEscapeApp(progress: progress));
    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();

    final field = find.byKey(const Key('jump-field'));
    final option = find.text('Practice without a timer');
    expect(tester.widget<TextField>(field).controller!.text, '13');
    expect(option, findsOneWidget);
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isFalse,
    );
    await tester.tap(option);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('jump-go')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    BusEscapeGame current() => tester
        .widget<GameWidget<BusEscapeGame>>(find.byType(GameWidget<BusEscapeGame>))
        .game!;
    final first = current();
    expect(first.timeLeft.value, isNull);
    expect(first.level.toJson(), LevelRepository.levelFor(13).toJson());
    expect(find.textContaining('Timed level!'), findsNothing);

    await tester.tap(find.byKey(const Key('pause-button')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Restart'));
    await tester.pump(const Duration(milliseconds: 100));
    final game = current();
    expect(game, isNot(same(first)));
    expect(game.timeLeft.value, isNull);
    for (final id in Solver.solve(game.session.state).order!) {
      game.tapBus(id);
      await runFor(tester, 1.5);
    }
    expect(game.session.state.status, GameStatus.won);
    await tester.pump(game.resultDelay);
    expect(find.text('Practice clear!'), findsOneWidget);
    expect(
      find.text('Practice stars and progress are not saved.'),
      findsOneWidget,
    );
    expect(find.text('Next level'), findsNothing);
    expect(saved(), before);

    await tester.tap(find.text('Next practice'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Practice 14'), findsWidgets);
    expect(current().level.toJson(), LevelRepository.levelFor(14).toJson());
    expect(saved(), before);
  });

  testWidgets('settings opens the stats screen', (tester) async {
    final progress = await loadProgress(tester, {'stars_1': 3, 'stars_2': 1});
    await tester.pumpWidget(BusEscapeApp(progress: progress));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stats-tile')));
    await tester.pumpAndSettle();
    expect(find.text('Levels cleared'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('stat-Levels cleared'))).data,
      '2',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('stat-Three-star levels'))).data,
      '1',
    );
  });

  testWidgets('a first-time tip shows once for a timed level', (tester) async {
    final progress = await loadProgress(tester, {'unlocked': 13});
    await pumpGameScreen(tester, progress, 13);
    expect(find.byKey(const Key('tip-banner')), findsOneWidget);
    expect(find.textContaining('Timed level!'), findsOneWidget);
    expect(progress.tipSeen('timed'), isTrue);

    // Tap the banner to dismiss it.
    await tester.tap(find.byKey(const Key('tip-banner')));
    await tester.pump();
    expect(find.byKey(const Key('tip-banner')), findsNothing);
  });

  testWidgets('a tip already seen is not shown again', (tester) async {
    final progress = await loadProgress(tester, {
      'unlocked': 13,
      'tip_timed': true,
    });
    await pumpGameScreen(tester, progress, 13);
    expect(find.byKey(const Key('tip-banner')), findsNothing);
  });

  testWidgets('the LEFT sign counts passengers down as they walk', (
    tester,
  ) async {
    final progress = await loadProgress(tester);
    final game = await pumpGameScreen(tester, progress, 1);
    final start = game.passengersLeft.value;
    expect(start, game.level.queue.length);

    game.tapBus(Solver.orderFor(game.level)!.first);
    // Core state has already boarded them, but nobody has walked yet.
    expect(game.session.state.queue.length, lessThan(start));
    expect(game.passengersLeft.value, start);
    await tester.pump();
    expect(find.text('$start'), findsOneWidget);

    // While the vehicle drives in and people walk over, the count drops
    // one passenger at a time until it matches core state.
    final seen = <int>{start};
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      seen.add(game.passengersLeft.value);
    }
    expect(game.passengersLeft.value, game.session.state.queue.length);
    expect(
      seen.length,
      start - game.session.state.queue.length + 1,
      reason: 'every intermediate count is shown',
    );
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('level select locks levels beyond progress', (tester) async {
    final progress = await loadProgress(tester, {'unlocked': 2});
    await tester.pumpWidget(BusEscapeApp(progress: progress));
    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsNothing);
    expect(find.byIcon(Icons.lock_rounded), findsWidgets);
  });

  testWidgets('Levels previews a locked timer without allowing play', (
    tester,
  ) async {
    final progress = await loadProgress(tester, {'unlocked': 12});
    await tester.pumpWidget(BusEscapeApp(progress: progress));
    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('13'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Level 12, current, no timer'), findsOneWidget);
    expect(find.bySemanticsLabel('Level 13, locked, timed'), findsOneWidget);
    expect(find.bySemanticsLabel('Level 14, locked'), findsOneWidget);
    final tile = find.ancestor(
      of: find.text('13'),
      matching: find.byType(ClayButton),
    );
    for (final icon in [Icons.lock_rounded, Icons.timer_rounded]) {
      expect(find.descendant(of: tile, matching: find.byIcon(icon)), findsOneWidget);
    }
    expect(tester.widget<ClayButton>(tile).onPressed, isNull);
    expect(progress.unlockedLevel, 12);
  });

  testWidgets('Levels announces status and opens the current timed board', (
    tester,
  ) async {
    final progress = await loadProgress(tester, {
      'unlocked': 13,
      'stars_1': 3,
      'stars_2': 1,
    });
    await tester.pumpWidget(BusEscapeApp(progress: progress));
    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();

    Finder tile(String label) => find.bySemanticsLabel(label);
    expect(tile('Level 1, 3 stars, no timer'), findsOneWidget);
    expect(tile('Level 2, 1 star, no timer'), findsOneWidget);
    final end = LevelRepository.tutorialCount;
    final tutorial = find.text('Tutorial · Levels 1–$end');
    final route = find.text('Main route · Level ${end + 1} onward');
    expect(tutorial, findsOneWidget);
    expect(route, findsOneWidget);
    expect(tester.getBottomLeft(find.text('$end')).dy,
        lessThan(tester.getTopLeft(route).dy));
    expect(tester.getBottomLeft(route).dy,
        lessThan(tester.getTopLeft(find.text('${end + 1}')).dy));
    await tester.ensureVisible(find.text('13'));
    await tester.pumpAndSettle();
    expect(tile('Level 14, locked'), findsOneWidget);
    final current = tile('Level 13, current, timed');
    expect(current, findsOneWidget);
    await tester.tap(current);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final game = tester
        .widget<GameWidget<BusEscapeGame>>(
          find.byType(GameWidget<BusEscapeGame>),
        )
        .game!;
    expect(game.level.id, 13);
    expect(game.timeLeft.value, isNotNull);
    expect(progress.unlockedLevel, 13);
    expect(progress.stars(1), 3);
  });

  testWidgets('level select shows earned stars', (tester) async {
    final progress = await loadProgress(tester, {
      'unlocked': 3,
      'stars_1': 3,
      'stars_2': 1,
    });
    await tester.pumpWidget(BusEscapeApp(progress: progress));
    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(4)); // 3 + 1 earned
    expect(
      find.byIcon(Icons.star_outline_rounded),
      findsNWidgets(2),
    ); // 0 + 2 missing
  });

  testWidgets('settings toggles persist and reset clears progress', (
    tester,
  ) async {
    final progress = await loadProgress(tester, {'unlocked': 5});
    await tester.pumpWidget(BusEscapeApp(progress: progress));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sound effects'));
    await tester.pumpAndSettle();
    expect(progress.soundOn, isFalse);

    await tester.tap(find.text('Color symbols'));
    await tester.pumpAndSettle();
    expect(progress.symbolsOn, isTrue);

    await tester.tap(find.text('Reset progress'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(progress.unlockedLevel, 1);
    expect(progress.soundOn, isFalse); // settings kept
  });

  boosterTests();
  feedbackTests();
  animationTests();
  hudTests();
  newBoosterTests();
}

Future<BusEscapeGame> pumpGameScreen(
  WidgetTester tester,
  ProgressService progress,
  int level,
) async {
  await tester.pumpWidget(BusEscapeApp(progress: progress));
  await tester.tap(find.textContaining('Play'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  return tester
      .widget<GameWidget<BusEscapeGame>>(find.byType(GameWidget<BusEscapeGame>))
      .game!;
}

void boosterTests() {
  group('boosters', () {
    testWidgets('tapping a locked slot buys it with coins', (tester) async {
      final progress = await loadProgress(tester);
      final game = await pumpGameScreen(tester, progress, 1);
      final before = game.session.state.lane.length;
      final coins = progress.coins;

      game.onUnlockRequested!();
      await tester.pump(const Duration(milliseconds: 100));

      expect(game.session.state.lane.length, before + 1);
      expect(progress.coins, coins - ProgressService.slotUnlockCost);
      expect(game.layout.lockedSlots, GameSession.maxExtraSlots - 1);
    });

    testWidgets('a locked slot stays locked when coins are short', (
      tester,
    ) async {
      final progress = await loadProgress(tester, {'coins': 40});
      final game = await pumpGameScreen(tester, progress, 1);
      final before = game.session.state.lane.length;

      game.onUnlockRequested!();
      await tester.pump(const Duration(milliseconds: 100));

      expect(game.session.state.lane.length, before);
      expect(progress.coins, 40);
    });

    testWidgets('undo is disabled until a move is made, then restores it', (
      tester,
    ) async {
      final progress = await loadProgress(tester);
      final game = await pumpGameScreen(tester, progress, 1);

      await tester.tap(find.byKey(const Key('booster-undo')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        progress.boosterCount(Booster.undo),
        3,
      ); // nothing to undo, nothing spent

      final first = Solver.solve(game.level.toState()).order!.first;
      game.tapBus(first);
      await tester.pump(const Duration(milliseconds: 800));
      expect(game.session.state.moves, 1);

      await tester.tap(find.byKey(const Key('booster-undo')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(game.session.state.moves, 0);
      expect(game.session.state.buses.length, game.level.buses.length);
      expect(progress.boosterCount(Booster.undo), 2);
    });

    testWidgets('hint highlights a good bus, spends a booster, costs stars', (
      tester,
    ) async {
      final progress = await loadProgress(tester);
      final game = await pumpGameScreen(tester, progress, 1);
      final expected = Hints.nextBus(game.session.state);

      await tester.tap(find.byKey(const Key('booster-hint')));
      await tester.pump(const Duration(milliseconds: 100));

      expect(game.hintedBusId, expected);
      expect(progress.boosterCount(Booster.hint), 2);

      for (final id in Solver.solve(game.session.state).order!) {
        game.tapBus(id);
        await runFor(tester, 1.5);
      }
      expect(game.session.state.status, GameStatus.won);
      expect(game.session.stars, 1); // help used
      // Passengers now board one by one, so the result dialog waits longer.
      await runFor(tester, 6); // let the result dialog timer finish
    });

    testWidgets('hint button does nothing at zero hints', (tester) async {
      final progress = await loadProgress(tester, {'booster_hint': 0});
      final game = await pumpGameScreen(tester, progress, 1);

      await tester.tap(find.byKey(const Key('booster-hint')));
      await tester.pump(const Duration(milliseconds: 100));

      expect(game.hintedBusId, isNull);
      expect(progress.boosterCount(Booster.hint), 0);
    });

    testWidgets('undo does nothing at zero boosters', (tester) async {
      final progress = await loadProgress(tester, {'booster_undo': 0});
      final game = await pumpGameScreen(tester, progress, 1);
      game.tapBus(Solver.solve(game.level.toState()).order!.first);
      await runFor(tester, 1.2);

      await tester.tap(find.byKey(const Key('booster-undo')));
      await tester.pump(const Duration(milliseconds: 100));

      expect(game.session.state.moves, 1); // still there
      expect(progress.boosterCount(Booster.undo), 0);
    });
  });
}

class _RecordingSound implements SoundPlayer {
  final List<String> played = [];
  int musicStarts = 0;

  @override
  Future<void> playSfx(String file) async => played.add(file);

  @override
  Future<void> startMusic() async => musicStarts++;

  @override
  Future<void> stopMusic() async {}
}

void feedbackTests() {
  testWidgets('taps and music reach the sound player', (tester) async {
    final progress = await loadProgress(tester, {'unlocked': 2});
    final sound = _RecordingSound();
    await tester.pumpWidget(
      BusEscapeApp(
        progress: progress,
        feedback: FeedbackService(
          settings: progress,
          sound: sound,
          haptics: const NoopHapticsPlayer(),
        ),
      ),
    );
    await tester.tap(find.textContaining('Play'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(sound.musicStarts, 1);

    final game = tester
        .widget<GameWidget<BusEscapeGame>>(
          find.byType(GameWidget<BusEscapeGame>),
        )
        .game!;
    // Tutorial level 2: bus 0 (red) is blocked by bus 1 (blue).
    game.tapBus(0);
    expect(sound.played, ['blocked.wav']);
    game.tapBus(1);
    expect(sound.played.last, 'exit.wav');
  });
}

/// Advances time in small frames, like a real run (one huge frame would not
/// give chained timers a chance to tick).
Future<void> runFor(WidgetTester tester, double seconds) async {
  for (var t = 0.0; t < seconds; t += 0.05) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void hudTests() {
  testWidgets('HUD shows coins and passengers left', (tester) async {
    final progress = await loadProgress(tester);
    final game = await pumpGameScreen(tester, progress, 1);
    expect(find.byKey(const Key('left-sign')), findsOneWidget);
    expect(find.text('${game.level.queue.length}'), findsOneWidget);
    expect(find.text('${ProgressService.startingCoins}'), findsOneWidget);
  });

  testWidgets('pause menu opens, resumes and restarts', (tester) async {
    final progress = await loadProgress(tester);
    final game = await pumpGameScreen(tester, progress, 1);

    await tester.tap(find.byKey(const Key('pause-button')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Paused'), findsOneWidget);
    expect(find.text('Count clear paths'), findsNothing);

    await tester.tap(find.text('Resume'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Paused'), findsNothing);

    await tester.tap(find.byKey(const Key('pause-button')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Restart'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Paused'), findsNothing);
    expect(game.session.state.moves, 0);
  });
}

void newBoosterTests() {
  group('refresh / clear / sort', () {
    testWidgets('all five booster buttons show their counts', (tester) async {
      final progress = await loadProgress(tester);
      await pumpGameScreen(tester, progress, 1);
      for (final k in ['undo', 'hint', 'refresh', 'clear', 'sort']) {
        expect(find.byKey(Key('booster-$k')), findsOneWidget, reason: k);
      }
    });

    testWidgets('refresh reshuffles the jam and spends one', (tester) async {
      final progress = await loadProgress(tester, {'unlocked': 25});
      final game = await pumpGameScreen(tester, progress, 25);
      final before = {
        for (final b in game.session.state.buses) b.id: (b.row, b.col, b.dir),
      };

      await tester.tap(find.byKey(const Key('booster-refresh')));
      await tester.pump(const Duration(milliseconds: 200));

      expect(progress.boosterCount(Booster.refresh), 2);
      expect(game.session.helpUsed, 1);
      expect(game.session.state.buses.length, before.length);
      final moved = game.session.state.buses
          .where((b) => before[b.id] != (b.row, b.col, b.dir))
          .length;
      expect(moved, greaterThan(before.length ~/ 3));
    });

    testWidgets('clear: arm, airlift a blocked bus, then spend the booster', (
      tester,
    ) async {
      final progress = await loadProgress(tester, {'unlocked': 2});
      final game = await pumpGameScreen(tester, progress, 2);
      // Tutorial 2: bus 0 (red) is boxed in by bus 1.
      expect(
        Rules.canExit(game.session.state, game.session.state.busById(0)!),
        isFalse,
      );

      await tester.tap(find.byKey(const Key('booster-clear')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('clear-banner')), findsOneWidget);
      expect(progress.boosterCount(Booster.clear), 3); // not spent yet

      game.tapBus(0);
      await runFor(tester, 1.2);

      expect(game.session.state.busById(0), isNull); // lifted out
      expect(progress.boosterCount(Booster.clear), 2);
      expect(find.byKey(const Key('clear-banner')), findsNothing);
    });

    testWidgets('clear can be cancelled without spending', (tester) async {
      final progress = await loadProgress(tester, {'unlocked': 2});
      final game = await pumpGameScreen(tester, progress, 2);

      await tester.tap(find.byKey(const Key('booster-clear')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('booster-clear')));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const Key('clear-banner')), findsNothing);
      game.tapBus(0); // blocked: just shakes
      await tester.pump(const Duration(milliseconds: 300));
      expect(game.session.state.busById(0), isNotNull);
      expect(progress.boosterCount(Booster.clear), 3);
    });

    testWidgets('sort fills a parked vehicle; disabled when pointless', (
      tester,
    ) async {
      final progress = await loadProgress(tester, {'unlocked': 2});
      final game = await pumpGameScreen(tester, progress, 2);

      // Nothing parked yet, so Sort has nobody to help.
      await tester.tap(find.byKey(const Key('booster-sort')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(progress.boosterCount(Booster.sort), 3);

      // Airlift the red bus: it parks, but blue passengers are in front.
      game.clearArmed.value = true;
      game.tapBus(0);
      await runFor(tester, 1.2);
      final queueBefore = game.session.state.queue.length;

      await tester.tap(find.byKey(const Key('booster-sort')));
      await runFor(tester, 1.5);

      expect(progress.boosterCount(Booster.sort), 2);
      expect(game.session.state.queue.length, queueBefore - 4); // 4 reds
    });
  });
}

void animationTests() {
  group('animations', () {
    testWidgets('win: confetti fires, result card waits for the show', (
      tester,
    ) async {
      final progress = await loadProgress(tester); // Play -> tutorial level 1
      final game = await pumpGameScreen(tester, progress, 1);
      final order = Solver.solve(game.level.toState()).order!;

      for (final id in order) {
        game.tapBus(id);
        await runFor(tester, 2.5);
      }
      expect(game.session.state.status, GameStatus.won);
      expect(game.confettiBursts, 1);
      expect(find.text('Level clear!'), findsNothing); // still celebrating

      await runFor(tester, 3);
      expect(find.text('Level clear!'), findsOneWidget);
      expect(find.text('Next level'), findsOneWidget);
      expect(find.text('Next practice'), findsNothing);
      // A clean run: no blocked taps, no boosters.
      expect(progress.stars(1), 3);
      expect(progress.coins, ProgressService.startingCoins + 50);
      expect(find.text('+50 coins'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));
    });

    testWidgets('lose: the screen shakes', (tester) async {
      final progress = await loadProgress(tester, {'unlocked': 4});
      final game = await pumpGameScreen(tester, progress, 4);
      // Tutorial 4: send every colour except the one the queue needs.
      final wrong = [
        for (final b in game.level.buses)
          if (b.colorIndex != game.level.queue.first) b.id,
      ];
      for (final id in wrong) {
        game.tapBus(id);
        await runFor(tester, 1.5);
      }
      expect(game.session.state.status, GameStatus.lost);
      expect(game.shakes, 1);
      await runFor(tester, 3);
      expect(find.text('Lane full!'), findsOneWidget);
    });

    testWidgets('undo cancels animations and sounds still pending', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final progress = (await tester.runAsync(ProgressService.load))!;
      final sound = _RecordingSound();
      await tester.pumpWidget(
        BusEscapeApp(
          progress: progress,
          feedback: FeedbackService(
            settings: progress,
            sound: sound,
            haptics: const NoopHapticsPlayer(),
          ),
        ),
      );
      await tester.tap(find.textContaining('Play'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      final game = tester
          .widget<GameWidget<BusEscapeGame>>(
            find.byType(GameWidget<BusEscapeGame>),
          )
          .game!;

      // The first solution move of level 1 fills a bus (board + depart).
      game.tapBus(Solver.solve(game.level.toState()).order!.first);
      await tester.pump(const Duration(milliseconds: 100));
      expect(game.undo(), isTrue);
      await runFor(tester, 3);

      expect(sound.played, ['exit.wav']);
      expect(game.world.children.whereType<DepartingBus>(), isEmpty);
    });
  });
}
