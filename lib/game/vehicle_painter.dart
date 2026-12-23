import 'dart:math';
import 'dart:ui';

import '../core/core.dart';
import 'paint_helpers.dart';
import 'palette.dart';

/// How far the roof sits above the base, as a fraction of a cell.
const double vehicleDepthFactor = 0.17;

/// Visible body dimensions are independent of the puzzle's occupied cells.
/// Horizontal coaches expose a taller side than nose-up ones.
Size vehicleSize(int length, double cell, {required bool horizontal}) {
  final (width, height) = switch (length) {
    VehicleKind.sedanLength => (22.0, 44.0),
    VehicleKind.coasterLength => (horizontal ? 28.0 : 23.0, 43.0),
    _ => (horizontal ? 28.0 : 23.0, 62.0),
  };
  final size = Size(min(width, cell * .9), min(height, cell * length - 2));
  return horizontal ? size.flipped : size;
}

/// Maps a vehicle-local (u along its length, v across) into the screen for
/// a vehicle heading [dir] inside [rect]. u = 0 is the tail, 1 the nose.
class _Frame {
  const _Frame(this.rect, this.dir);

  final Rect rect;
  final Direction dir;

  Offset at(double u, double v) => switch (dir) {
    Direction.east => Offset(
      rect.left + rect.width * u,
      rect.top + rect.height * v,
    ),
    Direction.west => Offset(
      rect.right - rect.width * u,
      rect.top + rect.height * v,
    ),
    Direction.south => Offset(
      rect.left + rect.width * v,
      rect.top + rect.height * u,
    ),
    Direction.north => Offset(
      rect.left + rect.width * v,
      rect.bottom - rect.height * u,
    ),
  };

  Rect box(double u0, double v0, double u1, double v1) =>
      Rect.fromPoints(at(u0, v0), at(u1, v1));
}

/// Project the roof above the chassis, reserving space inside the cell for
/// the near side. Vans and buses stand taller than passenger cars.
Rect paintVehicle(
  Canvas canvas,
  Rect footprint,
  int colorIndex,
  Direction dir, {
  required int length,
  required double depth,
  bool showArrow = true,
}) {
  final kind = VehicleKind.of(length: length, colorIndex: colorIndex);
  final car = kind == VehicleKind.sedan || kind == VehicleKind.policeCar;
  final color = colorFor(colorIndex);
  final w = footprint.shortestSide;
  final rise = min(depth * (car ? 1.12 : 1.85), w * (car ? .22 : .37));
  final radius = Radius.circular(w * (car ? .32 : .18));
  final base = Rect.fromLTRB(
    footprint.left,
    footprint.top + rise,
    footprint.right,
    footprint.bottom,
  );
  final offset = dir.isHorizontal ? 0.0 : rise * .38;
  final roof = Rect.fromLTRB(
    footprint.left + w * .026,
    footprint.top - w * .025,
    footprint.right - w * .026 - offset,
    footprint.bottom - rise,
  );
  paintGroundShadow(canvas, base, radius);
  paintChassis(canvas, base, radius, color);
  if (dir.isHorizontal) {
    _side(canvas, _Frame(base, dir), kind, rise, w);
  } else {
    if (!car) {
      // Project the window pillars along the same tilt as the roof.
      final count = kind == VehicleKind.bus ? 9 : 5;
      final pitch = (base.height - w * .4) / count;
      final x = roof.right - w * .02;
      for (var i = 0; i < count; i++) {
        final y = base.top + w * .02 + pitch * i;
        final pane = Path()
          ..moveTo(x, y - rise * .4)
          ..relativeLineTo(offset, rise * .44)
          ..relativeLineTo(0, pitch * .87)
          ..relativeLineTo(-offset, -rise * .44)
          ..close();
        canvas.drawPath(
          pane,
          Paint()
            ..shader = Gradient.linear(
              Offset(x, y),
              Offset(x + offset, y),
              const [Color(0xFF5985AB), glassColor],
            ),
        );
      }
    }
    _end(canvas, base, dir == Direction.south, car, rise, w);
  }
  final f = _Frame(roof, dir);

  if (car) {
    paintShell(canvas, roof, Radius.circular(radius.x * .87), color);
    _car(canvas, f, color, w);
  } else {
    _coach(canvas, f, kind, color, w);
  }
  if (car) _lights(canvas, f, w);
  if (showArrow) {
    final position = switch (kind) {
      VehicleKind.policeCar || VehicleKind.ambulance => .24,
      VehicleKind.fireTruck => .21,
      VehicleKind.sedan => .45,
      _ => .5,
    };
    final scale = switch (kind) {
      VehicleKind.bus || VehicleKind.coaster => dir.isHorizontal ? .70 : .84,
      VehicleKind.sedan => .66,
      _ => .56,
    };
    _paintArrow(canvas, f.at(position, .5), w * scale, dir);
  }
  return roof;
}

