import 'dart:math' as math;
import 'dart:typed_data';

import '../models/photo_settings.dart';
import 'filters.dart';
import 'pixels.dart';

class PhotoEngine {
  static void apply(Uint8List pixels, int w, int h, PhotoSettings s) {
    final lut = _curveLut(s.curveRgb);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        var r = pixels[i] / 255.0;
        var g = pixels[i + 1] / 255.0;
        var b = pixels[i + 2] / 255.0;

        final exp = math.pow(2.0, s.exposure).toDouble();
        r *= exp;
        g *= exp;
        b *= exp;

        r = (r - 0.5) * (1 + s.contrast) + 0.5;
        g = (g - 0.5) * (1 + s.contrast) + 0.5;
        b = (b - 0.5) * (1 + s.contrast) + 0.5;

        var lum = 0.2126 * r + 0.7152 * g + 0.0722 * b;
        final shadowMask = (1 - lum).clamp(0.0, 1.0);
        final highlightMask = lum.clamp(0.0, 1.0);
        r += s.shadows * 0.35 * shadowMask + s.highlights * 0.35 * highlightMask;
        g += s.shadows * 0.35 * shadowMask + s.highlights * 0.35 * highlightMask;
        b += s.shadows * 0.35 * shadowMask + s.highlights * 0.35 * highlightMask;

        r += s.warmth * 0.15;
        b -= s.warmth * 0.15;
        g += s.tint * 0.12;
        r -= s.tint * 0.06;
        b -= s.tint * 0.06;

        lum = 0.2126 * r + 0.7152 * g + 0.0722 * b;
        r = lum + (r - lum) * (1 + s.saturation);
        g = lum + (g - lum) * (1 + s.saturation);
        b = lum + (b - lum) * (1 + s.saturation);

        final maxc = math.max(r, math.max(g, b));
        final minc = math.min(r, math.min(g, b));
        final sat = maxc - minc;
        final vib = (1 - sat) * s.vibrance;
        r = lum + (r - lum) * (1 + vib);
        g = lum + (g - lum) * (1 + vib);
        b = lum + (b - lum) * (1 + vib);

        r = _applyLut(r, lut);
        g = _applyLut(g, lut);
        b = _applyLut(b, lut);

        final hsl = _rgbToHsl(r, g, b);
        final hh = (hsl[0] + s.hue / 360.0) % 1.0;
        final ss = clamp01(hsl[1] + s.hslSaturation);
        final ll = clamp01(hsl[2] + s.lightness);
        final rgb = _hslToRgb(hh < 0 ? hh + 1 : hh, ss, ll);
        r = rgb[0];
        g = rgb[1];
        b = rgb[2];

        if (s.vignette > 0) {
          final nx = (x / w) * 2 - 1;
          final ny = (y / h) * 2 - 1;
          final v = 1 - s.vignette * (nx * nx + ny * ny) * 0.65;
          r *= v;
          g *= v;
          b *= v;
        }

        pixels[i] = clamp8(r * 255);
        pixels[i + 1] = clamp8(g * 255);
        pixels[i + 2] = clamp8(b * 255);
      }
    }
    if (s.clarity != 0) {
      Filters.clarify(pixels, w, h, amount: s.clarity);
    }
  }

  static List<int> _curveLut(List<double> points) {
    final lut = List<int>.filled(256, 0);
    for (var i = 0; i < 256; i++) {
      final t = i / 255.0;
      final scaled = t * (points.length - 1);
      final i0 = scaled.floor().clamp(0, points.length - 1);
      final i1 = math.min(points.length - 1, i0 + 1);
      final f = scaled - i0;
      final v = points[i0] + (points[i1] - points[i0]) * f;
      lut[i] = clamp8(v * 255);
    }
    return lut;
  }

  static double _applyLut(double v, List<int> lut) {
    final i = clamp8(v * 255);
    return lut[i] / 255.0;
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

  static List<FilterPreset> looks() => <FilterPreset>[
        FilterPreset('Clean Pop', () => PhotoSettings(contrast: 0.12, vibrance: 0.18, clarity: 0.15)),
        FilterPreset('Soft Film', () => PhotoSettings(contrast: -0.08, highlights: -0.1, shadows: 0.12, warmth: 0.08)),
        FilterPreset('Cool Editorial', () => PhotoSettings(warmth: -0.16, contrast: 0.1, saturation: -0.05)),
        FilterPreset('Warm Portrait', () => PhotoSettings(warmth: 0.18, shadows: 0.08, vibrance: 0.1)),
        FilterPreset('Noir', () => PhotoSettings(saturation: -1, contrast: 0.25, vignette: 0.35)),
        FilterPreset('Fade Instant', () => PhotoSettings(contrast: -0.15, highlights: 0.1, shadows: 0.18, saturation: -0.12)),
        FilterPreset('Vivid Travel', () => PhotoSettings(vibrance: 0.28, clarity: 0.2, contrast: 0.08)),
        FilterPreset('Matte Clay', () => PhotoSettings(contrast: -0.05, shadows: 0.2, highlights: -0.12, warmth: 0.06)),
      ];
}
