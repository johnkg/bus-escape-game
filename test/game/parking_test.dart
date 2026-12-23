import 'dart:math';
import 'dart:ui';

import 'package:bus_escape_game/core/core.dart';
import 'package:bus_escape_game/game/layout.dart';
import 'package:bus_escape_game/game/parked_vehicle_painter.dart';
import 'package:bus_escape_game/game/vehicle_painter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reference dimensions at portrait scale', () {
    expect(
      vehicleSize(2, VehicleGeometry.pitch, horizontal: true),
      const Size(44, 22),
    );
    expect(
      vehicleSize(3, VehicleGeometry.pitch, horizontal: false),
      const Size(23, 43),
    );
    expect(
      vehicleSize(5, VehicleGeometry.pitch, horizontal: false),
      const Size(23, 62),
    );
    expect(
      GameLayout.bayPitch * cos(GameLayout.bayAngle),
      greaterThan(GameLayout.laneWidth),
    );
  });
  for (final slots in [3, 4, 5]) {
    for (final length in [2, 3, 5]) {
      test('length $length fits compact bays with $slots open slots', () {
        for (final rows in [4, 8, 12, 16]) {
          final layout = GameLayout(
            rows: rows,
            cols: rows - 1,
            laneSlots: slots,
            lockedSlots: GameSession.maxExtraSlots,
          );
          final slot = layout.laneSlotRect(slots - 1);
          final cell = layout.cellSize;
          expect(slot.size, const Size(30, 56));
          expect(layout.gridRect.top, greaterThanOrEqualTo(slot.bottom + 36));
          expect(layout.gridRect.bottom, lessThan(GameLayout.boosterTop));
          final bus = ParkedBus(
            id: 1,
            colorIndex: 1,
            capacity: length * Bus.seatsPerCell,
          );
          final body = parkedFootprint(slot, bus, cell);
          final grid = vehicleSize(length, cell, horizontal: false);
          expect(body.height, closeTo(min(grid.height, 52), 1e-8));
          expect(body.width, closeTo(grid.width, 1e-8));
          expect(slot.contains(body.topLeft), isTrue);
          expect(slot.contains(body.bottomRight), isTrue);
          final door = boardingDoor(slot, bus, cell) - slot.center;
          final local = Offset.fromDirection(
            door.direction - GameLayout.bayAngle,
            door.distance,
          );
          expect(body.contains(slot.center + local), isTrue);
          expect(parkedFootprint(slot, bus.withBoarded(2), cell), body);
        }
      });
    }
  }
}
