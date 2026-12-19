import 'dart:math' as math;
import 'dart:typed_data';

class Raster {
  Raster(this.width, this.height, [Uint8List? pixels])
      : pixels = pixels ?? Uint8List(width * height * 4);

  final int width;
  final int height;
  final Uint8List pixels;

  int index(int x, int y) => (y * width + x) * 4;

  bool contains(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;

  void clear([int r = 0, int g = 0, int b = 0, int a = 0]) {
    for (var i = 0; i < pixels.length; i += 4) {
      pixels[i] = r;
      pixels[i + 1] = g;
      pixels[i + 2] = b;
      pixels[i + 3] = a;
    }
  }

  Raster clone() => Raster(width, height, Uint8List.fromList(pixels));

  Uint8List premultiplied() {
    final out = Uint8List(pixels.length);
    for (var i = 0; i < pixels.length; i += 4) {
      final a = pixels[i + 3];
      out[i] = (pixels[i] * a / 255).round();
      out[i + 1] = (pixels[i + 1] * a / 255).round();
      out[i + 2] = (pixels[i + 2] * a / 255).round();
      out[i + 3] = a;
    }
    return out;
  }
}

int clamp8(num v) => v.round().clamp(0, 255);

double clamp01(double v) => v.clamp(0.0, 1.0);

double luminance(int r, int g, int b) => (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255.0;

int hashNoise(int x, int y, int seed) {
  var n = x * 374761393 + y * 668265263 + seed * 1274126177;
  n = (n ^ (n >> 13)) * 1274126177;
  n = n ^ (n >> 16);
  return n & 0x7fffffff;
}

double valueNoise(double x, double y, int seed) {
  final x0 = x.floor();
  final y0 = y.floor();
  final fx = x - x0;
  final fy = y - y0;
  double sample(int ix, int iy) => hashNoise(ix, iy, seed) / 0x7fffffff;
  final v00 = sample(x0, y0);
  final v10 = sample(x0 + 1, y0);
  final v01 = sample(x0, y0 + 1);
  final v11 = sample(x0 + 1, y0 + 1);
  final sx = fx * fx * (3 - 2 * fx);
  final sy = fy * fy * (3 - 2 * fy);
  final a = v00 + (v10 - v00) * sx;
  final b = v01 + (v11 - v01) * sx;
  return a + (b - a) * sy;
}

void srcOver(
  Uint8List dst,
  int i,
  int sr,
  int sg,
  int sb,
  double sa,
) {
  if (sa <= 0) {
    return;
  }
  final da = dst[i + 3] / 255.0;
  final outA = sa + da * (1 - sa);
  if (outA <= 0) {
    dst[i] = 0;
    dst[i + 1] = 0;
    dst[i + 2] = 0;
    dst[i + 3] = 0;
    return;
  }
  dst[i] = clamp8((sr * sa + dst[i] * da * (1 - sa)) / outA);
  dst[i + 1] = clamp8((sg * sa + dst[i + 1] * da * (1 - sa)) / outA);
  dst[i + 2] = clamp8((sb * sa + dst[i + 2] * da * (1 - sa)) / outA);
  dst[i + 3] = clamp8(outA * 255);
}

double dist(double x0, double y0, double x1, double y1) {
  final dx = x1 - x0;
  final dy = y1 - y0;
  return math.sqrt(dx * dx + dy * dy);
}
