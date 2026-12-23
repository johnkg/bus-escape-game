import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show TextStyle, FontWeight;

import '../core/core.dart';
import 'paint_helpers.dart';
import 'layout.dart';
import 'palette.dart';
import 'symbols.dart';
import 'vehicle_painter.dart';

/// Keep the compact bay clearance through arrival and departure.
Size parkingSize(Rect slot, int length, double cell) {
  final size = vehicleSize(length, cell, horizontal: false);
  return Size(
    min(slot.width - 4, size.width),
    min(slot.height - 4, size.height),
  );
}

void rotateIntoBay(Canvas canvas, Rect slot) {
  canvas.translate(slot.center.dx, slot.center.dy);
  canvas.rotate(GameLayout.bayAngle);
  canvas.translate(-slot.center.dx, -slot.center.dy);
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
  final door = Offset(
    body.right - body.width * .09,
    body.top + body.width * .72,
  );
  final delta = door - slot.center;
  return slot.center +
      Offset.fromDirection(
        delta.direction + GameLayout.bayAngle,
        delta.distance,
      );
}

void paintLaneVehicle(
  Canvas canvas,
  Rect slot,
  ParkedBus bus,
  double cell, {
  bool symbols = false,
}) {
  canvas.save();
  rotateIntoBay(canvas, slot);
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
  canvas.restore();
}

final _count = TextPaint(
  style: const TextStyle(
    color: white,
    fontFamily: 'Fredoka',
    fontSize: 11,
    fontWeight: FontWeight.w700,
  ),
);

/// Fixed to the bay so the count stays legible during the boarding bounce.
void paintOccupancy(Canvas canvas, Rect slot, ParkedBus bus) {
  final center = Offset(slot.center.dx, slot.bottom + 10);
  final badge = Rect.fromCenter(
    center: center,
    width: slot.width + 3,
    height: 16,
  );
  fillRounded(canvas, badge.translate(0, 1), shadowColor, 9);
  fillRounded(canvas, badge, badgeTextColor, 9);
  _count.render(
    canvas,
    '${bus.boarded}/${bus.capacity}',
    Vector2(center.dx, center.dy),
    anchor: Anchor.center,
  );
}
