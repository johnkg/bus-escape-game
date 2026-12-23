import 'package:flutter/material.dart';

import '../core/core.dart'
    show Direction, VehicleKind, VehicleGeometry, ParkedBus;
import '../game/layout.dart';
import '../game/lane_view.dart';
import '../game/parked_vehicle_painter.dart';
import '../game/scene_view.dart';
import '../game/palette.dart';
import '../game/passenger_painter.dart';
import '../game/vehicle_painter.dart';

/// A slice of the depot, painted with the same assets as the playable board.
class MenuScene extends StatelessWidget {
  const MenuScene({super.key, required this.title});
  final Widget title;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final scale = (bounds.maxWidth / 390).clamp(0.0, bounds.maxHeight / 364);
      return SizedBox(
        width: bounds.maxWidth,
        height: 364 * scale,
        child: CustomPaint(
          painter: const _Street(),
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 320 * scale,
              height: 72 * scale,
              child: FittedBox(fit: BoxFit.contain, child: title),
            ),
          ),
        ),
      );
    },
  );
}

class _Street extends CustomPainter {
  const _Street();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final scale = size.height / 364;
    canvas.save();
    canvas.translate(size.width / 2, 0);
    canvas.scale(scale);
    canvas.translate(-195, 0);
    SceneView.paintDepot(canvas);
    const cell = VehicleGeometry.pitch;
    const line = [3, 3, 3, 1, 1, 5, 5, 2, 2];
    for (var i = 0; i < line.length; i++) {
      paintPassenger(canvas, Offset(91 + 26.0 * i, 167), line[i], scale: 1.3);
    }
    final half = size.width / (2 * scale);
    final road = Rect.fromLTRB(195 - half, 191, 195 + half, 356);
    canvas.drawRect(road.translate(0, 5), Paint()..color = softShadow);
    canvas.drawRect(road, Paint()..color = roadEdgeColor);
    canvas.drawRect(
      Rect.fromLTRB(road.left, 195, road.right, 279),
      Paint()..color = roadColor,
    );
    const lineup = [
      ParkedBus(id: 0, colorIndex: 1, capacity: 4, boarded: 2),
      ParkedBus(id: 1, colorIndex: 3, capacity: 6, boarded: 4),
      ParkedBus(id: 2, colorIndex: 5, capacity: 10, boarded: 7),
      ParkedBus(id: 3, colorIndex: 2, capacity: 6, boarded: 3),
      ParkedBus(id: 4, colorIndex: 0, capacity: 4, boarded: 1),
    ];
    for (final bus in lineup) {
      final slot = Rect.fromCenter(
        center: Offset(195 + (bus.id - 2) * 52.0, 227),
        width: GameLayout.laneWidth,
        height: GameLayout.laneHeight,
      );
      canvas.save();
      rotateIntoBay(canvas, slot);
      LaneView.paintBay(canvas, slot);
      canvas.restore();
      paintLaneVehicle(canvas, slot, bus, cell);
      paintOccupancy(canvas, slot, bus);
    }
    for (var x = road.left + 6; x < road.right - 10; x += 19) {
      canvas.drawRect(
        Rect.fromLTWH(x, 286, 10, 2),
        Paint()..color = bayLineColor,
      );
    }
    const traffic = [
      (VehicleKind.coasterLength, 3),
      (VehicleKind.sedanLength, 1),
      (VehicleKind.busLength, 0),
      (VehicleKind.sedanLength, 5),
      (VehicleKind.coasterLength, 2),
    ];
    for (final (i, (length, color)) in traffic.indexed) {
      final body = vehicleSize(length, cell, horizontal: true);
      paintVehicle(
        canvas,
        Rect.fromCenter(
          center: Offset(195 + (i - 2) * 68.0, 320),
          width: body.width,
          height: body.height,
        ),
        color,
        Direction.east,
        length: length,
        depth: cell * vehicleDepthFactor,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Street oldDelegate) => false;
}
