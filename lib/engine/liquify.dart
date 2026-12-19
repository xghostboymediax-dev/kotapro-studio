import 'dart:math' as math;
import 'dart:typed_data';

import '../models/tools.dart';
import 'pixels.dart';

class Liquify {
  static void deform({
    required Uint8List pixels,
    required int width,
    required int height,
    required double cx,
    required double cy,
    required double radius,
    required double strength,
    required LiquifyMode mode,
    double dirX = 0,
    double dirY = 0,
    Uint8List? reconstructTo,
  }) {
    if (mode == LiquifyMode.reconstruct && reconstructTo != null) {
      _reconstruct(pixels, reconstructTo, width, height, cx, cy, radius, strength);
      return;
    }
    final src = Uint8List.fromList(pixels);
    final r = radius.clamp(2, 512).toDouble();
    final minX = math.max(0, (cx - r).floor());
    final maxX = math.min(width - 1, (cx + r).ceil());
    final minY = math.max(0, (cy - r).floor());
    final maxY = math.min(height - 1, (cy + r).ceil());
    final s = strength.clamp(-1.0, 1.0);

    for (var y = minY; y <= maxY; y++) {
      for (var x = minX; x <= maxX; x++) {
        final dx = x + 0.5 - cx;
        final dy = y + 0.5 - cy;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d > r) {
          continue;
        }
        final falloff = 1 - (d / r);
        final w = falloff * falloff * s;
        var sx = x.toDouble();
        var sy = y.toDouble();
        switch (mode) {
          case LiquifyMode.push:
            sx -= dirX * w * r * 0.35;
            sy -= dirY * w * r * 0.35;
            break;
          case LiquifyMode.pinch:
            sx = cx + dx * (1 + w * 0.65);
            sy = cy + dy * (1 + w * 0.65);
            break;
          case LiquifyMode.bloat:
            sx = cx + dx * (1 - w * 0.65);
            sy = cy + dy * (1 - w * 0.65);
            break;
          case LiquifyMode.twirl:
            final ang = w * 1.8;
            final cosA = math.cos(ang);
            final sinA = math.sin(ang);
            sx = cx + dx * cosA - dy * sinA;
            sy = cy + dx * sinA + dy * cosA;
            break;
          case LiquifyMode.reconstruct:
            break;
        }
        _sample(src, pixels, width, height, x, y, sx, sy);
      }
    }
  }

  static void _reconstruct(
    Uint8List pixels,
    Uint8List original,
    int width,
    int height,
    double cx,
    double cy,
    double radius,
    double strength,
  ) {
    final r = radius.clamp(2, 512).toDouble();
    final minX = math.max(0, (cx - r).floor());
    final maxX = math.min(width - 1, (cx + r).ceil());
    final minY = math.max(0, (cy - r).floor());
    final maxY = math.min(height - 1, (cy + r).ceil());
    final s = strength.abs().clamp(0.05, 1.0);
    for (var y = minY; y <= maxY; y++) {
      for (var x = minX; x <= maxX; x++) {
        final dx = x + 0.5 - cx;
        final dy = y + 0.5 - cy;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d > r) continue;
        final w = (1 - d / r) * s;
        final i = (y * width + x) * 4;
        for (var c = 0; c < 4; c++) {
          pixels[i + c] = clamp8(pixels[i + c] * (1 - w) + original[i + c] * w);
        }
      }
    }
  }

  static void _sample(
    Uint8List src,
    Uint8List dst,
    int width,
    int height,
    int x,
    int y,
    double sx,
    double sy,
  ) {
    final x0 = sx.floor().clamp(0, width - 1);
    final y0 = sy.floor().clamp(0, height - 1);
    final x1 = (x0 + 1).clamp(0, width - 1);
    final y1 = (y0 + 1).clamp(0, height - 1);
    final tx = (sx - x0).clamp(0.0, 1.0);
    final ty = (sy - y0).clamp(0.0, 1.0);
    final i00 = (y0 * width + x0) * 4;
    final i10 = (y0 * width + x1) * 4;
    final i01 = (y1 * width + x0) * 4;
    final i11 = (y1 * width + x1) * 4;
    final di = (y * width + x) * 4;
    for (var c = 0; c < 4; c++) {
      final a = src[i00 + c] + (src[i10 + c] - src[i00 + c]) * tx;
      final b = src[i01 + c] + (src[i11 + c] - src[i01 + c]) * tx;
      dst[di + c] = clamp8(a + (b - a) * ty);
    }
  }
}
