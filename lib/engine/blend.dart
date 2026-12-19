import 'dart:math' as math;
import 'dart:typed_data';

import '../models/blend_mode.dart';
import 'pixels.dart';

class Blend {
  static void compositePixel(
    Uint8List dst,
    int i,
    int sr,
    int sg,
    int sb,
    double sa,
    KotaBlendMode mode,
  ) {
    if (sa <= 0) {
      return;
    }
    final dr = dst[i];
    final dg = dst[i + 1];
    final db = dst[i + 2];
    final blended = _blendRgb(sr / 255.0, sg / 255.0, sb / 255.0, dr / 255.0,
        dg / 255.0, db / 255.0, mode);
    srcOver(
      dst,
      i,
      clamp8(blended[0] * 255),
      clamp8(blended[1] * 255),
      clamp8(blended[2] * 255),
      sa,
    );
  }

  static List<double> _blendRgb(
    double sr,
    double sg,
    double sb,
    double dr,
    double dg,
    double db,
    KotaBlendMode mode,
  ) {
    switch (mode) {
      case KotaBlendMode.normal:
        return <double>[sr, sg, sb];
      case KotaBlendMode.multiply:
        return <double>[sr * dr, sg * dg, sb * db];
      case KotaBlendMode.screen:
        return <double>[
          1 - (1 - sr) * (1 - dr),
          1 - (1 - sg) * (1 - dg),
          1 - (1 - sb) * (1 - db),
        ];
      case KotaBlendMode.overlay:
        return <double>[_overlay(dr, sr), _overlay(dg, sg), _overlay(db, sb)];
      case KotaBlendMode.darken:
        return <double>[math.min(sr, dr), math.min(sg, dg), math.min(sb, db)];
      case KotaBlendMode.lighten:
        return <double>[math.max(sr, dr), math.max(sg, dg), math.max(sb, db)];
      case KotaBlendMode.colorDodge:
        return <double>[_dodge(dr, sr), _dodge(dg, sg), _dodge(db, sb)];
      case KotaBlendMode.colorBurn:
        return <double>[_burn(dr, sr), _burn(dg, sg), _burn(db, sb)];
      case KotaBlendMode.hardLight:
        return <double>[_overlay(sr, dr), _overlay(sg, dg), _overlay(sb, db)];
      case KotaBlendMode.softLight:
        return <double>[_soft(dr, sr), _soft(dg, sg), _soft(db, sb)];
      case KotaBlendMode.difference:
        return <double>[(sr - dr).abs(), (sg - dg).abs(), (sb - db).abs()];
      case KotaBlendMode.exclusion:
        return <double>[
          dr + sr - 2 * dr * sr,
          dg + sg - 2 * dg * sg,
          db + sb - 2 * db * sb,
        ];
      case KotaBlendMode.hue:
        return _setHsl(dr, dg, db, h: _rgbToHsl(sr, sg, sb)[0]);
      case KotaBlendMode.saturation:
        return _setHsl(dr, dg, db, s: _rgbToHsl(sr, sg, sb)[1]);
      case KotaBlendMode.color:
        final hsl = _rgbToHsl(sr, sg, sb);
        return _setHsl(dr, dg, db, h: hsl[0], s: hsl[1]);
      case KotaBlendMode.luminosity:
        return _setHsl(dr, dg, db, l: _rgbToHsl(sr, sg, sb)[2]);
    }
  }

  static double _overlay(double b, double s) =>
      b < 0.5 ? 2 * b * s : 1 - 2 * (1 - b) * (1 - s);

  static double _dodge(double b, double s) =>
      s >= 1 ? 1 : math.min(1, b / (1 - s));

  static double _burn(double b, double s) =>
      s <= 0 ? 0 : 1 - math.min(1, (1 - b) / s);

  static double _soft(double b, double s) {
    if (s < 0.5) {
      return b - (1 - 2 * s) * b * (1 - b);
    }
    final d = b < 0.25 ? ((16 * b - 12) * b + 4) * b : math.sqrt(b);
    return b + (2 * s - 1) * (d - b);
  }

  static List<double> _rgbToHsl(double r, double g, double b) {
    final max = math.max(r, math.max(g, b));
    final min = math.min(r, math.min(g, b));
    final l = (max + min) / 2;
    if (max == min) {
      return <double>[0, 0, l];
    }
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
    if (s == 0) {
      return <double>[l, l, l];
    }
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
    return <double>[
      hue2rgb(p, q, h + 1 / 3),
      hue2rgb(p, q, h),
      hue2rgb(p, q, h - 1 / 3),
    ];
  }

  static List<double> _setHsl(
    double r,
    double g,
    double b, {
    double? h,
    double? s,
    double? l,
  }) {
    final hsl = _rgbToHsl(r, g, b);
    return _hslToRgb(h ?? hsl[0], s ?? hsl[1], l ?? hsl[2]);
  }
}
