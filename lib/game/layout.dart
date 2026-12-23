import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../core/vehicle_geometry.dart';

/// Fixed design-space geometry (390x844 portrait).
///
/// Top to bottom: building and HUD, passenger queue, road with the loading
/// lane, the jam, then the booster bar (a Flutter overlay).
class GameLayout {
  GameLayout({
    required this.rows,
    required this.cols,
    required this.laneSlots,
    required this.lockedSlots,
  });

  static const double width = 390;
  static const double height = 844;

  final int rows;
  final int cols;

  /// Open lane slots. Mutable: unlocking a slot adds one mid-level.
  int laneSlots;

  /// Locked placeholders still to unlock, drawn after the open slots.
  int lockedSlots;

  // Queue: starts at the front (left), runs right, then up to the door.
  static const Offset queueFront = Offset(116, 206);
  static const double queueSpacing = 17;
  static const double queueRightX = 304;
  static const double doorY = 138;

  /// How many people fit on the queue path.
  static int get queueVisible =>
      ((queueRightX - queueFront.dx) +
              (queueFront.dy - doorY - _doorClearance)) ~/
          queueSpacing +
      1;

  /// Nobody is drawn closer than this to the depot door.
  static const double _doorClearance = 8;

  /// Maximum grid width.
  static const double contentWidth = 350;

  static const double roadTop = 222;
  static const double laneTop = 235;
  static const double boosterTop = 768;
  static const double _gridBottom = boosterTop - 20;
  static const double _laneGap = 37;
  // Reference dimensions converted from a 590-wide portrait to 390 units.
  static const double laneHeight = 56;
  static const double laneWidth = 30;
  static const double bayPitch = 35;
  static const double bayAngle = -25 * pi / 180;
  static const double roadHeight = laneTop + laneHeight + 25 - roadTop;
  static const double driveY = laneTop + laneHeight + 11;
  static const double jamTop = laneTop + laneHeight + _laneGap;
  static const double jamHeight = _gridBottom - jamTop;

  late final double cellSize = min(
    min(contentWidth / cols, VehicleGeometry.pitch),
    jamHeight / rows,
  );

  late final Vector2 gridOrigin = Vector2(
    (width - cols * cellSize) / 2,
    jamTop + (jamHeight - rows * cellSize) / 2,
  );
  late final Rect gridRect = Rect.fromLTWH(
    gridOrigin.x,
    gridOrigin.y,
    cols * cellSize,
    rows * cellSize,
  );

  int get slotCount => laneSlots + lockedSlots;

  /// Unrotated bounds. The bay, vehicle and tap target share a pivot.
  Rect laneSlotRect(int slot) => Rect.fromCenter(
    center: Offset(
      width / 2 + (slot - (slotCount - 1) / 2) * bayPitch,
      laneTop + laneHeight / 2,
    ),
    width: laneWidth,
    height: laneHeight,
  );

  /// The square of jam cell ([row], [col]).
  Rect cellRect(int row, int col) => Rect.fromLTWH(
    gridOrigin.x + col * cellSize,
    gridOrigin.y + row * cellSize,
    cellSize,
    cellSize,
  );

  /// Where the [i]-th waiting passenger stands (0 = front).
  Offset queuePoint(int i) {
    final d = i * queueSpacing;
    final row = queueRightX - queueFront.dx;
    if (d <= row) return Offset(queueFront.dx + d, queueFront.dy);
    return Offset(queueRightX, queueFront.dy - (d - row));
  }
}
