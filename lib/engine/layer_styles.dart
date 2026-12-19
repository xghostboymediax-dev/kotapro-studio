import 'dart:math' as math;
import 'dart:typed_data';

import '../models/layer_style.dart';
import 'pixels.dart';

class LayerStyleRenderer {
  /// Applies enabled styles in the exact user-chosen stack order.
  static Uint8List apply({
    required Uint8List pixels,
    required int width,
    required int height,
    required List<LayerStyle> styles,
  }) {
    var current = Uint8List.fromList(pixels);
    for (final style in styles) {
      if (!style.enabled) {
        continue;
      }
      current = _applyOne(current, width, height, style);
    }
    return current;
  }

  static List<LayerStyleKind> enabledOrder(List<LayerStyle> styles) =>
      styles.where((s) => s.enabled).map((s) => s.kind).toList();

  static Uint8List _applyOne(Uint8List src, int w, int h, LayerStyle style) {
    switch (style.kind) {
      case LayerStyleKind.dropShadow:
        return _shadow(src, w, h, style, inner: false);
      case LayerStyleKind.innerShadow:
        return _shadow(src, w, h, style, inner: true);
      case LayerStyleKind.outerGlow:
        return _glow(src, w, h, style, inner: false);
      case LayerStyleKind.innerGlow:
        return _glow(src, w, h, style, inner: true);
      case LayerStyleKind.bevelEmboss:
        return _bevel(src, w, h, style);
      case LayerStyleKind.colorOverlay:
        return _colorOverlay(src, w, h, style);
      case LayerStyleKind.gradientOverlay:
        return _gradientOverlay(src, w, h, style);
      case LayerStyleKind.stroke:
        return _stroke(src, w, h, style);
    }
  }

