import 'dart:math' as math;
import 'dart:typed_data';

import '../models/brush_preset.dart';
import 'pixels.dart';
import 'symmetry.dart';
import '../models/tools.dart';

class BrushEngine {
  static List<StrokePoint> stabilize(List<StrokePoint> points, double amount) {
    if (points.isEmpty || amount <= 0) {
      return points;
    }
    final out = <StrokePoint>[points.first];
    var x = points.first.x;
    var y = points.first.y;
    final pull = (1 - amount.clamp(0, 0.95));
    for (var i = 1; i < points.length; i++) {
      x += (points[i].x - x) * pull;
      y += (points[i].y - y) * pull;
      out.add(StrokePoint(x, y, pressure: points[i].pressure, tilt: points[i].tilt));
    }
    return out;
  }

  static void paintStroke({
    required Uint8List pixels,
    required int width,
    required int height,
    required List<StrokePoint> points,
    required BrushSettings settings,
    required int color,
    required bool erase,
    SymmetryMode symmetry = SymmetryMode.none,
    Uint8List? selection,
    Uint8List? mask,
  }) {
    if (points.isEmpty) {
      return;
    }
    final smoothed = stabilize(points, settings.stabilizer);
    final stamps = _spaced(smoothed, math.max(1.0, settings.size * settings.spacing));
    for (final point in stamps) {
      final copies = Symmetry.mirrorPoints(point, width, height, symmetry);
      for (final copy in copies) {
        stamp(
          pixels: pixels,
          width: width,
          height: height,
          x: copy.x,
          y: copy.y,
          pressure: copy.pressure,
          tilt: copy.tilt,
          settings: settings,
          color: color,
          erase: erase,
          selection: selection,
          mask: mask,
        );
      }
    }
  }

  static void stamp({
    required Uint8List pixels,
    required int width,
    required int height,
    required double x,
    required double y,
    required double pressure,
    required double tilt,
    required BrushSettings settings,
    required int color,
    required bool erase,
    Uint8List? selection,
    Uint8List? mask,
  }) {
    final rng = math.Random(settings.seed + x.round() * 13 + y.round() * 7);
    final jitter = 1 + (rng.nextDouble() * 2 - 1) * settings.sizeJitter;
    var radius = (settings.size * 0.5 * jitter).clamp(0.5, 512.0);
    if (settings.pressureSize) {
      radius *= (0.25 + 0.75 * pressure.clamp(0.05, 1));
    }
    final scatterX = (rng.nextDouble() * 2 - 1) * settings.scatter * settings.size;
    final scatterY = (rng.nextDouble() * 2 - 1) * settings.scatter * settings.size;
    final cx = x + scatterX;
    final cy = y + scatterY;
    final angle = (rng.nextDouble() * 2 - 1) * settings.angleJitter * math.pi + tilt * settings.tilt;
    final cosA = math.cos(angle);
    final sinA = math.sin(angle);
    final roundness = settings.roundness.clamp(0.15, 1.0);
    final hardness = settings.hardness.clamp(0.0, 1.0);
    var opacity = settings.opacity * settings.flow;
    if (settings.pressureOpacity) {
      opacity *= pressure.clamp(0.05, 1);
    }
    final cr = (color >> 16) & 0xFF;
    final cg = (color >> 8) & 0xFF;
    final cb = color & 0xFF;
    final minX = math.max(0, (cx - radius - 1).floor());
    final maxX = math.min(width - 1, (cx + radius + 1).ceil());
    final minY = math.max(0, (cy - radius - 1).floor());
    final maxY = math.min(height - 1, (cy + radius + 1).ceil());

    for (var py = minY; py <= maxY; py++) {
      for (var px = minX; px <= maxX; px++) {
        final dx = px + 0.5 - cx;
        final dy = py + 0.5 - cy;
        final lx = dx * cosA + dy * sinA;
        final ly = -dx * sinA + dy * cosA;
        final nx = lx / radius;
        final ny = ly / (radius * roundness);
        var distN = math.sqrt(nx * nx + ny * ny);
        if (settings.stampKind == StampKind.square) {
          distN = math.max(nx.abs(), ny.abs());
        }
        if (distN > 1) {
          continue;
        }
        var cover = _falloff(distN, hardness);
        if (settings.stampKind == StampKind.spray || settings.stampKind == StampKind.grain) {
          final n = valueNoise(px * 0.35, py * 0.35, settings.seed);
          cover *= 0.35 + 0.65 * n;
        }
        if (settings.stampKind == StampKind.bristle) {
          final bristle = (math.sin((lx * 1.7) + settings.seed) * 0.5 + 0.5);
          cover *= 0.45 + 0.55 * bristle;
        }
        if (settings.grain > 0) {
          cover *= 1 - settings.grain * (1 - valueNoise(px * 0.2, py * 0.2, settings.seed + 9));
        }
        if (settings.texture != null && settings.textureWidth > 0) {
          final tx = ((px / math.max(1, settings.size)) * settings.textureWidth).floor() %
              settings.textureWidth;
          final ty = ((py / math.max(1, settings.size)) * settings.textureHeight).floor() %
              settings.textureHeight;
          final ti = (ty * settings.textureWidth + tx) * 4;
          if (ti + 3 < settings.texture!.length) {
            cover *= settings.texture![ti + 3] / 255.0;
          }
        }
        if (settings.wetEdges) {
          cover *= 0.55 + 0.45 * distN;
        }
        var alpha = (cover * opacity).clamp(0.0, 1.0);
        final pi = py * width + px;
        if (selection != null) {
          alpha *= selection[pi] / 255.0;
        }
        if (mask != null) {
          alpha *= mask[pi] / 255.0;
        }
        if (alpha <= 0) {
          continue;
        }
        final i = pi * 4;
        if (erase) {
          final da = pixels[i + 3] / 255.0;
          pixels[i + 3] = clamp8(da * (1 - alpha) * 255);
        } else {
          srcOver(pixels, i, cr, cg, cb, alpha);
        }
      }
    }
  }

