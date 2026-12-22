import 'package:flutter/material.dart';

import '../core/core.dart' show Direction, VehicleKind;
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
      final scale = (bounds.maxWidth / 390).clamp(0.0, bounds.maxHeight / 308);
      return SizedBox(
        width: bounds.maxWidth,
        height: 308 * scale,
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
    final scale = size.height / 308;
    canvas.save();
    canvas.translate(size.width / 2, 0);
    canvas.scale(scale);
    canvas.translate(-195, 0);
    SceneView.paintDepot(canvas);
    canvas.translate(195, 224);
    final half = size.width / (2 * scale);
    final road = Rect.fromLTRB(-half, -29, half, 79);
    canvas.drawRect(road.translate(0, 5), Paint()..color = softShadow);
    canvas.drawRect(road, Paint()..color = roadEdgeColor);
    canvas.drawRect(
      Rect.fromLTRB(-half, -25, half, 75),
      Paint()..color = roadColor,
    );
    final stripe = Paint()..color = bayLineColor;
    for (var x = 16.0; x < half; x += 32) {
      for (final sign in [-1, 1]) {
        canvas.drawRect(
          Rect.fromCenter(center: Offset(sign * x, 61), width: 17, height: 3),
          stripe,
        );
      }
    }
    const line = [3, 3, 3, 1, 1, 5, 5, 2, 2];
    for (var i = 0; i < line.length; i++) {
      paintPassenger(
        canvas,
        Offset(-155 + 38.0 * i, -59),
        line[i],
        scale: 1.85,
      );
    }
    paintVehicle(
      canvas,
      const Rect.fromLTWH(-166, -11, 182, 56),
      3,
      Direction.east,
      length: VehicleKind.coasterLength,
      depth: 62 * vehicleDepthFactor,
    );
    paintVehicle(
      canvas,
      const Rect.fromLTWH(38, -10, 126, 55),
      1,
      Direction.east,
      length: VehicleKind.sedanLength,
      depth: 62 * vehicleDepthFactor,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Street oldDelegate) => false;
}
