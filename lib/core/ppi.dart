/// Photoshop-compatible resolution and physical-unit math.
///
/// Exact identities used by Photoshop:
/// `px = inches * ppi`, `1 in = 2.54 cm = 25.4 mm = 72 pt = 6 pc`.
library;

enum MeasureUnit { px, inch, cm, mm, pt, pc }

extension MeasureUnitLabel on MeasureUnit {
  String get shortLabel {
    switch (this) {
      case MeasureUnit.px:
        return 'px';
      case MeasureUnit.inch:
        return 'in';
      case MeasureUnit.cm:
        return 'cm';
      case MeasureUnit.mm:
        return 'mm';
      case MeasureUnit.pt:
        return 'pt';
      case MeasureUnit.pc:
        return 'pc';
    }
  }

  String get menuLabel {
    switch (this) {
      case MeasureUnit.px:
        return 'Pixels';
      case MeasureUnit.inch:
        return 'Inches';
      case MeasureUnit.cm:
        return 'Centimeters';
      case MeasureUnit.mm:
        return 'Millimeters';
      case MeasureUnit.pt:
        return 'Points';
      case MeasureUnit.pc:
        return 'Picas';
    }
  }
}

class PpiMath {
  static const int minPpi = 1;
  static const int maxPpi = 500;
  static const int defaultPpi = 72;
  static const List<int> presets = <int>[72, 150, 300, 500];

  static const double cmPerInch = 2.54;
  static const double mmPerInch = 25.4;
  static const double ptPerInch = 72;
  static const double pcPerInch = 6;

  static int clampPpi(num value) => value.round().clamp(minPpi, maxPpi);

  static double pixelsToInches(num pixels, num ppi) {
    final resolution = clampPpi(ppi);
    return pixels / resolution;
  }

  static double inchesToPixels(num inches, num ppi) => inches.toDouble() * clampPpi(ppi);

  static double toInches(num value, MeasureUnit unit, num ppi) {
    switch (unit) {
      case MeasureUnit.px:
        return pixelsToInches(value, ppi);
      case MeasureUnit.inch:
        return value.toDouble();
      case MeasureUnit.cm:
        return value / cmPerInch;
      case MeasureUnit.mm:
        return value / mmPerInch;
      case MeasureUnit.pt:
        return value / ptPerInch;
      case MeasureUnit.pc:
        return value / pcPerInch;
    }
  }

  static double fromInches(num inches, MeasureUnit unit, num ppi) {
    switch (unit) {
      case MeasureUnit.px:
        return inchesToPixels(inches, ppi);
      case MeasureUnit.inch:
        return inches.toDouble();
      case MeasureUnit.cm:
        return inches * cmPerInch;
      case MeasureUnit.mm:
        return inches * mmPerInch;
      case MeasureUnit.pt:
        return inches * ptPerInch;
      case MeasureUnit.pc:
        return inches * pcPerInch;
    }
  }

  static double convert({
    required num value,
    required MeasureUnit from,
    required MeasureUnit to,
    required num ppi,
  }) {
    if (from == to) {
      return value.toDouble();
    }
    return fromInches(toInches(value, from, ppi), to, ppi);
  }

  static int toPixels(num value, MeasureUnit unit, num ppi) {
    return convert(value: value, from: unit, to: MeasureUnit.px, ppi: ppi).round().clamp(1, 8192);
  }

  static double fromPixels(num pixels, MeasureUnit unit, num ppi) {
    return convert(value: pixels, from: MeasureUnit.px, to: unit, ppi: ppi);
  }

  /// Photoshop Image Size resample:
  /// ON  — changing PPI scales pixel dimensions by newPpi/oldPpi.
  /// OFF — pixel dimensions stay fixed; physical print size is recalculated.
  static ({int width, int height}) imageSizePixels({
    required int width,
    required int height,
    required int oldPpi,
    required int newPpi,
    required bool resample,
    int? requestedWidth,
    int? requestedHeight,
  }) {
    final from = clampPpi(oldPpi);
    final to = clampPpi(newPpi);
    if (!resample) {
      return (width: requestedWidth ?? width, height: requestedHeight ?? height);
    }
    if (requestedWidth != null || requestedHeight != null) {
      return (width: requestedWidth ?? width, height: requestedHeight ?? height);
    }
    final scale = to / from;
    return (
      width: (width * scale).round().clamp(1, 8192),
      height: (height * scale).round().clamp(1, 8192),
    );
  }

  static int uncompressedBytes(int width, int height, {int layers = 1}) {
    return width * height * 4 * layers;
  }

  static String formatBytes(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  static String formatPhysical(int widthPx, int heightPx, int ppi, {MeasureUnit unit = MeasureUnit.inch}) {
    final w = fromPixels(widthPx, unit, ppi);
    final h = fromPixels(heightPx, unit, ppi);
    final digits = unit == MeasureUnit.px ? 0 : 2;
    return '${w.toStringAsFixed(digits)}×${h.toStringAsFixed(digits)} ${unit.shortLabel}';
  }

  static String documentSummary(int widthPx, int heightPx, int ppi) {
    return '$widthPx×$heightPx px (${formatPhysical(widthPx, heightPx, ppi)} @ ${clampPpi(ppi)} PPI)';
  }

  static String statusSummary({
    required int widthPx,
    required int heightPx,
    required int ppi,
    required String aspect,
    int pixelScale = 1,
  }) {
    final scale = pixelScale > 1 ? ' · $pixelScale×$pixelScale' : '';
    return '$widthPx×$heightPx px · $aspect$scale · ${clampPpi(ppi)} PPI (${formatPhysical(widthPx, heightPx, ppi)})';
  }

  /// Photoshop ResolutionInfo (image resource 1005) stores PPI as 16.16 fixed.
  static int ppiFromFixed16(int fixed) => clampPpi(fixed / 65536.0);

  static int ppiToFixed16(int ppi) => clampPpi(ppi) << 16;
}
