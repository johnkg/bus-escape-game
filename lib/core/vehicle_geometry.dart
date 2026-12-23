import 'bus.dart';
import 'vehicle_kind.dart';

/// Reference units shared by the renderer and the exit rules. Grid cells
/// reserve placement space, but only the visible body obstructs traffic.
abstract final class VehicleGeometry {
  static const double pitch = 38;

  static ({double width, double height}) size(int length, bool horizontal) {
    final (across, along) = switch (length) {
      VehicleKind.sedanLength => (22.0, 44.0),
      VehicleKind.coasterLength => (horizontal ? 28.0 : 23.0, 43.0),
      _ => (horizontal ? 28.0 : 23.0, 62.0),
    };
    return horizontal
        ? (width: along, height: across)
        : (width: across, height: along);
  }

  static ({double x, double y, double width, double height}) bounds(Bus bus) {
    final horizontal = bus.dir.isHorizontal;
    final body = size(bus.length, horizontal);
    return (
      x: (bus.col + (horizontal ? bus.length : 1) / 2) * pitch,
      y: (bus.row + (horizontal ? 1 : bus.length) / 2) * pitch,
      width: body.width,
      height: body.height,
    );
  }
}
