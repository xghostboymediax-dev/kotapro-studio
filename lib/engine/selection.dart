import 'dart:math' as math;
import 'dart:typed_data';

class SelectionMask {
  static Uint8List rect(int width, int height, int x0, int y0, int x1, int y1) {
    final mask = Uint8List(width * height);
    final left = math.min(x0, x1).clamp(0, width - 1);
    final right = math.max(x0, x1).clamp(0, width - 1);
    final top = math.min(y0, y1).clamp(0, height - 1);
    final bottom = math.max(y0, y1).clamp(0, height - 1);
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        mask[y * width + x] = 255;
      }
    }
    return mask;
  }

  static Uint8List ellipse(int width, int height, int x0, int y0, int x1, int y1) {
    final mask = Uint8List(width * height);
    final left = math.min(x0, x1).clamp(0, width - 1);
    final right = math.max(x0, x1).clamp(0, width - 1);
    final top = math.min(y0, y1).clamp(0, height - 1);
    final bottom = math.max(y0, y1).clamp(0, height - 1);
    final cx = (left + right) / 2;
    final cy = (top + bottom) / 2;
    final rx = math.max(0.5, (right - left) / 2);
    final ry = math.max(0.5, (bottom - top) / 2);
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        final nx = (x - cx) / rx;
        final ny = (y - cy) / ry;
        if (nx * nx + ny * ny <= 1) {
          mask[y * width + x] = 255;
        }
      }
    }
    return mask;
  }

  static Uint8List wand({
    required Uint8List pixels,
    required int width,
    required int height,
    required int x,
    required int y,
    int tolerance = 24,
  }) {
    final mask = Uint8List(width * height);
    if (x < 0 || y < 0 || x >= width || y >= height) {
      return mask;
    }
    final start = (y * width + x) * 4;
    final tr = pixels[start];
    final tg = pixels[start + 1];
    final tb = pixels[start + 2];
    final ta = pixels[start + 3];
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
      final i = pi * 4;
      final dr = (pixels[i] - tr).abs();
      final dg = (pixels[i + 1] - tg).abs();
      final db = (pixels[i + 2] - tb).abs();
      final da = (pixels[i + 3] - ta).abs();
      if (dr > tolerance || dg > tolerance || db > tolerance || da > tolerance) {
        continue;
      }
      mask[pi] = 255;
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
    return mask;
  }

  static Uint8List lasso(int width, int height, List<double> points) {
    final mask = Uint8List(width * height);
    if (points.length < 6) {
      return mask;
    }
    final n = points.length ~/ 2;
    for (var y = 0; y < height; y++) {
      final intersections = <double>[];
      for (var i = 0, j = n - 1; i < n; j = i++) {
        final yi = points[i * 2 + 1];
        final yj = points[j * 2 + 1];
        if ((yi > y) != (yj > y)) {
          final xi = points[i * 2];
          final xj = points[j * 2];
          intersections.add(xi + (y - yi) * (xj - xi) / ((yj - yi) == 0 ? 0.0001 : (yj - yi)));
        }
      }
      intersections.sort();
      for (var k = 0; k + 1 < intersections.length; k += 2) {
        final xStart = intersections[k].ceil().clamp(0, width - 1);
        final xEnd = intersections[k + 1].floor().clamp(0, width - 1);
        for (var x = xStart; x <= xEnd; x++) {
          mask[y * width + x] = 255;
        }
      }
    }
    return mask;
  }

  static void move({
    required Uint8List pixels,
    required int width,
    required int height,
    required Uint8List mask,
    required int dx,
    required int dy,
  }) {
    final src = Uint8List.fromList(pixels);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pi = y * width + x;
        if (mask[pi] == 0) {
          continue;
        }
        final i = pi * 4;
        pixels[i] = 0;
        pixels[i + 1] = 0;
        pixels[i + 2] = 0;
        pixels[i + 3] = 0;
      }
    }
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pi = y * width + x;
        if (mask[pi] == 0) {
          continue;
        }
        final nx = x + dx;
        final ny = y + dy;
        if (nx < 0 || ny < 0 || nx >= width || ny >= height) {
          continue;
        }
        final si = pi * 4;
        final di = (ny * width + nx) * 4;
        pixels[di] = src[si];
        pixels[di + 1] = src[si + 1];
        pixels[di + 2] = src[si + 2];
        pixels[di + 3] = src[si + 3];
      }
    }
  }
}
