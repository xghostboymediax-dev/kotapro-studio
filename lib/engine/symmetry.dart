import 'dart:math' as math;

import '../models/brush_preset.dart';
import '../models/tools.dart';

class Symmetry {
  static List<StrokePoint> mirrorPoints(
    StrokePoint point,
    int width,
    int height,
    SymmetryMode mode,
  ) {
    switch (mode) {
      case SymmetryMode.none:
        return <StrokePoint>[point];
      case SymmetryMode.vertical:
        return <StrokePoint>[
          point,
          StrokePoint(width - point.x, point.y, pressure: point.pressure, tilt: point.tilt),
        ];
      case SymmetryMode.horizontal:
        return <StrokePoint>[
          point,
          StrokePoint(point.x, height - point.y, pressure: point.pressure, tilt: point.tilt),
        ];
      case SymmetryMode.quad:
        return <StrokePoint>[
          point,
          StrokePoint(width - point.x, point.y, pressure: point.pressure, tilt: point.tilt),
          StrokePoint(point.x, height - point.y, pressure: point.pressure, tilt: point.tilt),
          StrokePoint(width - point.x, height - point.y,
              pressure: point.pressure, tilt: point.tilt),
        ];
      case SymmetryMode.radial:
        final cx = width / 2;
        final cy = height / 2;
        final dx = point.x - cx;
        final dy = point.y - cy;
        final out = <StrokePoint>[];
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final rx = dx * math.cos(a) - dy * math.sin(a);
          final ry = dx * math.sin(a) + dy * math.cos(a);
          out.add(StrokePoint(cx + rx, cy + ry, pressure: point.pressure, tilt: point.tilt));
        }
        return out;
    }
  }
}
