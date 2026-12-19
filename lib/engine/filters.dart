import 'dart:math' as math;
import 'dart:typed_data';

import 'pixels.dart';

enum BlurKind { box, gaussian, motion, radial, surface, liquid, field }

enum NoiseKind { uniform, gaussian }

class Filters {
  static void blur(Uint8List pixels, int w, int h, BlurKind kind, {double amount = 4, double angle = 0}) {
    switch (kind) {
      case BlurKind.box:
        _box(pixels, w, h, amount.round().clamp(1, 24));
        break;
      case BlurKind.gaussian:
        _gaussian(pixels, w, h, amount.round().clamp(1, 32));
        break;
      case BlurKind.motion:
        _motion(pixels, w, h, amount.round().clamp(1, 32), angle);
        break;
      case BlurKind.radial:
        _radial(pixels, w, h, amount.clamp(1, 20));
        break;
      case BlurKind.surface:
        _surface(pixels, w, h, amount.round().clamp(1, 8));
        break;
      case BlurKind.liquid:
        liquidBlur(pixels, w, h, flow: 0.55, intensity: amount.clamp(1, 24));
        break;
      case BlurKind.field:
        fieldBlur(pixels, w, h, focusX: w / 2, focusY: h / 2, strength: amount.clamp(1, 24));
        break;
    }
  }

  /// Corel Photo X2-style Clarify: midtone local contrast without clipping
  /// highlights or shadows. [strength] is 1–10.
  static void clarify(Uint8List pixels, int w, int h, {double amount = 0.6, double? strength}) {
    final s = strength ?? (amount * 10).clamp(1, 10);
    final src = Uint8List.fromList(pixels);
    _gaussian(pixels, w, h, 2);
    final gain = 0.35 + (s / 10.0) * 1.55;
    for (var i = 0; i < pixels.length; i += 4) {
      for (var c = 0; c < 3; c++) {
        final original = src[i + c];
        final blurred = pixels[i + c];
        final detail = original - blurred;
        final lum = original / 255.0;
        final mid = 1.0 - ((lum - 0.5).abs() * 1.7).clamp(0.0, 1.0);
        final haze = (0.5 - lum).clamp(-0.25, 0.25) * (s / 10.0) * 18;
        pixels[i + c] = clamp8(original + detail * gain * mid + haze);
      }
      pixels[i + 3] = src[i + 3];
    }
  }

  static void unsharpMask(Uint8List pixels, int w, int h, {double amount = 0.8, double radius = 2}) {
    final src = Uint8List.fromList(pixels);
    _gaussian(pixels, w, h, radius.round().clamp(1, 12));
    for (var i = 0; i < pixels.length; i++) {
      final detail = src[i] - pixels[i];
      pixels[i] = clamp8(src[i] + detail * amount);
    }
  }