void _side(Canvas canvas, _Frame f, VehicleKind kind, double rise, double w) {
  final bottom = f.rect.bottom;
  final car = kind == VehicleKind.sedan || kind == VehicleKind.policeCar;
  final fire = kind == VehicleKind.fireTruck;
  final count = kind == VehicleKind.bus
      ? 9
      : kind == VehicleKind.coaster
      ? 5
      : 3;
  if (!car) {
    final band = Rect.fromLTRB(
      f.rect.left + w * .11,
      bottom - rise * 1.25,
      f.rect.right - w * .11,
      bottom - rise * .40,
    );
    fillRounded(canvas, band, const Color(0xFF94B4D6), w * .055);
    final pitch = band.width / count;
    for (var i = 0; i < count; i++) {
      final pane = Rect.fromLTWH(
        band.left + pitch * i + w * .023,
        band.top,
        pitch - w * .046,
        band.height - w * .035,
      );
      if (fire) {
        fillRounded(canvas, pane, steelColor, w * .02);
      } else {
        fillRounded(canvas, pane, sideWindowColor, w * .037);
        if (i % 3 == 1) {
          canvas.drawLine(
            pane.bottomLeft.translate(w * .06, -w * .02),
            pane.topCenter,
            Paint()
              ..color = const Color(0x6659A6EE)
              ..strokeWidth = w * .045,
          );
        }
      }
    }
    fillRounded(
      canvas,
      Rect.fromLTWH(band.left, band.bottom + w * .02, band.width, w * .032),
      const Color(0xAAFFFFFF),
      w * .012,
    );
  }
  _bumper(canvas, f.rect, w);
  final wheels = kind == VehicleKind.bus
      ? const [.16, .265, .84]
      : const [.19, .81];
  for (final u in wheels) {
    final center = Offset(f.at(u, .5).dx, bottom - w * .041);
    final r = w * (car ? .112 : .124);
    canvas.drawCircle(
      center,
      r * 1.17,
      Paint()..color = const Color(0x880A1122),
    );
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFF10182A));
    canvas.drawCircle(
      center,
      r * .63,
      Paint()
        ..shader = Gradient.linear(
          center - Offset(0, r * .6),
          center + Offset(0, r * .6),
          const [white, Color(0xFF657B97)],
        ),
    );
    canvas.drawCircle(center, r * .32, Paint()..color = sideWindowColor);
  }
}

/// The end facing the viewer has either a grille or a rear plate.
void _end(
  Canvas canvas,
  Rect base,
  bool front,
  bool car,
  double rise,
  double w,
) {
  final y = base.bottom - rise;
  if (!car) {
    paintGlass(
      canvas,
      Rect.fromLTRB(
        base.left + w * .07,
        y - w * .09,
        base.right - w * .07,
        y + rise * .48,
      ),
      w * .075,
    );
  }
  _bumper(canvas, base, w);
  final line = base.bottom - rise * .34;
  fillRounded(
    canvas,
    Rect.fromCenter(
      center: Offset(base.center.dx, line),
      width: w * (front ? .46 : .26),
      height: rise * .24,
    ),
    front ? tyreColor : steelColor,
    w * .03,
  );
  for (final side in [-1, 1]) {
    fillRounded(
      canvas,
      Rect.fromCenter(
        center: Offset(base.center.dx + side * w * .342, line),
        width: w * .145,
        height: rise * .24,
      ),
      front ? headlightColor : beaconRed,
      w * .035,
    );
  }
}

