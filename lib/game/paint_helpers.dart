import 'dart:ui';

import 'palette.dart';

/// Fills [rect] with [color], its corners rounded by [radius].
void fillRounded(Canvas canvas, Rect rect, Color color, double radius) =>
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)),
      Paint()..color = color,
    );

/// Tight contact shadow and softer cast shadow from the upper left light.
void paintGroundShadow(Canvas canvas, Rect body, Radius radius) {
  final size = body.shortestSide;
  final shape = RRect.fromRectAndRadius(body, radius);
  canvas.drawRRect(
    shape.shift(Offset(size * .055, size * .07)),
    Paint()
      ..color = const Color(0x66314766)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * .064),
  );
  canvas.drawRRect(
    shape.shift(Offset(0, size * .035)),
    Paint()..color = const Color(0x7712223A),
  );
}

/// The lower body wraps around each corner, with a dark sill at the bottom.
void paintChassis(Canvas canvas, Rect body, Radius radius, Color color) {
  final shape = RRect.fromRectAndRadius(body, radius);
  canvas.drawRRect(
    shape,
    Paint()
      ..shader = Gradient.linear(
        body.centerLeft,
        body.centerRight,
        [
          Color.lerp(color, glassColor, .68)!,
          color,
          shade(color, -.09),
          Color.lerp(color, glassColor, .7)!,
        ],
        const [0, .09, .89, 1],
      ),
  );
  canvas.drawRRect(
    shape,
    Paint()
      ..shader = Gradient.linear(
        body.topCenter,
        body.bottomCenter,
        const [Color(0x00132238), Color(0x25132238), Color(0xAA091325)],
        const [0, .87, 1],
      ),
  );
}

/// Starts a layer over [bounds] drawn at [opacity]; pair with
/// `canvas.restore()`.
void saveFadeLayer(Canvas canvas, Rect bounds, double opacity) =>
    canvas.saveLayer(bounds, Paint()..color = Color.fromRGBO(0, 0, 0, opacity));

/// A moulded shell with a rolled edge and a highlight facing the sky.
void paintShell(Canvas canvas, Rect rect, Radius corner, Color color) {
  final body = RRect.fromRectAndRadius(rect, corner);
  final vertical = rect.height > rect.width;
  final edge = rect.shortestSide * .045;
  canvas.drawRRect(
    body,
    Paint()
      ..shader = Gradient.linear(
        vertical ? rect.centerLeft : rect.topCenter,
        vertical ? rect.centerRight : rect.bottomCenter,
        [
          shade(color, -.07),
          Color.lerp(color, white, .43)!,
          color,
          color,
          shade(color, -.14),
        ],
        const [0, .09, .31, .74, 1],
      ),
  );
  canvas.drawRRect(
    body.deflate(edge),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = edge
      ..shader = Gradient.linear(
        rect.topLeft,
        rect.bottomRight,
        const [Color(0xCCFFFFFF), Color(0x22FFFFFF), Color(0x00203655)],
        const [0, .55, 1],
      ),
  );
}

/// Smoked glass with diagonal bands of reflected sky.
void paintGlass(Canvas canvas, Rect rect, double radius) {
  final pane = RRect.fromRectAndRadius(rect, Radius.circular(radius));
  canvas.drawRRect(pane, Paint()..color = glassColor);
  final inset = rect.shortestSide * .12;
  canvas.drawRRect(
    pane.deflate(inset),
    Paint()
      ..shader = Gradient.linear(
        rect.topLeft,
        rect.topLeft + Offset(rect.width * .82, rect.height * .55),
        const [
          Color(0xFF67CEE8),
          Color(0xFF3475A1),
          Color(0xFF94E4FB),
          Color(0xFF68BEDF),
          Color(0xFF28547C),
          Color(0xFF142945),
        ],
        const [0, .26, .27, .41, .42, 1],
      ),
  );
}
