import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show TextStyle, FontWeight;

import '../core/core.dart';
import 'paint_helpers.dart';
import 'layout.dart';
import 'palette.dart';
import 'passenger_painter.dart';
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
  double open = 1,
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
  if (open > 0) _paintCabin(canvas, roof, bus, open);
  if (symbols) {
    paintSymbol(
      canvas,
      Offset(roof.center.dx, roof.top + roof.height * .11),
      min(7.0, roof.width * .36),
      symbolFor(bus.colorIndex),
    );
  }
  canvas.restore();
}

/// Reveal the cabin from the windshield back, keeping the frame, glass,
/// wheels and bumpers of the same vehicle visible around the seats.
void _paintCabin(Canvas canvas, Rect roof, ParkedBus bus, double open) {
  final cabin = Rect.fromLTRB(
    roof.left + roof.width * .10,
    roof.top + roof.height * .22,
    roof.right - roof.width * .10,
    roof.bottom - roof.height * .09,
  );
  canvas.save();
  canvas.clipRect(
    Rect.fromLTWH(
      cabin.left - 1,
      cabin.top - 1,
      cabin.width + 2,
      (cabin.height + 2) * open,
    ),
  );
  fillRounded(canvas, cabin.inflate(.6), white, 2.4);
  fillRounded(canvas, cabin, glassColor, 2);
  final rows = bus.capacity ~/ Bus.seatsPerCell;
  final dx = cabin.width / Bus.seatsPerCell;
  final dy = cabin.height / rows;
  final size = min(dx, dy) * .84;
  for (var i = 0; i < bus.capacity; i++) {
    final center = Offset(
      cabin.left + (i % Bus.seatsPerCell + .5) * dx,
      cabin.top + (i ~/ Bus.seatsPerCell + .5) * dy,
    );
    final seat = Rect.fromCenter(center: center, width: size, height: size);
    if (i < bus.boarded) {
      // The large round head reads at the scale of a single bus window.
      final color = isServiceColor(bus.colorIndex)
          ? switch (bus.colorIndex) {
              policeColor => policeBlue,
              ambulanceColor => paramedicTeal,
              _ => fireBodyColor,
            }
          : colorFor(bus.colorIndex);
      paintPassengerHead(canvas, center, color, size / 10.5);
    } else {
      fillRounded(canvas, seat, const Color(0xFF728AA9), size * .22);
      fillRounded(
        canvas,
        Rect.fromLTWH(seat.left, seat.bottom - size * .3, size, size * .3),
        const Color(0xFFB4CBE1),
        size * .12,
      );
    }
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
