import 'dart:typed_data';

class FloodFill {
  static void fill({
    required Uint8List pixels,
    required int width,
    required int height,
    required int x,
    required int y,
    required int color,
    int tolerance = 24,
    Uint8List? selection,
  }) {
    if (x < 0 || y < 0 || x >= width || y >= height) {
      return;
    }
    final start = (y * width + x) * 4;
    final tr = pixels[start];
    final tg = pixels[start + 1];
    final tb = pixels[start + 2];
    final ta = pixels[start + 3];
    final cr = (color >> 16) & 0xFF;
    final cg = (color >> 8) & 0xFF;
    final cb = color & 0xFF;
    final ca = (color >> 24) & 0xFF;
    if (tr == cr && tg == cg && tb == cb && ta == ca) {
      return;
    }
    final visited = Uint8List(width * height);
    final stack = <int>[x, y];
    while (stack.isNotEmpty) {
      final cy = stack.removeLast();
      final cx = stack.removeLast();
      if (cx < 0 || cy < 0 || cx >= width || cy >= height) {
        continue;
      }
      final pi = cy * width + cx;
      if (visited[pi] == 1) {
        continue;
      }
      visited[pi] = 1;
      if (selection != null && selection[pi] < 8) {
        continue;
      }
      final i = pi * 4;
      if (!_match(pixels[i], pixels[i + 1], pixels[i + 2], pixels[i + 3], tr, tg, tb, ta, tolerance)) {
        continue;
      }
      pixels[i] = cr;
      pixels[i + 1] = cg;
      pixels[i + 2] = cb;
      pixels[i + 3] = ca == 0 ? 255 : ca;
      stack
        ..add(cx + 1)
        ..add(cy)
        ..add(cx - 1)
        ..add(cy)
        ..add(cx)
        ..add(cy + 1)
        ..add(cx)
        ..add(cy - 1);
    }
  }

  static bool _match(int r, int g, int b, int a, int tr, int tg, int tb, int ta, int tol) {
    return (r - tr).abs() <= tol &&
        (g - tg).abs() <= tol &&
        (b - tb).abs() <= tol &&
        (a - ta).abs() <= tol;
  }
}
