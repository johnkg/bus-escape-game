import 'dart:math';
import 'dart:ui';

import '../core/core.dart';
import 'paint_helpers.dart';
import 'palette.dart';

/// How far the roof sits above the base, as a fraction of a cell.
const double vehicleDepthFactor = 0.17;

/// Clearance on each edge, as a share of the current cell size.
const double vehicleInset = .06;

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
  paintShell(canvas, roof, Radius.circular(radius.x * .87), color);
  if (car) {
    _car(canvas, f, color, w);
  } else {
    _coach(canvas, f, kind, color, w);
  }
  _lights(canvas, f, w);
  if (showArrow) {
    final position = switch (kind) {
      VehicleKind.policeCar || VehicleKind.ambulance => .24,
      VehicleKind.fireTruck => .21,
      VehicleKind.sedan => .45,
      _ => .5,
    };
    _paintArrow(canvas, f.at(position, .5), w * (car ? .56 : .61), dir);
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
      bottom - rise * .39,
    );
    fillRounded(canvas, band, sideWindowColor, w * .055);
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
        paintGlass(canvas, pane, w * .028);
      }
    }
    fillRounded(
      canvas,
      Rect.fromLTWH(band.left, band.bottom + w * .02, band.width, w * .032),
      const Color(0xAAFFFFFF),
      w * .012,
    );
  }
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
  final line = base.bottom - rise * .28;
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

void _coach(Canvas canvas, _Frame f, VehicleKind kind, Color color, double w) {
  final long = kind == VehicleKind.bus;
  final glassStart = long ? .944 : .892;
  if (f.dir != Direction.south) {
    paintGlass(canvas, f.box(glassStart, .055, .98, .945), w * .075);
  }
  for (final v in [.08, .92]) {
    canvas.drawLine(
      f.at(.065, v),
      f.at(glassStart - .03, v),
      Paint()
        ..color = const Color(0x66FFFFFF)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * .025,
    );
  }
  if (kind == VehicleKind.ambulance) {
    fillRounded(canvas, f.box(.42, .395, .68, .605), crossRed, w * .028);
    fillRounded(canvas, f.box(.502, .19, .598, .81), crossRed, w * .028);
    _beacons(canvas, f, .786, w);
  } else if (kind == VehicleKind.fireTruck) {
    fillRounded(canvas, f.box(.065, .23, .74, .77), outlineShadow, w * .05);
    final rail = Paint()
      ..color = steelColor
      ..strokeWidth = w * .042;
    for (var i = 0; i < 9; i++) {
      final u = .09 + .076 * i;
      canvas.drawLine(f.at(u, .30), f.at(u, .70), rail);
    }
    for (final v in [.29, .71]) {
      canvas.drawLine(
        f.at(.06, v),
        f.at(.74, v),
        rail
          ..color = white
          ..strokeWidth = w * .063,
      );
    }
    _beacons(canvas, f, .815, w);
  } else {
    // Recessed roof vents with a raised surround and shadowed louvers.
    final half = long ? .061 : .093;
    for (final u in [.19, .754]) {
      final vent = f.box(u - half, .235, u + half, .765);
      fillRounded(canvas, vent.translate(0, w * .04), outlineShadow, w * .068);
      paintShell(
        canvas,
        vent,
        Radius.circular(w * .068),
        Color.lerp(color, white, .27)!,
      );
      for (var i = -1; i <= 1; i++) {
        final x = u + i * half * .41;
        canvas.drawLine(
          f.at(x, .35),
          f.at(x, .65),
          Paint()
            ..strokeCap = StrokeCap.round
            ..color = const Color(0x880E2340)
            ..strokeWidth = w * .035,
        );
      }
    }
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
const double _arrowTail = 0.5;
const double _arrowShaft = 0.16;
const double _arrowNeck = 0.08;
const double _arrowHead = 0.36;
const double _arrowTip = 0.55;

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
      ..strokeWidth = size * .094
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xAA142548),
  );
  canvas.drawPath(path, Paint()..color = white);
  canvas.restore();
}
