/// Pixel Scale / Pixel Grid (`X × X`) math.
///
/// `1×1` is standard pixel mode. Larger values treat each logical pixel as an
/// `X × X` cell for snapping, grid overlay, and nearest-neighbor display.
library;

class PixelScaleMath {
  static const int minScale = 1;
  static const int maxScale = 256;
  static const int defaultScale = 1;

  /// Cell sizes offered next to the standard `1×1` pixel mode.
  static const List<int> cellPresets = <int>[1, 2, 4, 8, 16, 32, 64];

  /// Square document presets for New Document (`16×16` … `2048×2048`).
  static const List<int> squareCanvasPresets = <int>[
    16,
    32,
    64,
    128,
    256,
    512,
    1024,
    2048,
  ];

  static int clampScale(num value) => value.round().clamp(minScale, maxScale);

  static String label(int scale) {
    final cell = clampScale(scale);
    return '$cell×$cell';
  }

  /// Snap a document coordinate onto the pixel or pixel-cell lattice.
  ///
  /// `1×1` snaps to the nearest integer pixel. Larger cells snap to the
  /// nearest cell origin so brush, shape, and selection tools land on cells.
  static double snapCoord(double value, int scale, int limit) {
    final cell = clampScale(scale);
    final max = (limit - 1).clamp(0, limit).toDouble();
    if (cell <= 1) {
      return value.round().clamp(0, limit - 1).toDouble();
    }
    final snapped = (value / cell).round() * cell;
    return snapped.clamp(0, max).toDouble();
  }

  static ({double x, double y}) snapPoint({
    required double x,
    required double y,
    required int scale,
    required int width,
    required int height,
  }) {
    return (
      x: snapCoord(x, scale, width),
      y: snapCoord(y, scale, height),
    );
  }

  /// Pixel Grid is shown when the user enables it, automatically when Pixel
  /// Scale is greater than `1×1`, or when zoomed in closely with the overlay on.
  static bool overlayVisible({
    required bool enabled,
    required int pixelScale,
    required double screenPixelsPerDocPixel,
  }) {
    if (!enabled) {
      return false;
    }
    if (clampScale(pixelScale) > 1) {
      return true;
    }
    return screenPixelsPerDocPixel >= 6;
  }

  static bool nearestNeighbor({required int pixelScale, required bool snapToPixel}) {
    return clampScale(pixelScale) > 1 || snapToPixel;
  }

  /// Grid step in document pixels. Scale `1×1` draws a 1 px lattice.
  static int gridStep(int pixelScale) => clampScale(pixelScale);
}
