import 'package:bus_escape_game/core/core.dart';
import 'package:bus_escape_game/game/layout.dart';
import 'package:bus_escape_game/game/parked_vehicle_painter.dart';
import 'package:bus_escape_game/game/vehicle_painter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
          expect(slot.height, 96);
          expect(layout.gridRect.top, greaterThanOrEqualTo(slot.bottom + 36));
          expect(layout.gridRect.bottom, lessThan(GameLayout.boosterTop));
          final bus = ParkedBus(
            id: 1,
            colorIndex: 1,
            capacity: length * Bus.seatsPerCell,
          );
          final body = parkedFootprint(slot, bus, cell);
          final originalHeight = cell * (length - 2 * vehicleInset);
          expect(body.height, lessThanOrEqualTo(originalHeight + 1e-8));
          expect(
            body.width,
            lessThanOrEqualTo(cell * (1 - 2 * vehicleInset) + 1e-8),
          );
          if (originalHeight <= 76) {
            expect(body.height, closeTo(originalHeight, 1e-8));
          }
          expect(body.height, lessThanOrEqualTo(slot.height - 6 + 1e-8));
          expect(slot.contains(body.topLeft), isTrue);
          expect(slot.contains(body.bottomRight), isTrue);
          expect(body.contains(boardingDoor(slot, bus, cell)), isTrue);
          expect(parkedFootprint(slot, bus.withBoarded(2), cell), body);
        }
      });
    }
  }
}
