import 'package:bus_escape_game/game/bus_component.dart';
import 'package:bus_escape_game/game/bus_escape_game.dart';
import 'package:bus_escape_game/game/lane_view.dart';
import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';

import '../widget_test.dart' show loadProgress, pumpGameScreen, runFor;

void main() {
  testWidgets(
    'Level 10 red vehicles respond only on their visible bodies and park',
    (tester) async {
      final progress = await loadProgress(tester, {'unlocked': 10});
      final game = await pumpGameScreen(tester, progress, 10);
      await runFor(tester, .5);
      final origin = tester.getTopLeft(
        find.byType(GameWidget<BusEscapeGame>),
      );
      for (final id in [0, 2]) {
        final component = game.world.children
            .whereType<BusComponent>()
            .firstWhere((c) => c.bus.id == id);
        expect(
          component.containsLocalPoint(Vector2(1, component.size.y / 2)),
          isFalse,
        );
        final center = component.position + component.size / 2;
        final screen = game.camera.localToGlobal(center);
        await tester.tapAt(origin + screen.toOffset());
        await runFor(tester, 2);
        expect(game.session.state.busById(id), isNull);
        final lane = game.world.children.whereType<LaneView>().single;
        expect(lane.bays.values.any((bus) => bus.id == id), isTrue);
      }
    },
  );
}