/// Tapered glazing wraps around the cabin. The narrower raised roof leaves
/// both side windows and the sloping front and rear glass visible.
void _car(Canvas canvas, _Frame f, Color color, double w) {
  final points = [
    f.at(.125, .29),
    f.at(.26, .065),
    f.at(.59, .065),
    f.at(.79, .19),
    f.at(.79, .81),
    f.at(.59, .975),
    f.at(.26, .975),
    f.at(.125, .71),
  ];
  final glass = Path()..addPolygon(points, true);
  canvas.drawPath(
    glass,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w * .05
      ..color = glassColor,
  );
  canvas.drawPath(
    glass,
    Paint()
      ..shader = Gradient.linear(
        f.at(0, 0),
        f.at(.07, 1),
        const [
          Color(0xFF142839),
          Color(0xFF42769C),
          Color(0xFF84C4E5),
          Color(0xFF326186),
          Color(0xFF0C1D35),
          Color(0xFF234369),
        ],
        const [0, .19, .32, .34, .76, 1],
      ),
  );
  for (final side in [0.0, 1.0]) {
    final near = side == 1;
    final edge = near ? .84 : .18;
    final outer = near ? .98 : .04;
    final pillar = Paint()
      ..color = color
      ..strokeWidth = w * .038;
    canvas.drawLine(f.at(.30, edge), f.at(.13, near ? .77 : .23), pillar);
    canvas.drawLine(f.at(.59, edge), f.at(.79, near ? .82 : .18), pillar);
    canvas.drawLine(
      f.at(.43, edge),
      f.at(.43, outer),
      pillar..color = tyreColor,
    );
    canvas.drawLine(
      f.at(.79, near ? .75 : .25),
      f.at(.925, near ? .68 : .32),
      Paint()
        ..color = const Color(0x660A1D39)
        ..strokeWidth = w * .016,
    );
    final mirror = f.box(.66, side - .042, .72, side + .052);
    fillRounded(canvas, mirror.translate(0, w * .022), tyreColor, w * .04);
    fillRounded(canvas, mirror, color, w * .04);
  }
  final top = f.box(.275, .145, .603, .815);
  fillRounded(canvas, top.translate(0, w * .046), outlineShadow, w * .095);
  paintShell(canvas, top, Radius.circular(w * .095), color);
  if (color == policeBodyColor) {
    _beacons(canvas, f, .48, w);
    fillRounded(canvas, f.box(.81, .39, .94, .61), policeBlue, w * .045);
  }
}

void _beacons(Canvas canvas, _Frame f, double u, double w) {
  fillRounded(canvas, f.box(u - .055, .18, u + .055, .82), tyreColor, w * .045);
  for (final (v, c) in [(.205, beaconRed), (.51, beaconBlue)]) {
    paintShell(
      canvas,
      f.box(u - .043, v, u + .043, v + .285),
      Radius.circular(w * .035),
      c,
    );
  }
}

void _bumper(Canvas canvas, Rect base, double w) {
  final strip = Rect.fromLTRB(
    base.left + w * .075,
    base.bottom - w * .075,
    base.right - w * .075,
    base.bottom - w * .012,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(strip, Radius.circular(w * .03)),
    Paint()
      ..shader = Gradient.linear(strip.topCenter, strip.bottomCenter, const [
        Color(0xFFF4F8FF),
        Color(0xFF8A9CB7),
      ]),
  );
}

