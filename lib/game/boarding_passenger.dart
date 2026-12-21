import 'dart:math';
import 'dart:ui';

import 'package:flutter/animation.dart';

import 'layers.dart';
import 'passenger_painter.dart';
import 'symbols.dart';
import 'timed_effect.dart';

/// One passenger walking from the queue to a parked vehicle’s door.
class BoardingPassenger extends TimedEffect {
  BoardingPassenger({
    required this.from,
    required this.to,
    required this.colorIndex,
    required this.onArrived,
  }) : super(lifetime: walkSeconds, priority: Layer.boarding);

  /// How long the walk from the queue to the door takes.
  static const double walkSeconds = 0.34;

  /// Peak height of the little hop on the way.
  static const double _hop = 10;

  /// The color symbol rides along until the passenger is nearly seated.
  static const double _symbolUntil = 0.8;

  final Offset from;
  final Offset to;

  final int colorIndex;
  final VoidCallback onArrived;

  @override
  void onFinished() => onArrived();

  @override
  void render(Canvas canvas) {
    final u = progress;
    final p = Curves.easeInOutSine.transform(u);
    final pos = Offset.lerp(from, to, p)!.translate(0, -sin(pi * p) * _hop);
    // Disappear through the door over the last part of the walk.
    final scale =
        1 - Curves.easeIn.transform(((u - .65) / .35).clamp(0.0, 1.0));
    if (scale <= 0) return;
    paintPassenger(canvas, pos, colorIndex, scale: scale);
    if (game.showSymbols && u < _symbolUntil) {
      paintPersonSymbol(canvas, pos, colorIndex);
    }
  }
}
