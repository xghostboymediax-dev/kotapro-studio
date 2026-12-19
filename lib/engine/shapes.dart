import 'dart:math' as math;
import 'dart:typed_data';

import '../models/tools.dart';
import 'pixels.dart';

class Shapes {
  static void draw({
    required Uint8List pixels,
    required int width,
    required int height,
    required ShapeKind kind,
    required double x0,
    required double y0,
    required double x1,
    required double y1,
    required int color,
    double strokeWidth = 2,
    bool filled = false,
    int sides = 5,
  }) {
    switch (kind) {
      case ShapeKind.line:
        _line(pixels, width, height, x0, y0, x1, y1, color, strokeWidth);
        break;
      case ShapeKind.rectangle:
        if (filled) {
          _fillRect(pixels, width, height, x0, y0, x1, y1, color);
        } else {
          _line(pixels, width, height, x0, y0, x1, y0, color, strokeWidth);
          _line(pixels, width, height, x1, y0, x1, y1, color, strokeWidth);
          _line(pixels, width, height, x1, y1, x0, y1, color, strokeWidth);
          _line(pixels, width, height, x0, y1, x0, y0, color, strokeWidth);
        }
        break;
      case ShapeKind.ellipse:
        _ellipse(pixels, width, height, x0, y0, x1, y1, color, strokeWidth, filled);
        break;
      case ShapeKind.polygon:
        _polygon(pixels, width, height, x0, y0, x1, y1, color, strokeWidth, filled, sides);
        break;
    }
  }

