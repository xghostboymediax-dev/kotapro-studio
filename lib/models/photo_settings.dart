class PhotoSettings {
  PhotoSettings({
    this.exposure = 0,
    this.contrast = 0,
    this.highlights = 0,
    this.shadows = 0,
    this.warmth = 0,
    this.tint = 0,
    this.saturation = 0,
    this.vibrance = 0,
    this.clarity = 0,
    this.vignette = 0,
    this.hue = 0,
    this.hslSaturation = 0,
    this.lightness = 0,
    List<double>? curveRgb,
    this.beforeAfter = 0.5,
    this.showBeforeAfter = false,
  }) : curveRgb = curveRgb ?? <double>[0, 0.25, 0.5, 0.75, 1];

  double exposure;
  double contrast;
  double highlights;
  double shadows;
  double warmth;
  double tint;
  double saturation;
  double vibrance;
  double clarity;
  double vignette;
  double hue;
  double hslSaturation;
  double lightness;
  List<double> curveRgb;
  double beforeAfter;
  bool showBeforeAfter;

  PhotoSettings copy() => PhotoSettings(
        exposure: exposure,
        contrast: contrast,
        highlights: highlights,
        shadows: shadows,
        warmth: warmth,
        tint: tint,
        saturation: saturation,
        vibrance: vibrance,
        clarity: clarity,
        vignette: vignette,
        hue: hue,
        hslSaturation: hslSaturation,
        lightness: lightness,
        curveRgb: List<double>.from(curveRgb),
        beforeAfter: beforeAfter,
        showBeforeAfter: showBeforeAfter,
      );

  void reset() {
    exposure = 0;
    contrast = 0;
    highlights = 0;
    shadows = 0;
    warmth = 0;
    tint = 0;
    saturation = 0;
    vibrance = 0;
    clarity = 0;
    vignette = 0;
    hue = 0;
    hslSaturation = 0;
    lightness = 0;
    curveRgb = <double>[0, 0.25, 0.5, 0.75, 1];
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'exposure': exposure,
        'contrast': contrast,
        'highlights': highlights,
        'shadows': shadows,
        'warmth': warmth,
        'tint': tint,
        'saturation': saturation,
        'vibrance': vibrance,
        'clarity': clarity,
        'vignette': vignette,
        'hue': hue,
        'hslSaturation': hslSaturation,
        'lightness': lightness,
        'curveRgb': curveRgb,
      };

  factory PhotoSettings.fromJson(Map<String, Object?> json) {
    return PhotoSettings(
      exposure: (json['exposure'] as num?)?.toDouble() ?? 0,
      contrast: (json['contrast'] as num?)?.toDouble() ?? 0,
      highlights: (json['highlights'] as num?)?.toDouble() ?? 0,
      shadows: (json['shadows'] as num?)?.toDouble() ?? 0,
      warmth: (json['warmth'] as num?)?.toDouble() ?? 0,
      tint: (json['tint'] as num?)?.toDouble() ?? 0,
      saturation: (json['saturation'] as num?)?.toDouble() ?? 0,
      vibrance: (json['vibrance'] as num?)?.toDouble() ?? 0,
      clarity: (json['clarity'] as num?)?.toDouble() ?? 0,
      vignette: (json['vignette'] as num?)?.toDouble() ?? 0,
      hue: (json['hue'] as num?)?.toDouble() ?? 0,
      hslSaturation: (json['hslSaturation'] as num?)?.toDouble() ?? 0,
      lightness: (json['lightness'] as num?)?.toDouble() ?? 0,
      curveRgb: (json['curveRgb'] as List?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          <double>[0, 0.25, 0.5, 0.75, 1],
    );
  }
}

class FilterPreset {
  const FilterPreset(this.name, this.apply);
  final String name;
  final PhotoSettings Function() apply;
}
