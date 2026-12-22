import 'package:bus_escape_game/core/core.dart';
import 'package:bus_escape_game/game/layout.dart';
import 'package:bus_escape_game/game/parked_vehicle_painter.dart';
import 'package:bus_escape_game/game/vehicle_painter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final slots in [3, 4, 5]) {
    for (final longest in [2, 3, 5]) {
      test(
        'same vehicle dimensions on grid and in $slots bays, longest $longest',
        () {
          for (final rows in [4, 8, 12, 16]) {
            final layout = GameLayout(
              rows: rows,
              cols: rows - 1,
              longestVehicle: longest,
              laneSlots: slots,
              lockedSlots: GameSession.maxExtraSlots,
            );
            final slot = layout.laneSlotRect(slots - 1);
            final cell = layout.cellSize;
            expect(layout.gridRect.top, greaterThanOrEqualTo(slot.bottom + 36));
            expect(layout.gridRect.bottom, lessThan(GameLayout.boosterTop));
            for (final length in [2, 3, 5].where((l) => l <= longest)) {
              final bus = ParkedBus(
                id: 1,
                colorIndex: 1,
                capacity: length * Bus.seatsPerCell,
              );
              final body = parkedFootprint(slot, bus, cell);
              expect(body.width, closeTo(cell * (1 - 2 * vehicleInset), 1e-8));
              expect(
                body.height,
                closeTo(cell * (length - 2 * vehicleInset), 1e-8),
              );
              expect(slot.contains(body.topLeft), isTrue);
              expect(slot.contains(body.bottomRight), isTrue);
              expect(body.contains(boardingDoor(slot, bus, cell)), isTrue);
              expect(parkedFootprint(slot, bus.withBoarded(2), cell), body);
            }
          }
        },
      );
    }
  }
}