  static void gradient({
    required Uint8List pixels,
    required int width,
    required int height,
    required double x0,
    required double y0,
    required double x1,
    required double y1,
    required int colorA,
    required int colorB,
    required GradientKind kind,
    Uint8List? selection,
  }) {
    final ar = (colorA >> 16) & 0xFF, ag = (colorA >> 8) & 0xFF, ab = colorA & 0xFF;
    final br = (colorB >> 16) & 0xFF, bg = (colorB >> 8) & 0xFF, bb = colorB & 0xFF;
    final dx = x1 - x0;
    final dy = y1 - y0;
    final len2 = dx * dx + dy * dy;
    final radius = math.sqrt(len2).clamp(1, 100000).toDouble();
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pi = y * width + x;
        if (selection != null && selection[pi] == 0) continue;
        double t;
        if (kind == GradientKind.linear) {
          t = len2 == 0 ? 0 : (((x - x0) * dx + (y - y0) * dy) / len2);
        } else {
          t = dist(x.toDouble(), y.toDouble(), x0, y0) / radius;
        }
        t = t.clamp(0.0, 1.0);
        final i = pi * 4;
        srcOver(
          pixels,
          i,
          clamp8(ar + (br - ar) * t),
          clamp8(ag + (bg - ag) * t),
          clamp8(ab + (bb - ab) * t),
          1,
        );
      }
    }
  }

  static void _plot(Uint8List pixels, int w, int h, int x, int y, int color, double alpha) {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    srcOver(
      pixels,
      (y * w + x) * 4,
      (color >> 16) & 0xFF,
      (color >> 8) & 0xFF,
      color & 0xFF,
      alpha,
    );
  }

  static void _line(
    Uint8List pixels,
    int w,
    int h,
    double x0,
    double y0,
    double x1,
    double y1,
    int color,
    double stroke,
  ) {
    final d = dist(x0, y0, x1, y1);
    final steps = math.max(1, d.ceil());
    final r = math.max(0.5, stroke / 2);
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = x0 + (x1 - x0) * t;
      final y = y0 + (y1 - y0) * t;
      final minX = (x - r).floor();
      final maxX = (x + r).ceil();
      final minY = (y - r).floor();
      final maxY = (y + r).ceil();
      for (var py = minY; py <= maxY; py++) {
        for (var px = minX; px <= maxX; px++) {
          final dd = dist(px + 0.5, py + 0.5, x, y);
          if (dd <= r) {
            _plot(pixels, w, h, px, py, color, (1 - dd / (r + 0.5)).clamp(0.2, 1));
          }
        }
      }
    }
  }

  static void _fillRect(
    Uint8List pixels,
    int w,
    int h,
    double x0,
    double y0,
    double x1,
    double y1,
    int color,
  ) {
    final left = math.min(x0, x1).floor().clamp(0, w - 1);
    final right = math.max(x0, x1).ceil().clamp(0, w - 1);
    final top = math.min(y0, y1).floor().clamp(0, h - 1);
    final bottom = math.max(y0, y1).ceil().clamp(0, h - 1);
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        _plot(pixels, w, h, x, y, color, 1);
      }
    }
  }

  static void _ellipse(
    Uint8List pixels,
    int w,
    int h,
    double x0,
    double y0,
    double x1,
    double y1,
    int color,
    double stroke,
    bool filled,
  ) {
    final cx = (x0 + x1) / 2;
    final cy = (y0 + y1) / 2;
    final rx = ((x1 - x0).abs() / 2).clamp(0.5, 10000).toDouble();
    final ry = ((y1 - y0).abs() / 2).clamp(0.5, 10000).toDouble();
    final minX = (cx - rx - stroke).floor();
    final maxX = (cx + rx + stroke).ceil();
    final minY = (cy - ry - stroke).floor();
    final maxY = (cy + ry + stroke).ceil();
    for (var y = minY; y <= maxY; y++) {
      for (var x = minX; x <= maxX; x++) {
        final nx = (x + 0.5 - cx) / rx;
        final ny = (y + 0.5 - cy) / ry;
        final d = math.sqrt(nx * nx + ny * ny);
        if (filled) {
          if (d <= 1) _plot(pixels, w, h, x, y, color, 1);
        } else {
          final edge = (d - 1).abs() * math.min(rx, ry);
          if (edge <= stroke / 2 + 0.5) {
            _plot(pixels, w, h, x, y, color, 1);
          }
        }
      }
    }
  }

  static void _polygon(
    Uint8List pixels,
    int w,
    int h,
    double x0,
    double y0,
    double x1,
    double y1,
    int color,
    double stroke,
    bool filled,
    int sides,
  ) {
    final cx = (x0 + x1) / 2;
    final cy = (y0 + y1) / 2;
    final rx = (x1 - x0).abs() / 2;
    final ry = (y1 - y0).abs() / 2;
    final pts = <List<double>>[];
    for (var i = 0; i < sides; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / sides;
      pts.add(<double>[cx + math.cos(a) * rx, cy + math.sin(a) * ry]);
    }
    if (filled) {
      final flat = <double>[];
      for (final p in pts) {
        flat.addAll(p);
      }
      // reuse scanline via even-odd
      final n = pts.length;
      final minY = pts.map((p) => p[1]).reduce(math.min).floor();
      final maxY = pts.map((p) => p[1]).reduce(math.max).ceil();
      for (var y = minY; y <= maxY; y++) {
        final xs = <double>[];
        for (var i = 0, j = n - 1; i < n; j = i++) {
          final yi = pts[i][1];
          final yj = pts[j][1];
          if ((yi > y) != (yj > y)) {
            xs.add(pts[i][0] + (y - yi) * (pts[j][0] - pts[i][0]) / ((yj - yi) == 0 ? 0.0001 : (yj - yi)));
          }
        }
        xs.sort();
        for (var k = 0; k + 1 < xs.length; k += 2) {
          for (var x = xs[k].ceil(); x <= xs[k + 1].floor(); x++) {
            _plot(pixels, w, h, x, y, color, 1);
          }
        }
      }
    }
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i];
      final b = pts[(i + 1) % pts.length];
      _line(pixels, w, h, a[0], a[1], b[0], b[1], color, stroke);
    }
  }
}
