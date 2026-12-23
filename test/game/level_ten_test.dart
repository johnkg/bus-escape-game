import 'package:bus_escape_game/game/bus_component.dart';
import 'package:bus_escape_game/game/bus_escape_game.dart';
import 'package:bus_escape_game/game/lane_view.dart';
import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';

import '../widget_test.dart' show loadProgress, pumpGameScreen, runFor;

void main() {
  testWidgets(
    'vertical vehicle accepts a side tap and ignores distant empty space',
    (tester) async {
      final progress = await loadProgress(tester);
      final game = await pumpGameScreen(tester, progress, 1);
      await runFor(tester, .5);
      final origin = tester.getTopLeft(find.byType(GameWidget<BusEscapeGame>));
      final car = game.world.children.whereType<BusComponent>().firstWhere(
        (c) => c.bus.id == 1,
      );
      final center = car.position + car.size / 2;
      Future<void> tap(double dx) async {
        final screen = game.camera.localToGlobal(center + Vector2(dx, 0));
        await tester.tapAt(origin + screen.toOffset());
        await runFor(tester, .25);
      }

      await tap(-30);
      expect(game.session.state.moves, 0);
      await tap(-21);
      expect(game.session.state.busById(1), isNull);
    },
  );

  testWidgets('a direct tap near the edge selects the intended vehicle', (
    tester,
  ) async {
    final progress = await loadProgress(tester, {'unlocked': 10});
    final game = await pumpGameScreen(tester, progress, 10);
    await runFor(tester, .5);
    final origin = tester.getTopLeft(find.byType(GameWidget<BusEscapeGame>));
    final red = game.world.children.whereType<BusComponent>().firstWhere(
      (c) => c.bus.id == 2,
    );
    final point = red.position + red.size / 2 + Vector2(0, 10);
    await tester.tapAt(origin + game.camera.localToGlobal(point).toOffset());
    await runFor(tester, .25);
    expect(game.session.state.busById(2), isNull);
    expect(game.session.state.busById(4), isNotNull);
  });

  testWidgets(
    'Level 10 near misses select the closer red vehicle and still allow parking',
    (tester) async {
      final progress = await loadProgress(tester, {'unlocked': 10});
      final game = await pumpGameScreen(tester, progress, 10);
      await runFor(tester, .5);
      final origin = tester.getTopLeft(find.byType(GameWidget<BusEscapeGame>));
      for (final id in [0, 2]) {
        final component = game.world.children
            .whereType<BusComponent>()
            .firstWhere((c) => c.bus.id == id);
        expect(
          component.containsLocalPoint(Vector2(1, component.size.y / 2)),
          isFalse,
        );
        final center = component.position + component.size / 2;
        // Both red vehicles have a neighbor below them. This point is
        // outside the red body but inside both expanded touch targets.
        final screen = game.camera.localToGlobal(center + Vector2(0, 16));
        await tester.tapAt(origin + screen.toOffset());
        await runFor(tester, 2);
        expect(game.session.state.busById(id), isNull);
        final lane = game.world.children.whereType<LaneView>().single;
        expect(lane.bays.values.any((bus) => bus.id == id), isTrue);
      }
    },
  );
}
