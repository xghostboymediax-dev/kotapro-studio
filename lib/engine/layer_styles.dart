import 'dart:math' as math;
import 'dart:typed_data';

import '../models/blend_mode.dart';
import '../models/layer_style.dart';
import 'blend.dart';
import 'pixels.dart';
import 'texture_library.dart';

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
      case LayerStyleKind.texture:
        return _textureOverlay(src, w, h, style);
      case LayerStyleKind.colorOverlay:
        return _colorOverlay(src, w, h, style);
      case LayerStyleKind.gradientOverlay:
        return _gradientOverlay(src, w, h, style);
      case LayerStyleKind.patternOverlay:
        return _patternOverlay(src, w, h, style);
      case LayerStyleKind.stroke:
        return _stroke(src, w, h, style);
    }
  }

  static Uint8List _shadow(Uint8List src, int w, int h, LayerStyle style, {required bool inner}) {
    final alpha = _alpha(src, w, h);
    final choke = inner ? style.choke : style.spread;
    final radius = (style.size + choke).round().clamp(1, 48);
    final blurred = _boxBlur(alpha, w, h, radius);
    final rad = style.angle * math.pi / 180;
    final ox = (math.cos(rad) * style.distance).round();
    final oy = (math.sin(rad) * style.distance).round();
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
          final a = (blurred[sy * w + sx] / 255.0) * style.opacity;
          Blend.compositePixel(shadow, (y * w + x) * 4, cr, cg, cb, a, style.blendMode);
        }
      }
      for (var i = 0; i < src.length; i += 4) {
        srcOver(shadow, i, src[i], src[i + 1], src[i + 2], src[i + 3] / 255.0);
      }
      return shadow;
    }
    final out = Uint8List.fromList(src);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        if (src[i + 3] == 0) continue;
        final sx = (x - ox).clamp(0, w - 1);
        final sy = (y - oy).clamp(0, h - 1);
        final inv = 255 - blurred[sy * w + sx];
        final a = (inv / 255.0) * style.opacity * (src[i + 3] / 255.0);
        Blend.compositePixel(out, i, cr, cg, cb, a, style.blendMode);
      }
    }
    return out;
  }

  static Uint8List _glow(Uint8List src, int w, int h, LayerStyle style, {required bool inner}) {
    final alpha = _alpha(src, w, h);
    final extra = inner ? style.choke : style.spread;
    final blurred = _boxBlur(alpha, w, h, (style.size + extra).round().clamp(1, 48));
    final cr = (style.color >> 16) & 0xFF;
    final cg = (style.color >> 8) & 0xFF;
    final cb = style.color & 0xFF;
    if (!inner) {
      final glow = Uint8List(src.length);
      for (var p = 0; p < w * h; p++) {
        final a = (blurred[p] / 255.0) * style.opacity;
        Blend.compositePixel(glow, p * 4, cr, cg, cb, a, style.blendMode);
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
      Blend.compositePixel(out, i, cr, cg, cb, edge * style.opacity, style.blendMode);
    }
    return out;
  }

  static Uint8List _bevel(Uint8List src, int w, int h, LayerStyle style) {
    final out = Uint8List.fromList(src);
    final depth = style.size.clamp(1, 24);
    final dir = style.bevelDirection == BevelDirection.up ? 1.0 : -1.0;
    final soften = (style.softness * 4).round().clamp(0, 6);
    final alpha = soften == 0 ? _alpha(src, w, h) : _boxBlur(_alpha(src, w, h), w, h, soften);
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final i = (y * w + x) * 4;
        final a = src[i + 3];
        if (style.bevelStyle == BevelStyle.outerBevel) {
          if (a > 8) continue;
        } else if (a == 0) {
          continue;
        }
        final dx = alpha[y * w + x + 1] - alpha[y * w + x - 1];
        final dy = alpha[(y + 1) * w + x] - alpha[(y - 1) * w + x];
        var light = ((-dx - dy) / 255.0) * dir;
        if (style.bevelStyle == BevelStyle.pillowEmboss) {
          light = -light;
        }
        if (style.bevelStyle == BevelStyle.emboss && a == 0) {
          continue;
        }
        if (light > 0) {
          srcOver(out, i, 255, 255, 255, (light * depth / 16 * style.highlightOpacity).clamp(0, 1));
        } else {
          srcOver(out, i, 0, 0, 0, ((-light) * depth / 16 * style.shadowOpacity).clamp(0, 1));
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
      Blend.compositePixel(out, i, cr, cg, cb, style.opacity * (out[i + 3] / 255.0), style.blendMode);
    }
    return out;
  }

  static Uint8List _gradientOverlay(Uint8List src, int w, int h, LayerStyle style) {
    final out = Uint8List.fromList(src);
    var colorA = style.color;
    var colorB = style.colorB;
    if (style.gradientPreset != GradientPresetId.custom) {
      final pair = style.gradientPreset.colors;
      colorA = pair.$1;
      colorB = pair.$2;
    }
    if (style.reverseGradient) {
      final tmp = colorA;
      colorA = colorB;
      colorB = tmp;
    }
    final ar = (colorA >> 16) & 0xFF;
    final ag = (colorA >> 8) & 0xFF;
    final ab = colorA & 0xFF;
    final br = (colorB >> 16) & 0xFF;
    final bg = (colorB >> 8) & 0xFF;
    final bb = colorB & 0xFF;
    final rad = style.angle * math.pi / 180;
    final cx = (w - 1) / 2;
    final cy = (h - 1) / 2;
    final scale = style.gradientScale.clamp(0.1, 4.0);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        if (out[i + 3] == 0) continue;
        final nx = ((x - cx) / (w * scale)).clamp(-1.0, 1.0);
        final ny = ((y - cy) / (h * scale)).clamp(-1.0, 1.0);
        double t;
        switch (style.gradientStyle) {
          case GradientOverlayStyle.linear:
            t = ((nx * math.cos(rad) + ny * math.sin(rad)) + 1) / 2;
            break;
          case GradientOverlayStyle.radial:
            t = math.sqrt(nx * nx + ny * ny).clamp(0.0, 1.0);
            break;
          case GradientOverlayStyle.angle:
            t = ((math.atan2(ny, nx) + math.pi) / (2 * math.pi) + style.angle / 360) % 1.0;
            break;
          case GradientOverlayStyle.reflected:
            t = ((nx * math.cos(rad) + ny * math.sin(rad)).abs()).clamp(0.0, 1.0);
            break;
        }
        if (style.gradientPreset == GradientPresetId.rainbow) {
          final rgb = _hueRgb(t);
          Blend.compositePixel(
            out,
            i,
            rgb[0],
            rgb[1],
            rgb[2],
            style.opacity * (out[i + 3] / 255.0),
            style.blendMode,
          );
        } else {
          Blend.compositePixel(
            out,
            i,
            clamp8(ar + (br - ar) * t),
            clamp8(ag + (bg - ag) * t),
            clamp8(ab + (bb - ab) * t),
            style.opacity * (out[i + 3] / 255.0),
            style.blendMode,
          );
        }
      }
    }
    return out;
  }

  static Uint8List _textureOverlay(Uint8List src, int w, int h, LayerStyle style) {
    final sample = TextureLibrary.texture(style.textureId, customPng: style.customTextureBytes);
    return _sampleOverlay(
      src,
      w,
      h,
      sample,
      scale: style.textureScale,
      opacity: style.opacity,
      blendMode: style.blendMode,
      invert: style.invertTexture,
    );
  }

  static Uint8List _patternOverlay(Uint8List src, int w, int h, LayerStyle style) {
    final sample = TextureLibrary.pattern(style.patternId);
    return _sampleOverlay(
      src,
      w,
      h,
      sample,
      scale: style.patternScale,
      opacity: style.opacity,
      blendMode: style.blendMode,
      invert: false,
    );
  }

  static Uint8List _sampleOverlay(
    Uint8List src,
    int w,
    int h,
    TextureSample sample, {
    required double scale,
    required double opacity,
    required KotaBlendMode blendMode,
    required bool invert,
  }) {
    final out = Uint8List.fromList(src);
    final s = scale.clamp(0.15, 8.0);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        if (out[i + 3] == 0) continue;
        final tx = ((x / s).floor() % sample.width + sample.width) % sample.width;
        final ty = ((y / s).floor() % sample.height + sample.height) % sample.height;
        final si = (ty * sample.width + tx) * 4;
        var r = sample.pixels[si];
        var g = sample.pixels[si + 1];
        var b = sample.pixels[si + 2];
        if (invert) {
          r = 255 - r;
          g = 255 - g;
          b = 255 - b;
        }
        Blend.compositePixel(out, i, r, g, b, opacity * (out[i + 3] / 255.0), blendMode);
      }
    }
    return out;
  }

  static Uint8List _stroke(Uint8List src, int w, int h, LayerStyle style) {
    final radius = style.size.round().clamp(1, 32);
    final alpha = _alpha(src, w, h);
    final dilated = _dilate(alpha, w, h, radius);
    final eroded = _erode(alpha, w, h, radius);
    final out = Uint8List(src.length);
    final cr = (style.color >> 16) & 0xFF;
    final cg = (style.color >> 8) & 0xFF;
    final cb = style.color & 0xFF;
    for (var p = 0; p < w * h; p++) {
      final i = p * 4;
      var hit = false;
      switch (style.strokePosition) {
        case StrokePosition.outside:
          hit = dilated[p] > 0 && alpha[p] < 250;
          break;
        case StrokePosition.inside:
          hit = alpha[p] > 8 && eroded[p] < 250;
          break;
        case StrokePosition.center:
          hit = dilated[p] > 0 && eroded[p] < 250;
          break;
      }
      if (hit) {
        Blend.compositePixel(out, i, cr, cg, cb, style.opacity, style.blendMode);
      }
    }
    if (style.strokePosition == StrokePosition.inside) {
      for (var i = 0; i < src.length; i += 4) {
        if (src[i + 3] == 0) continue;
        srcOver(out, i, src[i], src[i + 1], src[i + 2], src[i + 3] / 255.0);
      }
      return out;
    }
    for (var i = 0; i < src.length; i += 4) {
      srcOver(out, i, src[i], src[i + 1], src[i + 2], src[i + 3] / 255.0);
    }
    return out;
  }

  static List<int> _hueRgb(double t) {
    final h = (t % 1.0) * 6;
    final x = (1 - ((h % 2) - 1).abs());
    double r = 0, g = 0, b = 0;
    if (h < 1) {
      r = 1;
      g = x;
    } else if (h < 2) {
      r = x;
      g = 1;
    } else if (h < 3) {
      g = 1;
      b = x;
    } else if (h < 4) {
      g = x;
      b = 1;
    } else if (h < 5) {
      r = x;
      b = 1;
    } else {
      r = 1;
      b = x;
    }
    return <int>[clamp8(r * 255), clamp8(g * 255), clamp8(b * 255)];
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

  static Uint8List _erode(Uint8List src, int w, int h, int radius) {
    final out = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var m = 255;
        for (var oy = -radius; oy <= radius; oy++) {
          for (var ox = -radius; ox <= radius; ox++) {
            if (ox * ox + oy * oy > radius * radius) continue;
            final xx = x + ox;
            final yy = y + oy;
            if (xx < 0 || yy < 0 || xx >= w || yy >= h) {
              m = 0;
              continue;
            }
            m = math.min(m, src[yy * w + xx]);
          }
        }
        out[y * w + x] = m;
      }
    }
    return out;
  }
}
