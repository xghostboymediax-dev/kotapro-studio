/// Compile-time Lite flag. Android CI builds with `--dart-define=KP_LITE=true`.
const bool kKpLite = bool.fromEnvironment('KP_LITE', defaultValue: false);

/// Track-specific resource caps for Studio vs Lite.
class TrackLimits {
  const TrackLimits({
    required this.lite,
    required this.maxCanvasPixels,
    required this.undoSteps,
    required this.photoImportMaxEdge,
    required this.flushLayerCaches,
    required this.enableFull3d,
    required this.defaultSimpleMode,
    required this.productName,
  });

  final bool lite;
  final int maxCanvasPixels;
  final int undoSteps;
  final int photoImportMaxEdge;
  final bool flushLayerCaches;
  final bool enableFull3d;
  final bool defaultSimpleMode;
  final String productName;

  static const TrackLimits studio = TrackLimits(
    lite: false,
    maxCanvasPixels: 8000000,
    undoSteps: 50,
    photoImportMaxEdge: 4096,
    flushLayerCaches: false,
    enableFull3d: true,
    defaultSimpleMode: false,
    productName: 'KotaPro Studio',
  );

  static const TrackLimits liteTrack = TrackLimits(
    lite: true,
    maxCanvasPixels: 2400000,
    undoSteps: 15,
    photoImportMaxEdge: 1536,
    flushLayerCaches: true,
    enableFull3d: false,
    defaultSimpleMode: true,
    productName: 'KotaPro Lite',
  );

  static TrackLimits current = kKpLite ? liteTrack : studio;

  /// Desktop memory-saver reuses Lite caps without renaming the product.
  TrackLimits withMemorySaver(bool enabled) {
    if (lite || !enabled) {
      return this;
    }
    return const TrackLimits(
      lite: false,
      maxCanvasPixels: 2400000,
      undoSteps: 15,
      photoImportMaxEdge: 1536,
      flushLayerCaches: true,
      enableFull3d: true,
      defaultSimpleMode: false,
      productName: 'KotaPro Studio',
    );
  }

  bool fitsCanvas(int width, int height) =>
      width > 0 && height > 0 && width * height <= maxCanvasPixels;

  ({int width, int height}) clampCanvas(int width, int height) {
    var w = width.clamp(16, 8192);
    var h = height.clamp(16, 8192);
    if (w * h <= maxCanvasPixels) {
      return (width: w, height: h);
    }
    final scale = (maxCanvasPixels / (w * h)).clamp(0.01, 1.0);
    final factor = scale <= 0 ? 1.0 : (scale * 0.999);
    w = (w * factor).floor().clamp(16, 8192);
    h = (h * factor).floor().clamp(16, 8192);
    while (w * h > maxCanvasPixels && (w > 16 || h > 16)) {
      if (w >= h && w > 16) {
        w -= 1;
      } else if (h > 16) {
        h -= 1;
      } else {
        break;
      }
    }
    return (width: w, height: h);
  }
}
