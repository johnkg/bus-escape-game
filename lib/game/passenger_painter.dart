import 'dart:math';
import 'dart:ui';

import '../core/core.dart';
import 'paint_helpers.dart';
import 'palette.dart';

/// Passenger figure dimensions at scale 1, in pixels, measured from the
/// centre of the body.
abstract final class _Person {
  static const double headRise = 5.5;
  static const double headRadius = 5;
  static const double faceRadius = 4.2;
  // Police cap (crown and peak) and badge.
  static const double capRise = 3.2;
  static const double capWidth = 10;
  static const double capHeight = 4.2;
  static const double capRadius = 2;
  static const double peakRise = 1.2;
  static const double peakWidth = 11;
  static const double peakHeight = 1.6;
  static const double peakRadius = 1;
  static const Offset badge = Offset(2.5, 2.5);
  static const double badgeRadius = 1.3;

  // Paramedic cap and firefighter helmet: a half dome over the head.
  static const double domeRise = 0.6;
  static const double domeWidth = 11;
  static const double domeHeight = 10;
  static const double crossRise = 3;
  static const double crossArm = 1.6;
  static const double crossWidth = 1.3;
  static const double helmetBandRise = 0.5;
  static const double helmetBandWidth = 12;
  static const double helmetBandHeight = 1.4;
  static const double helmetBandRadius = 0.7;

  // Chest band (paramedic red, firefighter reflective yellow).
  static const double bandDrop = 5.5;
  static const double bandWidth = 11;
  static const double bandHeight = 2;
  static const double bandRadius = 0.8;
}

/// A little passenger standing at [c] (center of the body). Ordinary
/// passengers wear colorful suits; police wear a cap and a badge,
/// paramedics a white cap with a red cross, firefighters a helmet and a
/// reflective stripe.
void paintPassenger(
  Canvas canvas,
  Offset c,
  int colorIndex, {
  double scale = 1,
}) {
  if (!isServiceColor(colorIndex)) {
    _paintPerson(canvas, c, colorFor(colorIndex), scale: scale);
    return;
  }
  final police = colorIndex == policeColor;
  final paramedic = colorIndex == ambulanceColor;
  final bodyColor = police
      ? policeBlue
      : paramedic
      ? paramedicTeal
      : firefighterCoat;
  _paintPerson(canvas, c, bodyColor, scale: scale);
  final head = c.translate(0, -_Person.headRise * scale);
  canvas.drawCircle(
    head,
    _Person.faceRadius * scale,
    Paint()..color = skinColor,
  );
  _eyes(canvas, head, scale);
  if (police) {
    // Cap with a peak and a gold badge.
    fillRounded(
      canvas,
      Rect.fromCenter(
        center: head.translate(0, -_Person.capRise * scale),
        width: _Person.capWidth * scale,
        height: _Person.capHeight * scale,
      ),
      policeCapColor,
      _Person.capRadius * scale,
    );
    fillRounded(
      canvas,
      Rect.fromCenter(
        center: head.translate(0, -_Person.peakRise * scale),
        width: _Person.peakWidth * scale,
        height: _Person.peakHeight * scale,
      ),
      policeCapColor,
      _Person.peakRadius * scale,
    );
    canvas.drawCircle(
      c + _Person.badge * scale,
      _Person.badgeRadius * scale,
      Paint()..color = hiVisYellow,
    );
  } else if (paramedic) {
    // White cap with a small red cross, and a red band on the chest.
    _paintDome(canvas, head, scale, white);
    final cap = head.translate(0, -_Person.crossRise * scale);
    final arm = _Person.crossArm * scale;
    final cross = Paint()
      ..color = crossRed
      ..strokeWidth = _Person.crossWidth * scale;
    canvas.drawLine(cap.translate(-arm, 0), cap.translate(arm, 0), cross);
    canvas.drawLine(cap.translate(0, -arm), cap.translate(0, arm), cross);
    _paintChestBand(canvas, c, scale, crossRed);
  } else {
    // Helmet and reflective stripe.
    _paintDome(canvas, head, scale, hiVisYellow);
    fillRounded(
      canvas,
      Rect.fromCenter(
        center: head.translate(0, -_Person.helmetBandRise * scale),
        width: _Person.helmetBandWidth * scale,
        height: _Person.helmetBandHeight * scale,
      ),
      crossRed,
      _Person.helmetBandRadius * scale,
    );
    _paintChestBand(canvas, c, scale, hiVisYellow);
  }
}

void _paintDome(Canvas canvas, Offset head, double scale, Color color) =>
    canvas.drawArc(
      Rect.fromCenter(
        center: head.translate(0, -_Person.domeRise * scale),
        width: _Person.domeWidth * scale,
        height: _Person.domeHeight * scale,
      ),
      pi,
      pi,
      true,
      Paint()..color = color,
    );

void _paintChestBand(Canvas canvas, Offset c, double scale, Color color) =>
    fillRounded(
      canvas,
      Rect.fromCenter(
        center: c.translate(0, _Person.bandDrop * scale),
        width: _Person.bandWidth * scale,
        height: _Person.bandHeight * scale,
      ),
      color,
      _Person.bandRadius * scale,
    );

void _eyes(Canvas canvas, Offset head, double scale) {
  for (final side in [-1, 1]) {
    final eye = head.translate(side * 1.65 * scale, 1.1 * scale);
    canvas.drawCircle(eye, 1.05 * scale, Paint()..color = white);
    canvas.drawCircle(
      eye.translate(0, .15 * scale),
      .78 * scale,
      Paint()..color = glassColor,
    );
  }
}

/// Draw in local coordinates so seated and moving figures stay in proportion.
void _paintPerson(Canvas canvas, Offset c, Color color, {double scale = 1}) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(scale);
  final dark = shade(color, -.19);
  canvas.drawOval(
    const Rect.fromLTWH(-6, 8, 12, 3),
    Paint()..color = shadowColor,
  );
  for (final side in [-1, 1]) {
    fillRounded(
      canvas,
      Rect.fromCenter(center: Offset(side * 2.4, 8), width: 4, height: 5),
      dark,
      2,
    );
    fillRounded(
      canvas,
      Rect.fromCenter(center: Offset(side * 4.5, 3), width: 3.4, height: 6.5),
      shade(color, -.08),
      1.7,
    );
  }
  paintShell(
    canvas,
    const Rect.fromLTWH(-4.5, -2, 9, 10),
    const Radius.circular(4),
    color,
  );
  paintPassengerHead(canvas, const Offset(0, -_Person.headRise), color, 1);
  canvas.restore();
}

/// A seated passenger seen through the open roof.
void paintPassengerHead(
  Canvas canvas,
  Offset center,
  Color color,
  double scale,
) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  const head = Offset.zero;
  final dark = shade(color, -.19);
  final light = Color.lerp(color, white, .58)!;
  canvas.drawCircle(
    head.translate(0, .45),
    _Person.headRadius + .55,
    Paint()..color = dark,
  );
  canvas.drawCircle(
    head,
    _Person.headRadius + .35,
    Paint()
      ..shader = Gradient.radial(
        head.translate(-1.8, -2.8),
        8,
        [light, color, dark],
        const [0, .52, 1],
      ),
  );
  canvas.drawOval(
    const Rect.fromLTWH(-3, -3.9, 3.2, 1.5),
    Paint()..color = const Color(0xAAFFFFFF),
  );
  _eyes(canvas, head, 1);
  canvas.restore();
}
