import 'dart:typed_data';

import '../models/brush_preset.dart';
import '../models/tools.dart';
import 'brush_engine.dart';
import 'filters.dart';
import 'liquify.dart';
import 'pixels.dart';

class Retouch {
  static void applyStroke({
    required Uint8List pixels,
    required int width,
    required int height,
    required List<StrokePoint> points,
    required BrushSettings settings,
    required RetouchKind kind,
    double liquifyStrength = 0.45,
    LiquifyMode liquifyMode = LiquifyMode.push,
  }) {
    if (points.isEmpty) return;
    switch (kind) {
      case RetouchKind.smooth:
        final copy = Uint8List.fromList(pixels);
        Filters.blur(copy, width, height, BlurKind.surface, amount: 3);
        _mixAlong(pixels, copy, width, height, points, settings, 0.55);
        break;
      case RetouchKind.heal:
        _heal(pixels, width, height, points, settings);
        break;
      case RetouchKind.brighten:
        _tone(pixels, width, height, points, settings, 18);
        break;
      case RetouchKind.detail:
        final copy = Uint8List.fromList(pixels);
        Filters.clarify(copy, width, height, amount: 0.7);
        _mixAlong(pixels, copy, width, height, points, settings, 0.7);
        break;
      case RetouchKind.reshape:
        for (var i = 1; i < points.length; i++) {
          Liquify.deform(
            pixels: pixels,
            width: width,
            height: height,
            cx: points[i].x,
            cy: points[i].y,
            radius: settings.size,
            strength: liquifyStrength,
            mode: liquifyMode,
            dirX: points[i].x - points[i - 1].x,
            dirY: points[i].y - points[i - 1].y,
          );
        }
        break;
    }
  }

  static void _mixAlong(
    Uint8List dst,
    Uint8List src,
    int w,
    int h,
    List<StrokePoint> points,
    BrushSettings settings,
    double amount,
  ) {
    for (final p in points) {
      BrushEngine.stamp(
        pixels: dst,
        width: w,
        height: h,
        x: p.x,
        y: p.y,
        pressure: p.pressure,
        tilt: p.tilt,
        settings: settings,
        color: 0x00000000,
        erase: false,
      );
      // stamp with transparent color is a no-op; mix manually
      _mixStamp(dst, src, w, h, p.x, p.y, settings.size * 0.5, amount * settings.opacity);
    }
  }

  static void _mixStamp(
    Uint8List dst,
    Uint8List src,
    int w,
    int h,
    double cx,
    double cy,
    double radius,
    double amount,
  ) {
    final minX = (cx - radius).floor().clamp(0, w - 1);
    final maxX = (cx + radius).ceil().clamp(0, w - 1);
    final minY = (cy - radius).floor().clamp(0, h - 1);
    final maxY = (cy + radius).ceil().clamp(0, h - 1);
    for (var y = minY; y <= maxY; y++) {
      for (var x = minX; x <= maxX; x++) {
        final d = dist(x + 0.5, y + 0.5, cx, cy) / radius;
        if (d > 1) continue;
        final t = (1 - d) * amount;
        final i = (y * w + x) * 4;
        dst[i] = clamp8(dst[i] * (1 - t) + src[i] * t);
        dst[i + 1] = clamp8(dst[i + 1] * (1 - t) + src[i + 1] * t);
        dst[i + 2] = clamp8(dst[i + 2] * (1 - t) + src[i + 2] * t);
      }
    }
  }

  static void _heal(
    Uint8List pixels,
    int w,
    int h,
    List<StrokePoint> points,
    BrushSettings settings,
  ) {
    for (final p in points) {
      final sx = (p.x + settings.size).round().clamp(0, w - 1);
      final sy = p.y.round().clamp(0, h - 1);
      final sample = (sy * w + sx) * 4;
      final sr = pixels[sample];
      final sg = pixels[sample + 1];
      final sb = pixels[sample + 2];
      _mixColor(pixels, w, h, p.x, p.y, settings.size * 0.5, sr, sg, sb, settings.opacity);
    }
  }

  static void _tone(
    Uint8List pixels,
    int w,
    int h,
    List<StrokePoint> points,
    BrushSettings settings,
    int delta,
  ) {
    for (final p in points) {
      final radius = settings.size * 0.5;
      final minX = (p.x - radius).floor().clamp(0, w - 1);
      final maxX = (p.x + radius).ceil().clamp(0, w - 1);
      final minY = (p.y - radius).floor().clamp(0, h - 1);
      final maxY = (p.y + radius).ceil().clamp(0, h - 1);
      for (var y = minY; y <= maxY; y++) {
        for (var x = minX; x <= maxX; x++) {
          final d = dist(x + 0.5, y + 0.5, p.x, p.y) / radius;
          if (d > 1) continue;
          final t = (1 - d) * settings.opacity;
          final i = (y * w + x) * 4;
          pixels[i] = clamp8(pixels[i] + delta * t);
          pixels[i + 1] = clamp8(pixels[i + 1] + delta * t);
          pixels[i + 2] = clamp8(pixels[i + 2] + delta * t);
        }
      }
    }
  }

  static void _mixColor(
    Uint8List pixels,
    int w,
    int h,
    double cx,
    double cy,
    double radius,
    int sr,
    int sg,
    int sb,
    double opacity,
  ) {
    final minX = (cx - radius).floor().clamp(0, w - 1);
    final maxX = (cx + radius).ceil().clamp(0, w - 1);
    final minY = (cy - radius).floor().clamp(0, h - 1);
    final maxY = (cy + radius).ceil().clamp(0, h - 1);
    for (var y = minY; y <= maxY; y++) {
      for (var x = minX; x <= maxX; x++) {
        final d = dist(x + 0.5, y + 0.5, cx, cy) / radius;
        if (d > 1) continue;
        final t = (1 - d) * opacity;
        final i = (y * w + x) * 4;
        pixels[i] = clamp8(pixels[i] * (1 - t) + sr * t);
        pixels[i + 1] = clamp8(pixels[i + 1] * (1 - t) + sg * t);
        pixels[i + 2] = clamp8(pixels[i + 2] * (1 - t) + sb * t);
      }
    }
  }
}
