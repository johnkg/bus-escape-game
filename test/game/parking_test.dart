import 'dart:ui';

import 'package:bus_escape_game/core/core.dart';
import 'package:bus_escape_game/game/layout.dart';
import 'package:bus_escape_game/game/parked_vehicle_painter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final slots in [4, 5]) {
    test('vehicles fit $slots open bays and keep their length order', () {
      final layout = GameLayout(
        rows: 8,
        cols: 8,
        laneSlots: slots,
        lockedSlots: GameSession.maxExtraSlots,
      );
      final slot = layout.laneSlotRect(0);
      var previous = 0.0;
      for (final length in [2, 3, 5]) {
        final bus = ParkedBus(
          id: 1,
          colorIndex: 1,
          capacity: length * Bus.seatsPerCell,
        );
        final cell = laneCellSize(slot, bus);
        final body = Rect.fromCenter(
          center: slot.center,
          width: cell,
          height: cell * length,
        );
        expect(body.height, greaterThan(previous));
        expect(slot.contains(body.topLeft), isTrue);
        expect(slot.contains(body.bottomRight), isTrue);
        expect(body.contains(boardingDoor(slot, bus)), isTrue);
        expect(laneCellSize(slot, bus.withBoarded(2)), cell);
        previous = body.height;
      }
    });
  }
}
