/// Integer aspect-ratio lock math for New Document, Image Size, Canvas Size,
/// Crop, and Transform. Ratios stay as `W:H` integers so locked edits do not
/// accumulate floating-point drift.
library;

class AspectRatioPreset {
  const AspectRatioPreset({
    required this.id,
    required this.label,
    required this.hint,
    this.width,
    this.height,
  });

  final String id;
  final String label;
  final String hint;
  final int? width;
  final int? height;

  bool get isFree => width == null || height == null;
  bool get isCustom => id == 'custom';

  AspectRatioLock get lock {
    if (isFree) {
      return const AspectRatioLock.free();
    }
    return AspectRatioLock(width!, height!);
  }
}

class AspectRatioMath {
  static const List<AspectRatioPreset> presets = <AspectRatioPreset>[
    AspectRatioPreset(id: 'free', label: 'Free', hint: 'Unlocked'),
    AspectRatioPreset(id: '1:1', label: '1:1', hint: 'Square / Cover Art / Avatar', width: 1, height: 1),
    AspectRatioPreset(id: '9:16', label: '9:16', hint: 'Vertical / Shorts / Reels / TikTok', width: 9, height: 16),
    AspectRatioPreset(id: '16:9', label: '16:9', hint: 'Widescreen / YouTube / HD / 4K', width: 16, height: 9),
    AspectRatioPreset(id: '4:5', label: '4:5', hint: 'Portrait Social', width: 4, height: 5),
    AspectRatioPreset(id: '5:4', label: '5:4', hint: 'Landscape Print / 8×10', width: 5, height: 4),
    AspectRatioPreset(id: '4:3', label: '4:3', hint: 'Classic / Tablet', width: 4, height: 3),
    AspectRatioPreset(id: '3:4', label: '3:4', hint: 'Portrait Classic', width: 3, height: 4),
    AspectRatioPreset(id: '3:2', label: '3:2', hint: 'DSLR Photo', width: 3, height: 2),
    AspectRatioPreset(id: '2:3', label: '2:3', hint: 'Portrait Photo / Poster', width: 2, height: 3),
    AspectRatioPreset(id: '21:9', label: '21:9', hint: 'Ultrawide / Cinema', width: 21, height: 9),
    AspectRatioPreset(id: 'custom', label: 'Custom X:Y', hint: 'User-enterable lock'),
  ];

  static int gcd(int a, int b) {
    var x = a.abs();
    var y = b.abs();
    while (y != 0) {
      final t = y;
      y = x % y;
      x = t;
    }
    return x == 0 ? 1 : x;
  }

  static AspectRatioLock simplify(int width, int height) {
    final w = width.abs().clamp(1, 1 << 30);
    final h = height.abs().clamp(1, 1 << 30);
    final g = gcd(w, h);
    return AspectRatioLock(w ~/ g, h ~/ g);
  }

  static AspectRatioPreset? matchingPreset(int width, int height) {
    if (width <= 0 || height <= 0) {
      return null;
    }
    for (final preset in presets) {
      if (preset.width == null || preset.height == null) {
        continue;
      }
      if (width * preset.height! == height * preset.width!) {
        return preset;
      }
    }
    return null;
  }

  /// Live readout: simplified `16:9` / `1:1` when the reduced terms are small,
  /// otherwise a decimal `1.78:1`.
  static String format(int width, int height) {
    if (width <= 0 || height <= 0) {
      return '—';
    }
    final named = matchingPreset(width, height);
    if (named != null) {
      return named.label;
    }
    final simplified = simplify(width, height);
    if (simplified.width <= 64 && simplified.height <= 64) {
      return '${simplified.width}:${simplified.height}';
    }
    final ratio = width / height;
    return '${ratio.toStringAsFixed(2)}:1';
  }

  static ({int width, int height}) applyWidth({
    required int width,
    required AspectRatioLock lock,
    int min = 1,
    int max = 8192,
  }) {
    final w = width.clamp(min, max);
    if (!lock.locked) {
      return (width: w, height: min);
    }
    return (width: w, height: lock.heightForWidth(w, min: min, max: max));
  }

  static ({int width, int height}) applyHeight({
    required int height,
    required AspectRatioLock lock,
    int min = 1,
    int max = 8192,
  }) {
    final h = height.clamp(min, max);
    if (!lock.locked) {
      return (width: min, height: h);
    }
    return (width: lock.widthForHeight(h, min: min, max: max), height: h);
  }

  /// Keep [width] and recompute height from [lock]. If the result exceeds
  /// [max], keep height at [max] and recompute width instead.
  static ({int width, int height}) fitLocked({
    required int width,
    required int height,
    required AspectRatioLock lock,
    int min = 1,
    int max = 8192,
  }) {
    if (!lock.locked) {
      return (width: width.clamp(min, max), height: height.clamp(min, max));
    }
    var w = width.clamp(min, max);
    var h = lock.heightForWidth(w, min: min, max: max);
    if (h > max) {
      h = max;
      w = lock.widthForHeight(h, min: min, max: max);
    }
    if (h < min) {
      h = min;
      w = lock.widthForHeight(h, min: min, max: max);
    }
    return (width: w, height: h);
  }

  static ({int width, int height}) swap(int width, int height) => (width: height, height: width);

  /// Constrain a crop drag so the box keeps [lock] and stays inside the canvas.
  static ({int left, int top, int width, int height}) constrainCrop({
    required int startX,
    required int startY,
    required int endX,
    required int endY,
    required int canvasWidth,
    required int canvasHeight,
    required AspectRatioLock lock,
  }) {
    var left = startX < endX ? startX : endX;
    var top = startY < endY ? startY : endY;
    var width = (endX - startX).abs().clamp(1, canvasWidth);
    var height = (endY - startY).abs().clamp(1, canvasHeight);
    if (lock.locked) {
      height = lock.heightForWidth(width, min: 1, max: canvasHeight);
      if (top + height > canvasHeight) {
        height = canvasHeight - top;
        width = lock.widthForHeight(height, min: 1, max: canvasWidth);
      }
      if (left + width > canvasWidth) {
        width = canvasWidth - left;
        height = lock.heightForWidth(width, min: 1, max: canvasHeight);
      }
    }
    left = left.clamp(0, canvasWidth - 1);
    top = top.clamp(0, canvasHeight - 1);
    width = width.clamp(1, canvasWidth - left);
    height = height.clamp(1, canvasHeight - top);
    return (left: left, top: top, width: width, height: height);
  }
}

class AspectRatioLock {
  const AspectRatioLock(this.width, this.height) : assert(width > 0 && height > 0);

  const AspectRatioLock.free()
      : width = 0,
        height = 0;

  const AspectRatioLock.square()
      : width = 1,
        height = 1;

  final int width;
  final int height;

  bool get locked => width > 0 && height > 0;
  bool get isSquare => locked && width == height;

  AspectRatioLock get swapped => locked ? AspectRatioLock(height, width) : this;

  int heightForWidth(int pixelWidth, {int min = 1, int max = 8192}) {
    if (!locked) {
      return pixelWidth.clamp(min, max);
    }
    final raw = ((pixelWidth * height) + (width ~/ 2)) ~/ width;
    return raw.clamp(min, max);
  }

  int widthForHeight(int pixelHeight, {int min = 1, int max = 8192}) {
    if (!locked) {
      return pixelHeight.clamp(min, max);
    }
    final raw = ((pixelHeight * width) + (height ~/ 2)) ~/ height;
    return raw.clamp(min, max);
  }

  String get label => locked ? '$width:$height' : 'Free';
}