  static Uint8List _shadow(Uint8List src, int w, int h, LayerStyle style, {required bool inner}) {
    final alpha = _alpha(src, w, h);
    final blurred = _boxBlur(alpha, w, h, style.size.round().clamp(1, 32));
    final rad = style.angle * math.pi / 180;
    final ox = (math.cos(rad) * style.distance).round();
    final oy = (math.sin(rad) * style.distance).round();
    final out = Uint8List.fromList(src);
    final cr = (style.color >> 16) & 0xFF;
    final cg = (style.color >> 8) & 0xFF;
    final cb = style.color & 0xFF;
    if (!inner) {
      final shadow = Uint8List(src.length);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final sx = x - ox;
          final sy = y - oy;
          if (sx < 0 || sy < 0 || sx >= w || sy >= h) continue;
          final a = blurred[sy * w + sx] * style.opacity;
          final i = (y * w + x) * 4;
          shadow[i] = cr;
          shadow[i + 1] = cg;
          shadow[i + 2] = cb;
          shadow[i + 3] = clamp8(a);
        }
      }
      for (var i = 0; i < src.length; i += 4) {
        srcOver(shadow, i, src[i], src[i + 1], src[i + 2], src[i + 3] / 255.0);
      }
      return shadow;
    }
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        if (src[i + 3] == 0) continue;
        final sx = (x - ox).clamp(0, w - 1);
        final sy = (y - oy).clamp(0, h - 1);
        final inv = 255 - blurred[sy * w + sx];
        final a = (inv / 255.0) * style.opacity * (src[i + 3] / 255.0);
        srcOver(out, i, cr, cg, cb, a);
      }
    }
    return out;
  }

  static Uint8List _glow(Uint8List src, int w, int h, LayerStyle style, {required bool inner}) {
    final alpha = _alpha(src, w, h);
    final blurred = _boxBlur(alpha, w, h, style.size.round().clamp(1, 32));
    final cr = (style.color >> 16) & 0xFF;
    final cg = (style.color >> 8) & 0xFF;
    final cb = style.color & 0xFF;
    if (!inner) {
      final glow = Uint8List(src.length);
      for (var p = 0; p < w * h; p++) {
        final a = blurred[p] * style.opacity;
        final i = p * 4;
        glow[i] = cr;
        glow[i + 1] = cg;
        glow[i + 2] = cb;
        glow[i + 3] = clamp8(a);
      }
      for (var i = 0; i < src.length; i += 4) {
        srcOver(glow, i, src[i], src[i + 1], src[i + 2], src[i + 3] / 255.0);
      }
      return glow;
    }
    final out = Uint8List.fromList(src);
    for (var p = 0; p < w * h; p++) {
      final i = p * 4;
      if (src[i + 3] == 0) continue;
      final edge = (255 - blurred[p]) / 255.0;
      srcOver(out, i, cr, cg, cb, edge * style.opacity);
    }
    return out;
  }

  static Uint8List _bevel(Uint8List src, int w, int h, LayerStyle style) {
    final out = Uint8List.fromList(src);
    final depth = style.size.clamp(1, 16);
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final i = (y * w + x) * 4;
        if (src[i + 3] == 0) continue;
        final dx = src[((y) * w + x + 1) * 4 + 3] - src[((y) * w + x - 1) * 4 + 3];
        final dy = src[((y + 1) * w + x) * 4 + 3] - src[((y - 1) * w + x) * 4 + 3];
        final light = ((-dx - dy) / 255.0) * style.opacity;
        if (light > 0) {
          srcOver(out, i, 255, 255, 255, (light * depth / 16).clamp(0, 1));
        } else {
          srcOver(out, i, 0, 0, 0, ((-light) * depth / 16).clamp(0, 1));
        }
      }
    }
    return out;
  }

  static Uint8List _colorOverlay(Uint8List src, int w, int h, LayerStyle style) {
    final out = Uint8List.fromList(src);
    final cr = (style.color >> 16) & 0xFF;
    final cg = (style.color >> 8) & 0xFF;
    final cb = style.color & 0xFF;
    for (var i = 0; i < out.length; i += 4) {
      if (out[i + 3] == 0) continue;
      out[i] = clamp8(out[i] * (1 - style.opacity) + cr * style.opacity);
      out[i + 1] = clamp8(out[i + 1] * (1 - style.opacity) + cg * style.opacity);
      out[i + 2] = clamp8(out[i + 2] * (1 - style.opacity) + cb * style.opacity);
    }
    return out;
  }

  static Uint8List _gradientOverlay(Uint8List src, int w, int h, LayerStyle style) {
    final out = Uint8List.fromList(src);
    final ar = (style.color >> 16) & 0xFF;
    final ag = (style.color >> 8) & 0xFF;
    final ab = style.color & 0xFF;
    final br = (style.colorB >> 16) & 0xFF;
    final bg = (style.colorB >> 8) & 0xFF;
    final bb = style.colorB & 0xFF;
    for (var y = 0; y < h; y++) {
      final t = h <= 1 ? 0.0 : y / (h - 1);
      final r = clamp8(ar + (br - ar) * t);
      final g = clamp8(ag + (bg - ag) * t);
      final b = clamp8(ab + (bb - ab) * t);
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        if (out[i + 3] == 0) continue;
        out[i] = clamp8(out[i] * (1 - style.opacity) + r * style.opacity);
        out[i + 1] = clamp8(out[i + 1] * (1 - style.opacity) + g * style.opacity);
        out[i + 2] = clamp8(out[i + 2] * (1 - style.opacity) + b * style.opacity);
      }
    }
    return out;
  }

  static Uint8List _stroke(Uint8List src, int w, int h, LayerStyle style) {
    final radius = style.size.round().clamp(1, 24);
    final alpha = _alpha(src, w, h);
    final dilated = _dilate(alpha, w, h, radius);
    final out = Uint8List(src.length);
    final cr = (style.color >> 16) & 0xFF;
    final cg = (style.color >> 8) & 0xFF;
    final cb = style.color & 0xFF;
    for (var p = 0; p < w * h; p++) {
      final i = p * 4;
      if (dilated[p] > 0 && alpha[p] < 250) {
        out[i] = cr;
        out[i + 1] = cg;
        out[i + 2] = cb;
        out[i + 3] = clamp8(dilated[p] * style.opacity);
      }
    }
    for (var i = 0; i < src.length; i += 4) {
      srcOver(out, i, src[i], src[i + 1], src[i + 2], src[i + 3] / 255.0);
    }
    return out;
  }

  static Uint8List _alpha(Uint8List src, int w, int h) {
    final a = Uint8List(w * h);
    for (var p = 0; p < w * h; p++) {
      a[p] = src[p * 4 + 3];
    }
    return a;
  }

  static Uint8List _boxBlur(Uint8List src, int w, int h, int radius) {
    final tmp = Uint8List(w * h);
    final out = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var sum = 0;
        var n = 0;
        for (var k = -radius; k <= radius; k++) {
          final xx = (x + k).clamp(0, w - 1);
          sum += src[y * w + xx];
          n++;
        }
        tmp[y * w + x] = (sum / n).round();
      }
    }
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var sum = 0;
        var n = 0;
        for (var k = -radius; k <= radius; k++) {
          final yy = (y + k).clamp(0, h - 1);
          sum += tmp[yy * w + x];
          n++;
        }
        out[y * w + x] = (sum / n).round();
      }
    }
    return out;
  }

  static Uint8List _dilate(Uint8List src, int w, int h, int radius) {
    final out = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var m = 0;
        for (var oy = -radius; oy <= radius; oy++) {
          for (var ox = -radius; ox <= radius; ox++) {
            if (ox * ox + oy * oy > radius * radius) continue;
            final xx = x + ox;
            final yy = y + oy;
            if (xx < 0 || yy < 0 || xx >= w || yy >= h) continue;
            m = math.max(m, src[yy * w + xx]);
          }
        }
        out[y * w + x] = m;
      }
    }
    return out;
  }
}