/// A broad enamel roof with a narrow rolled edge leaves the arrow clear.
void _coach(Canvas canvas, _Frame f, VehicleKind kind, Color color, double w) {
  final roof = f.rect;
  final rim = RRect.fromRectAndRadius(roof, Radius.circular(w * .14));
  canvas.drawRRect(
    rim.shift(Offset(0, w * .034)),
    Paint()..color = shade(color, -.20),
  );
  canvas.drawRRect(
    rim,
    Paint()
      ..shader = Gradient.linear(
        roof.topCenter,
        roof.bottomCenter,
        [
          Color.lerp(color, white, .28)!,
          color,
          shade(color, -.025),
          shade(color, -.13),
        ],
        const [0, .13, .91, 1],
      ),
  );
  canvas.drawRRect(
    rim,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .025
      ..color = Color.lerp(color, glassColor, .42)!,
  );
  if (f.dir.isHorizontal) {
    // The windscreen wraps round the leading edge of the cab.
    final nose = w * .105 / roof.width;
    paintGlass(canvas, f.box(1 - nose, .11, 1, .89), w * .04);
  } else if (f.dir == Direction.north) {
    final nose = w * .19 / roof.height;
    paintGlass(canvas, f.box(1 - nose, .085, .993, .915), w * .06);
  }
  if (kind == VehicleKind.ambulance) {
    fillRounded(canvas, f.box(.42, .395, .68, .605), crossRed, w * .028);
    fillRounded(canvas, f.box(.502, .19, .598, .81), crossRed, w * .028);
    _beacons(canvas, f, .786, w);
  } else if (kind == VehicleKind.fireTruck) {
    fillRounded(canvas, f.box(.34, .23, .74, .77), outlineShadow, w * .05);
    final rail = Paint()
      ..color = steelColor
      ..strokeWidth = w * .042;
    for (var i = 0; i < 5; i++) {
      final u = .37 + .083 * i;
      canvas.drawLine(f.at(u, .30), f.at(u, .70), rail);
    }
    for (final v in [.29, .71]) {
      canvas.drawLine(
        f.at(.34, v),
        f.at(.74, v),
        rail
          ..color = white
          ..strokeWidth = w * .063,
      );
    }
    _beacons(canvas, f, .815, w);
  }
}

void _lights(Canvas canvas, _Frame f, double w) {
  for (final v in [.245, .755]) {
    for (final front in [true, false]) {
      // Lights on the near end are already on the vertical face.
      if (!f.dir.isHorizontal && front == (f.dir == Direction.south)) continue;
      final inset = w * .115 / f.rect.longestSide;
      final u = front ? 1 - inset : inset;
      final half = w * .039 / f.rect.longestSide;
      final lamp = f.box(u - half, v - .102, u + half, v + .102);
      fillRounded(canvas, lamp.inflate(w * .018), outlineShadow, w * .044);
      fillRounded(canvas, lamp, front ? headlightColor : beaconRed, w * .037);
    }
  }
}

// Direction arrow outline, as shares of its size (pointing east).
const double _arrowTail = 0.55;
const double _arrowShaft = 0.16;
const double _arrowNeck = 0.08;
const double _arrowHead = 0.36;
const double _arrowTip = 0.60;

void _paintArrow(Canvas canvas, Offset c, double size, Direction dir) {
  final angle = switch (dir) {
    Direction.east => 0.0,
    Direction.south => pi / 2,
    Direction.west => pi,
    Direction.north => -pi / 2,
  };
  final s = size;
  final path = Path()
    ..moveTo(-s * _arrowTail, -s * _arrowShaft)
    ..lineTo(s * _arrowNeck, -s * _arrowShaft)
    ..lineTo(s * _arrowNeck, -s * _arrowHead)
    ..lineTo(s * _arrowTip, 0)
    ..lineTo(s * _arrowNeck, s * _arrowHead)
    ..lineTo(s * _arrowNeck, s * _arrowShaft)
    ..lineTo(-s * _arrowTail, s * _arrowShaft)
    ..close();
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.rotate(angle);
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * .075
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xCC2E264A),
  );
  canvas.drawPath(path, Paint()..color = white);
  canvas.restore();
}
