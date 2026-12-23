import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show TextStyle, FontWeight;

import '../core/core.dart';
import 'paint_helpers.dart';
import 'palette.dart';
import 'symbols.dart';
import 'vehicle_painter.dart';

/// Nose-up dimensions shared by the approach, boarding and departure.
/// Keep some width on long coaches so their windows remain legible.
Size parkingSize(Rect slot, int length, double cell) {
  final width = cell * (1 - 2 * vehicleInset);
  final height = cell * (length - 2 * vehicleInset);
  final limit =
      slot.height -
      switch (length) {
        VehicleKind.sedanLength => 20,
        VehicleKind.coasterLength => 12,
        _ => 6,
      };
  final ratio = min(1.0, limit / height);
  return Size(width * sqrt(ratio), height * ratio);
}

Rect parkedFootprint(Rect slot, ParkedBus bus, double cell) {
  final size = parkingSize(slot, bus.capacity ~/ Bus.seatsPerCell, cell);
  return Rect.fromCenter(
    center: slot.center,
    width: size.width,
    height: size.height,
  );
}

/// Passengers enter through the curbside door behind the windshield.
Offset boardingDoor(Rect slot, ParkedBus bus, double cell) {
  final body = parkedFootprint(slot, bus, cell);
  return Offset(body.right - body.width * .09, body.top + body.width * .72);
}

void paintLaneVehicle(
  Canvas canvas,
  Rect slot,
  ParkedBus bus,
  double cell, {
  bool symbols = false,
}) {
  final roof = paintVehicle(
    canvas,
    parkedFootprint(slot, bus, cell),
    bus.colorIndex,
    Direction.north,
    length: bus.capacity ~/ Bus.seatsPerCell,
    depth: cell * vehicleDepthFactor,
    showArrow: false,
  );
  if (symbols) {
    paintSymbol(
      canvas,
      Offset(roof.center.dx, roof.bottom - roof.height * .2),
      min(10.0, cell * .43),
      symbolFor(bus.colorIndex),
    );
  }
}

final _count = TextPaint(
  style: const TextStyle(
    color: white,
    fontFamily: 'Fredoka',
    fontSize: 12,
    fontWeight: FontWeight.w700,
  ),
);

/// Fixed to the bay so the count stays legible during the boarding bounce.
void paintOccupancy(Canvas canvas, Rect slot, ParkedBus bus) {
  final center = Offset(slot.center.dx, slot.bottom + 10);
  final badge = Rect.fromCenter(
    center: center,
    width: min(48.0, slot.width + 1),
    height: 19,
  );
  fillRounded(canvas, badge.translate(0, 1), shadowColor, 9);
  fillRounded(canvas, badge, badgeTextColor, 9);
  final icon = center.translate(-badge.width * .31, 0);
  canvas.drawCircle(icon.translate(0, -3), 2.45, Paint()..color = white);
  fillRounded(
    canvas,
    Rect.fromCenter(center: icon.translate(0, 2.6), width: 8, height: 4.8),
    white,
    2.4,
  );
  _count.render(
    canvas,
    '${bus.boarded}/${bus.capacity}',
    Vector2(center.dx + 5, center.dy),
    anchor: Anchor.center,
  );
}