  static void smudge({
    required Uint8List pixels,
    required int width,
    required int height,
    required List<StrokePoint> points,
    required BrushSettings settings,
    Uint8List? selection,
  }) {
    if (points.length < 2) {
      return;
    }
    final src = Uint8List.fromList(pixels);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      stampSmudge(
        pixels: pixels,
        source: src,
        width: width,
        height: height,
        fromX: a.x,
        fromY: a.y,
        toX: b.x,
        toY: b.y,
        settings: settings,
        selection: selection,
      );
    }
  }

  static void stampSmudge({
    required Uint8List pixels,
    required Uint8List source,
    required int width,
    required int height,
    required double fromX,
    required double fromY,
    required double toX,
    required double toY,
    required BrushSettings settings,
    Uint8List? selection,
  }) {
    final radius = settings.size * 0.5;
    final minX = math.max(0, (toX - radius).floor());
    final maxX = math.min(width - 1, (toX + radius).ceil());
    final minY = math.max(0, (toY - radius).floor());
    final maxY = math.min(height - 1, (toY + radius).ceil());
    final dx = fromX - toX;
    final dy = fromY - toY;
    for (var y = minY; y <= maxY; y++) {
      for (var x = minX; x <= maxX; x++) {
        final d = dist(x + 0.5, y + 0.5, toX, toY) / radius;
        if (d > 1) continue;
        var cover = _falloff(d, settings.hardness) * settings.opacity * settings.flow;
        final pi = y * width + x;
        if (selection != null) cover *= selection[pi] / 255.0;
        final sx = (x + dx).round().clamp(0, width - 1);
        final sy = (y + dy).round().clamp(0, height - 1);
        final si = (sy * width + sx) * 4;
        final di = pi * 4;
        pixels[di] = clamp8(pixels[di] * (1 - cover) + source[si] * cover);
        pixels[di + 1] = clamp8(pixels[di + 1] * (1 - cover) + source[si + 1] * cover);
        pixels[di + 2] = clamp8(pixels[di + 2] * (1 - cover) + source[si + 2] * cover);
        pixels[di + 3] = clamp8(pixels[di + 3] * (1 - cover) + source[si + 3] * cover);
      }
    }
  }

  static double _falloff(double d, double hardness) {
    if (d <= hardness) {
      return 1;
    }
    final t = ((d - hardness) / math.max(0.0001, 1 - hardness)).clamp(0.0, 1.0);
    return 1 - t * t * (3 - 2 * t);
  }

  static List<StrokePoint> _spaced(List<StrokePoint> points, double spacing) {
    if (points.length == 1) {
      return points;
    }
    final out = <StrokePoint>[points.first];
    var carry = 0.0;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final d = dist(a.x, a.y, b.x, b.y);
      if (d <= 0) continue;
      var traveled = spacing - carry;
      while (traveled <= d) {
        final t = traveled / d;
        out.add(StrokePoint(
          a.x + (b.x - a.x) * t,
          a.y + (b.y - a.y) * t,
          pressure: a.pressure + (b.pressure - a.pressure) * t,
          tilt: a.tilt + (b.tilt - a.tilt) * t,
        ));
        traveled += spacing;
      }
      carry = d - (traveled - spacing);
    }
    out.add(points.last);
    return out;
  }
}
