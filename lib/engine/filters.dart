import 'dart:math' as math;
import 'dart:typed_data';

import 'pixels.dart';

enum BlurKind { gaussian, motion, radial, surface }

class Filters {
  static void blur(Uint8List pixels, int w, int h, BlurKind kind, {double amount = 4, double angle = 0}) {
    switch (kind) {
      case BlurKind.gaussian:
        _gaussian(pixels, w, h, amount.round().clamp(1, 24));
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
    }
  }

  static void clarify(Uint8List pixels, int w, int h, {double amount = 0.6}) {
    final src = Uint8List.fromList(pixels);
    _gaussian(pixels, w, h, 2);
    for (var i = 0; i < pixels.length; i++) {
      final detail = src[i] - pixels[i];
      pixels[i] = clamp8(src[i] + detail * amount * 1.8);
    }
  }

  static void noise(Uint8List pixels, int w, int h, {double amount = 0.12, int seed = 7}) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final n = ((hashNoise(x, y, seed) / 0x7fffffff) * 2 - 1) * amount * 255;
        final i = (y * w + x) * 4;
        pixels[i] = clamp8(pixels[i] + n);
        pixels[i + 1] = clamp8(pixels[i + 1] + n);
        pixels[i + 2] = clamp8(pixels[i + 2] + n);
      }
    }
  }

  static void despeckle(Uint8List pixels, int w, int h) {
    final src = Uint8List.fromList(pixels);
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        for (var c = 0; c < 3; c++) {
          final vals = <int>[];
          for (var oy = -1; oy <= 1; oy++) {
            for (var ox = -1; ox <= 1; ox++) {
              vals.add(src[((y + oy) * w + x + ox) * 4 + c]);
            }
          }
          vals.sort();
          pixels[(y * w + x) * 4 + c] = vals[4];
        }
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

  static void _gaussian(Uint8List pixels, int w, int h, int radius) {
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
}