  static void noise(
    Uint8List pixels,
    int w,
    int h, {
    double amount = 0.12,
    int seed = 7,
    NoiseKind kind = NoiseKind.uniform,
    bool monochromatic = true,
  }) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        if (monochromatic) {
          final n = _noiseSample(x, y, seed, kind) * amount * 255;
          pixels[i] = clamp8(pixels[i] + n);
          pixels[i + 1] = clamp8(pixels[i + 1] + n);
          pixels[i + 2] = clamp8(pixels[i + 2] + n);
        } else {
          pixels[i] = clamp8(pixels[i] + _noiseSample(x, y, seed, kind) * amount * 255);
          pixels[i + 1] = clamp8(pixels[i + 1] + _noiseSample(x, y, seed + 19, kind) * amount * 255);
          pixels[i + 2] = clamp8(pixels[i + 2] + _noiseSample(x, y, seed + 41, kind) * amount * 255);
        }
      }
    }
  }

  static void reduceNoise(Uint8List pixels, int w, int h, {double amount = 0.45}) {
    final src = Uint8List.fromList(pixels);
    _surface(pixels, w, h, (1 + amount * 4).round().clamp(1, 6));
    final mix = amount.clamp(0.0, 1.0);
    for (var i = 0; i < pixels.length; i++) {
      pixels[i] = clamp8(src[i] * (1 - mix) + pixels[i] * mix);
    }
  }

  static void despeckle(
    Uint8List pixels,
    int w,
    int h, {
    double strength = 1,
    double threshold = 24,
  }) {
    final src = Uint8List.fromList(pixels);
    final passes = strength.round().clamp(1, 4);
    for (var pass = 0; pass < passes; pass++) {
      final current = pass == 0 ? src : Uint8List.fromList(pixels);
      for (var y = 1; y < h - 1; y++) {
        for (var x = 1; x < w - 1; x++) {
          for (var c = 0; c < 3; c++) {
            final vals = <int>[];
            for (var oy = -1; oy <= 1; oy++) {
              for (var ox = -1; ox <= 1; ox++) {
                vals.add(current[((y + oy) * w + x + ox) * 4 + c]);
              }
            }
            vals.sort();
            final median = vals[4];
            final original = current[(y * w + x) * 4 + c];
            if ((original - median).abs() >= threshold) {
              pixels[(y * w + x) * 4 + c] = median;
            } else {
              pixels[(y * w + x) * 4 + c] = original;
            }
          }
        }
      }
    }
  }

  static void liquidBlur(
    Uint8List pixels,
    int w,
    int h, {
    double flow = 0.55,
    double intensity = 8,
  }) {
    final src = Uint8List.fromList(pixels);
    final amp = intensity.clamp(1, 32);
    final warp = flow.clamp(0.0, 1.0);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final wx = math.sin((y / 18.0) + warp * 4) * amp * warp;
        final wy = math.cos((x / 16.0) + warp * 3) * amp * warp * 0.65;
        var r = 0, g = 0, b = 0, a = 0, n = 0;
        final steps = amp.round().clamp(2, 12);
        for (var k = -steps; k <= steps; k++) {
          final xx = (x + wx + k * (0.4 + warp)).round().clamp(0, w - 1);
          final yy = (y + wy + k * 0.15).round().clamp(0, h - 1);
          final i = (yy * w + xx) * 4;
          r += src[i];
          g += src[i + 1];
          b += src[i + 2];
          a += src[i + 3];
          n++;
        }
        final o = (y * w + x) * 4;
        pixels[o] = r ~/ n;
        pixels[o + 1] = g ~/ n;
        pixels[o + 2] = b ~/ n;
        pixels[o + 3] = a ~/ n;
      }
    }
  }

  static void fieldBlur(
    Uint8List pixels,
    int w,
    int h, {
    required double focusX,
    required double focusY,
    double strength = 8,
    double depth = 0.65,
  }) {
    final src = Uint8List.fromList(pixels);
    final maxR = strength.clamp(1, 28);
    final falloff = depth.clamp(0.05, 1.0);
    final maxDist = math.sqrt(w * w + h * h) * 0.5;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final dx = x - focusX;
        final dy = y - focusY;
        final t = (math.sqrt(dx * dx + dy * dy) / maxDist).clamp(0.0, 1.0);
        final radius = (t * falloff * maxR).round();
        if (radius <= 0) {
          final i = (y * w + x) * 4;
          pixels[i] = src[i];
          pixels[i + 1] = src[i + 1];
          pixels[i + 2] = src[i + 2];
          pixels[i + 3] = src[i + 3];
          continue;
        }
        var r = 0, g = 0, b = 0, a = 0, n = 0;
        for (var oy = -radius; oy <= radius; oy++) {
          for (var ox = -radius; ox <= radius; ox++) {
            if (ox * ox + oy * oy > radius * radius) continue;
            final xx = (x + ox).clamp(0, w - 1);
            final yy = (y + oy).clamp(0, h - 1);
            final i = (yy * w + xx) * 4;
            r += src[i];
            g += src[i + 1];
            b += src[i + 2];
            a += src[i + 3];
            n++;
          }
        }
        final o = (y * w + x) * 4;
        pixels[o] = r ~/ n;
        pixels[o + 1] = g ~/ n;
        pixels[o + 2] = b ~/ n;
        pixels[o + 3] = a ~/ n;
      }
    }
  }

  static void gradientMap(Uint8List pixels, int w, int h, int colorA, int colorB) {
    final ar = (colorA >> 16) & 0xFF, ag = (colorA >> 8) & 0xFF, ab = colorA & 0xFF;
    final br = (colorB >> 16) & 0xFF, bg = (colorB >> 8) & 0xFF, bb = colorB & 0xFF;
    for (var i = 0; i < pixels.length; i += 4) {
      final t = luminance(pixels[i], pixels[i + 1], pixels[i + 2]);
      pixels[i] = clamp8(ar + (br - ar) * t);
      pixels[i + 1] = clamp8(ag + (bg - ag) * t);
      pixels[i + 2] = clamp8(ab + (bb - ab) * t);
    }
  }

  static void levels(
    Uint8List pixels, {
    double black = 0,
    double white = 1,
    double gamma = 1,
  }) {
    final b = (black.clamp(0.0, 0.95) * 255);
    final wte = (white.clamp(0.05, 1.0) * 255);
    final span = math.max(1.0, wte - b);
    final g = gamma.clamp(0.1, 4.0);
    for (var i = 0; i < pixels.length; i += 4) {
      for (var c = 0; c < 3; c++) {
        var v = ((pixels[i + c] - b) / span).clamp(0.0, 1.0);
        v = math.pow(v, 1 / g).toDouble();
        pixels[i + c] = clamp8(v * 255);
      }
    }
  }

  static void hueSaturation(
    Uint8List pixels, {
    double hue = 0,
    double saturation = 0,
    double lightness = 0,
  }) {
    for (var i = 0; i < pixels.length; i += 4) {
      final hsl = _rgbToHsl(pixels[i] / 255.0, pixels[i + 1] / 255.0, pixels[i + 2] / 255.0);
      var hh = (hsl[0] + hue / 360.0) % 1.0;
      if (hh < 0) hh += 1;
      final ss = clamp01(hsl[1] + saturation);
      final ll = clamp01(hsl[2] + lightness);
      final rgb = _hslToRgb(hh, ss, ll);
      pixels[i] = clamp8(rgb[0] * 255);
      pixels[i + 1] = clamp8(rgb[1] * 255);
      pixels[i + 2] = clamp8(rgb[2] * 255);
    }
  }

  static void colorBalance(
    Uint8List pixels, {
    double cyanRed = 0,
    double magentaGreen = 0,
    double yellowBlue = 0,
  }) {
    for (var i = 0; i < pixels.length; i += 4) {
      pixels[i] = clamp8(pixels[i] + cyanRed * 64);
      pixels[i + 1] = clamp8(pixels[i + 1] + magentaGreen * 64);
      pixels[i + 2] = clamp8(pixels[i + 2] + yellowBlue * 64);
    }
  }

  static void invert(Uint8List pixels) {
    for (var i = 0; i < pixels.length; i += 4) {
      if (pixels[i + 3] == 0) continue;
      pixels[i] = 255 - pixels[i];
      pixels[i + 1] = 255 - pixels[i + 1];
      pixels[i + 2] = 255 - pixels[i + 2];
    }
  }

  static void desaturate(Uint8List pixels) {
    for (var i = 0; i < pixels.length; i += 4) {
      if (pixels[i + 3] == 0) continue;
      final y = clamp8(luminance(pixels[i], pixels[i + 1], pixels[i + 2]) * 255);
      pixels[i] = y;
      pixels[i + 1] = y;
      pixels[i + 2] = y;
    }
  }

  static void brightnessContrast(Uint8List pixels, {double brightness = 0, double contrast = 0}) {
    final c = (1 + contrast).clamp(0.0, 3.0);
    for (var i = 0; i < pixels.length; i += 4) {
      if (pixels[i + 3] == 0) continue;
      for (var ch = 0; ch < 3; ch++) {
        final v = ((pixels[i + ch] / 255.0 - 0.5) * c + 0.5 + brightness).clamp(0.0, 1.0);
        pixels[i + ch] = clamp8(v * 255);
      }
    }
  }

  static void autoContrast(Uint8List pixels) => autoTone(pixels);

  static void autoTone(Uint8List pixels) {
    var minV = 255, maxV = 0;
    for (var i = 0; i < pixels.length; i += 4) {
      if (pixels[i + 3] == 0) continue;
      final lum = ((pixels[i] + pixels[i + 1] + pixels[i + 2]) / 3).round();
      minV = math.min(minV, lum);
      maxV = math.max(maxV, lum);
    }
    if (maxV <= minV) return;
    levels(pixels, black: minV / 255.0, white: maxV / 255.0, gamma: 1);
  }

  static double _noiseSample(int x, int y, int seed, NoiseKind kind) {
    final u = (hashNoise(x, y, seed) / 0x7fffffff) * 2 - 1;
    if (kind == NoiseKind.uniform) {
      return u;
    }
    final v = (hashNoise(x + 13, y + 7, seed + 3) / 0x7fffffff) * 2 - 1;
    return (u + v) * 0.5;
  }

  static void _box(Uint8List pixels, int w, int h, int radius) {
    _separableAverage(pixels, w, h, radius);
  }

  static void _gaussian(Uint8List pixels, int w, int h, int radius) {
    _separableAverage(pixels, w, h, radius);
    if (radius > 1) {
      _separableAverage(pixels, w, h, math.max(1, radius ~/ 2));
    }
  }

  static void _separableAverage(Uint8List pixels, int w, int h, int radius) {
    final src = Uint8List.fromList(pixels);
    final tmp = Uint8List(pixels.length);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var r = 0, g = 0, b = 0, a = 0, n = 0;
        for (var k = -radius; k <= radius; k++) {
          final xx = (x + k).clamp(0, w - 1);
          final i = (y * w + xx) * 4;
          r += src[i];
          g += src[i + 1];
          b += src[i + 2];
          a += src[i + 3];
          n++;
        }
        final o = (y * w + x) * 4;
        tmp[o] = r ~/ n;
        tmp[o + 1] = g ~/ n;
        tmp[o + 2] = b ~/ n;
        tmp[o + 3] = a ~/ n;
      }
    }
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var r = 0, g = 0, b = 0, a = 0, n = 0;
        for (var k = -radius; k <= radius; k++) {
          final yy = (y + k).clamp(0, h - 1);
          final i = (yy * w + x) * 4;
          r += tmp[i];
          g += tmp[i + 1];
          b += tmp[i + 2];
          a += tmp[i + 3];
          n++;
        }
        final o = (y * w + x) * 4;
        pixels[o] = r ~/ n;
        pixels[o + 1] = g ~/ n;
        pixels[o + 2] = b ~/ n;
        pixels[o + 3] = a ~/ n;
      }
    }
  }

  static void _motion(Uint8List pixels, int w, int h, int radius, double angle) {
    final src = Uint8List.fromList(pixels);
    final dx = math.cos(angle);
    final dy = math.sin(angle);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var r = 0, g = 0, b = 0, a = 0, n = 0;
        for (var k = -radius; k <= radius; k++) {
          final xx = (x + dx * k).round().clamp(0, w - 1);
          final yy = (y + dy * k).round().clamp(0, h - 1);
          final i = (yy * w + xx) * 4;
          r += src[i];
          g += src[i + 1];
          b += src[i + 2];
          a += src[i + 3];
          n++;
        }
        final o = (y * w + x) * 4;
        pixels[o] = r ~/ n;
        pixels[o + 1] = g ~/ n;
        pixels[o + 2] = b ~/ n;
        pixels[o + 3] = a ~/ n;
      }
    }
  }

  static void _radial(Uint8List pixels, int w, int h, double amount) {
    final src = Uint8List.fromList(pixels);
    final cx = w / 2;
    final cy = h / 2;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var r = 0, g = 0, b = 0, a = 0, n = 0;
        for (var k = 0; k < 6; k++) {
          final t = 1 - (k / 6) * (amount / 20);
          final xx = (cx + (x - cx) * t).round().clamp(0, w - 1);
          final yy = (cy + (y - cy) * t).round().clamp(0, h - 1);
          final i = (yy * w + xx) * 4;
          r += src[i];
          g += src[i + 1];
          b += src[i + 2];
          a += src[i + 3];
          n++;
        }
        final o = (y * w + x) * 4;
        pixels[o] = r ~/ n;
        pixels[o + 1] = g ~/ n;
        pixels[o + 2] = b ~/ n;
        pixels[o + 3] = a ~/ n;
      }
    }
  }

  static void _surface(Uint8List pixels, int w, int h, int radius) {
    final src = Uint8List.fromList(pixels);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        var r = 0, g = 0, b = 0, a = 0, n = 0;
        for (var oy = -radius; oy <= radius; oy++) {
          for (var ox = -radius; ox <= radius; ox++) {
            final xx = (x + ox).clamp(0, w - 1);
            final yy = (y + oy).clamp(0, h - 1);
            final j = (yy * w + xx) * 4;
            final dr = (src[j] - src[i]).abs() + (src[j + 1] - src[i + 1]).abs() + (src[j + 2] - src[i + 2]).abs();
            if (dr > 48) continue;
            r += src[j];
            g += src[j + 1];
            b += src[j + 2];
            a += src[j + 3];
            n++;
          }
        }
        if (n == 0) continue;
        pixels[i] = r ~/ n;
        pixels[i + 1] = g ~/ n;
        pixels[i + 2] = b ~/ n;
        pixels[i + 3] = a ~/ n;
      }
    }
  }

  static List<double> _rgbToHsl(double r, double g, double b) {
    r = r.clamp(0.0, 1.0);
    g = g.clamp(0.0, 1.0);
    b = b.clamp(0.0, 1.0);
    final max = math.max(r, math.max(g, b));
    final min = math.min(r, math.min(g, b));
    final l = (max + min) / 2;
    if (max == min) return <double>[0, 0, l];
    final d = max - min;
    final s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
    double h;
    if (max == r) {
      h = (g - b) / d + (g < b ? 6 : 0);
    } else if (max == g) {
      h = (b - r) / d + 2;
    } else {
      h = (r - g) / d + 4;
    }
    return <double>[h / 6, s, l];
  }

  static List<double> _hslToRgb(double h, double s, double l) {
    if (s == 0) return <double>[l, l, l];
    double hue2rgb(double p, double q, double t) {
      var tt = t;
      if (tt < 0) tt += 1;
      if (tt > 1) tt -= 1;
      if (tt < 1 / 6) return p + (q - p) * 6 * tt;
      if (tt < 1 / 2) return q;
      if (tt < 2 / 3) return p + (q - p) * (2 / 3 - tt) * 6;
      return p;
    }

    final q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    final p = 2 * l - q;
    return <double>[hue2rgb(p, q, h + 1 / 3), hue2rgb(p, q, h), hue2rgb(p, q, h - 1 / 3)];
  }
}
