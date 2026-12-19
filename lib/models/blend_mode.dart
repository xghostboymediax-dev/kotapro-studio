/// Photoshop-compatible blend modes used by layers and the CPU compositor.
enum KotaBlendMode {
  normal,
  multiply,
  screen,
  overlay,
  darken,
  lighten,
  colorDodge,
  colorBurn,
  hardLight,
  softLight,
  difference,
  exclusion,
  hue,
  saturation,
  color,
  luminosity,
}

extension KotaBlendModeLabel on KotaBlendMode {
  String get label {
    switch (this) {
      case KotaBlendMode.normal:
        return 'Normal';
      case KotaBlendMode.multiply:
        return 'Multiply';
      case KotaBlendMode.screen:
        return 'Screen';
      case KotaBlendMode.overlay:
        return 'Overlay';
      case KotaBlendMode.darken:
        return 'Darken';
      case KotaBlendMode.lighten:
        return 'Lighten';
      case KotaBlendMode.colorDodge:
        return 'Color Dodge';
      case KotaBlendMode.colorBurn:
        return 'Color Burn';
      case KotaBlendMode.hardLight:
        return 'Hard Light';
      case KotaBlendMode.softLight:
        return 'Soft Light';
      case KotaBlendMode.difference:
        return 'Difference';
      case KotaBlendMode.exclusion:
        return 'Exclusion';
      case KotaBlendMode.hue:
        return 'Hue';
      case KotaBlendMode.saturation:
        return 'Saturation';
      case KotaBlendMode.color:
        return 'Color';
      case KotaBlendMode.luminosity:
        return 'Luminosity';
    }
  }
}
