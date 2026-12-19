import 'dart:convert';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import 'blend_mode.dart';

enum LayerStyleKind {
  dropShadow,
  innerShadow,
  outerGlow,
  innerGlow,
  bevelEmboss,
  texture,
  gradientOverlay,
  colorOverlay,
  patternOverlay,
  stroke,
}

enum BevelStyle { innerBevel, outerBevel, emboss, pillowEmboss }

enum BevelDirection { up, down }

enum GradientOverlayStyle { linear, radial, angle, reflected }

enum StrokePosition { outside, inside, center }

enum TextureLibraryId {
  canvasWeave,
  watercolorPaper,
  grungeDistress,
  brushedMetal,
  concrete,
  halftoneDots,
  woodGrain,
  fineLinen,
  marble,
  filmGrain,
  custom,
}

enum PatternLibraryId { checker, dots, stripes, diamonds, grid, custom }

enum GradientPresetId {
  sunset,
  cyberNeon,
  goldFoil,
  silverChrome,
  ocean,
  monochrome,
  rainbow,
  custom,
}

extension LayerStyleKindLabel on LayerStyleKind {
  String get label {
    switch (this) {
      case LayerStyleKind.dropShadow:
        return 'Drop Shadow';
      case LayerStyleKind.innerShadow:
        return 'Inner Shadow';
      case LayerStyleKind.outerGlow:
        return 'Outer Glow';
      case LayerStyleKind.innerGlow:
        return 'Inner Glow';
      case LayerStyleKind.bevelEmboss:
        return 'Bevel & Emboss';
      case LayerStyleKind.texture:
        return 'Texture';
      case LayerStyleKind.gradientOverlay:
        return 'Gradient Overlay';
      case LayerStyleKind.colorOverlay:
        return 'Color Overlay';
      case LayerStyleKind.patternOverlay:
        return 'Pattern Overlay';
      case LayerStyleKind.stroke:
        return 'Stroke';
    }
  }
}

extension BevelStyleLabel on BevelStyle {
  String get label {
    switch (this) {
      case BevelStyle.innerBevel:
        return 'Inner Bevel';
      case BevelStyle.outerBevel:
        return 'Outer Bevel';
      case BevelStyle.emboss:
        return 'Emboss';
      case BevelStyle.pillowEmboss:
        return 'Pillow Emboss';
    }
  }
}

extension GradientOverlayStyleLabel on GradientOverlayStyle {
  String get label {
    switch (this) {
      case GradientOverlayStyle.linear:
        return 'Linear';
      case GradientOverlayStyle.radial:
        return 'Radial';
      case GradientOverlayStyle.angle:
        return 'Angle';
      case GradientOverlayStyle.reflected:
        return 'Reflected';
    }
  }
}

extension StrokePositionLabel on StrokePosition {
  String get label {
    switch (this) {
      case StrokePosition.outside:
        return 'Outside';
      case StrokePosition.inside:
        return 'Inside';
      case StrokePosition.center:
        return 'Center';
    }
  }
}

extension TextureLibraryIdLabel on TextureLibraryId {
  String get label {
    switch (this) {
      case TextureLibraryId.canvasWeave:
        return 'Canvas Weave';
      case TextureLibraryId.watercolorPaper:
        return 'Watercolor Paper';
      case TextureLibraryId.grungeDistress:
        return 'Grunge Distress';
      case TextureLibraryId.brushedMetal:
        return 'Brushed Metal';
      case TextureLibraryId.concrete:
        return 'Concrete';
      case TextureLibraryId.halftoneDots:
        return 'Halftone Dots';
      case TextureLibraryId.woodGrain:
        return 'Wood Grain';
      case TextureLibraryId.fineLinen:
        return 'Fine Linen';
      case TextureLibraryId.marble:
        return 'Marble';
      case TextureLibraryId.filmGrain:
        return 'Film Grain';
      case TextureLibraryId.custom:
        return 'Custom Image';
    }
  }
}

extension PatternLibraryIdLabel on PatternLibraryId {
  String get label {
    switch (this) {
      case PatternLibraryId.checker:
        return 'Checker';
      case PatternLibraryId.dots:
        return 'Dots';
      case PatternLibraryId.stripes:
        return 'Stripes';
      case PatternLibraryId.diamonds:
        return 'Diamonds';
      case PatternLibraryId.grid:
        return 'Grid';
      case PatternLibraryId.custom:
        return 'Custom';
    }
  }
}

extension GradientPresetIdLabel on GradientPresetId {
  String get label {
    switch (this) {
      case GradientPresetId.sunset:
        return 'Sunset';
      case GradientPresetId.cyberNeon:
        return 'Cyber Neon';
      case GradientPresetId.goldFoil:
        return 'Gold Foil';
      case GradientPresetId.silverChrome:
        return 'Silver Chrome';
      case GradientPresetId.ocean:
        return 'Ocean';
      case GradientPresetId.monochrome:
        return 'Monochrome';
      case GradientPresetId.rainbow:
        return 'Rainbow';
      case GradientPresetId.custom:
        return 'Custom';
    }
  }

  (int, int) get colors {
    switch (this) {
      case GradientPresetId.sunset:
        return (0xFFFF603B, 0xFFFFC857);
      case GradientPresetId.cyberNeon:
        return (0xFF3BDBFF, 0xFFFF3BD4);
      case GradientPresetId.goldFoil:
        return (0xFFB8860B, 0xFFFFF1B8);
      case GradientPresetId.silverChrome:
        return (0xFF6E7380, 0xFFF4F6FA);
      case GradientPresetId.ocean:
        return (0xFF0B3D5C, 0xFF3BA0FF);
      case GradientPresetId.monochrome:
        return (0xFF171719, 0xFFF7F5EF);
      case GradientPresetId.rainbow:
        return (0xFFFF3B3B, 0xFF3B6BFF);
      case GradientPresetId.custom:
        return (0xFF171719, 0xFFFFFFFF);
    }
  }
}

class LayerStyle {
  LayerStyle({
    String? id,
    required this.kind,
    this.enabled = true,
    this.opacity = 0.75,
    this.size = 8,
    this.distance = 6,
    this.angle = 120,
    this.color = 0xFF000000,
    this.colorB = 0xFFFFFFFF,
    this.softness = 0.5,
    this.spread = 0,
    this.choke = 0,
    this.blendMode = KotaBlendMode.normal,
    this.bevelStyle = BevelStyle.innerBevel,
    this.bevelDirection = BevelDirection.up,
    this.highlightOpacity = 0.75,
    this.shadowOpacity = 0.75,
    this.textureId = TextureLibraryId.canvasWeave,
    this.textureScale = 1,
    this.invertTexture = false,
    this.customTexturePng,
    this.gradientPreset = GradientPresetId.sunset,
    this.gradientStyle = GradientOverlayStyle.linear,
    this.gradientScale = 1,
    this.reverseGradient = false,
    this.patternId = PatternLibraryId.checker,
    this.patternScale = 1,
    this.strokePosition = StrokePosition.outside,
  }) : id = id ?? const Uuid().v4();

  final String id;
  LayerStyleKind kind;
  bool enabled;
  double opacity;
  double size;
  double distance;
  double angle;
  int color;
  int colorB;
  double softness;
  double spread;
  double choke;
  KotaBlendMode blendMode;
  BevelStyle bevelStyle;
  BevelDirection bevelDirection;
  double highlightOpacity;
  double shadowOpacity;
  TextureLibraryId textureId;
  double textureScale;
  bool invertTexture;
  String? customTexturePng;
  GradientPresetId gradientPreset;
  GradientOverlayStyle gradientStyle;
  double gradientScale;
  bool reverseGradient;
  PatternLibraryId patternId;
  double patternScale;
  StrokePosition strokePosition;

  Uint8List? get customTextureBytes {
    final raw = customTexturePng;
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      return Uint8List.fromList(base64Decode(raw));
    } catch (_) {
      return null;
    }
  }

  set customTextureBytes(Uint8List? bytes) {
    customTexturePng = bytes == null ? null : base64Encode(bytes);
  }

  LayerStyle copy() => LayerStyle(
        id: id,
        kind: kind,
        enabled: enabled,
        opacity: opacity,
        size: size,
        distance: distance,
        angle: angle,
        color: color,
        colorB: colorB,
        softness: softness,
        spread: spread,
        choke: choke,
        blendMode: blendMode,
        bevelStyle: bevelStyle,
        bevelDirection: bevelDirection,
        highlightOpacity: highlightOpacity,
        shadowOpacity: shadowOpacity,
        textureId: textureId,
        textureScale: textureScale,
        invertTexture: invertTexture,
        customTexturePng: customTexturePng,
        gradientPreset: gradientPreset,
        gradientStyle: gradientStyle,
        gradientScale: gradientScale,
        reverseGradient: reverseGradient,
        patternId: patternId,
        patternScale: patternScale,
        strokePosition: strokePosition,
      );

  void copyFrom(LayerStyle other) {
    kind = other.kind;
    enabled = other.enabled;
    opacity = other.opacity;
    size = other.size;
    distance = other.distance;
    angle = other.angle;
    color = other.color;
    colorB = other.colorB;
    softness = other.softness;
    spread = other.spread;
    choke = other.choke;
    blendMode = other.blendMode;
    bevelStyle = other.bevelStyle;
    bevelDirection = other.bevelDirection;
    highlightOpacity = other.highlightOpacity;
    shadowOpacity = other.shadowOpacity;
    textureId = other.textureId;
    textureScale = other.textureScale;
    invertTexture = other.invertTexture;
    customTexturePng = other.customTexturePng;
    gradientPreset = other.gradientPreset;
    gradientStyle = other.gradientStyle;
    gradientScale = other.gradientScale;
    reverseGradient = other.reverseGradient;
    patternId = other.patternId;
    patternScale = other.patternScale;
    strokePosition = other.strokePosition;
  }

  void resetToDefault() {
    final fresh = LayerStyle.defaultsFor(kind);
    copyFrom(fresh);
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'kind': kind.name,
        'enabled': enabled,
        'opacity': opacity,
        'size': size,
        'distance': distance,
        'angle': angle,
        'color': color,
        'colorB': colorB,
        'softness': softness,
        'spread': spread,
        'choke': choke,
        'blendMode': blendMode.name,
        'bevelStyle': bevelStyle.name,
        'bevelDirection': bevelDirection.name,
        'highlightOpacity': highlightOpacity,
        'shadowOpacity': shadowOpacity,
        'textureId': textureId.name,
        'textureScale': textureScale,
        'invertTexture': invertTexture,
        if (customTexturePng != null) 'customTexturePng': customTexturePng,
        'gradientPreset': gradientPreset.name,
        'gradientStyle': gradientStyle.name,
        'gradientScale': gradientScale,
        'reverseGradient': reverseGradient,
        'patternId': patternId.name,
        'patternScale': patternScale,
        'strokePosition': strokePosition.name,
      };

  factory LayerStyle.fromJson(Map<String, Object?> json) {
    return LayerStyle(
      id: json['id'] as String?,
      kind: LayerStyleKind.values.firstWhere(
        (k) => k.name == json['kind'],
        orElse: () => LayerStyleKind.dropShadow,
      ),
      enabled: json['enabled'] as bool? ?? true,
      opacity: (json['opacity'] as num?)?.toDouble() ?? 0.75,
      size: (json['size'] as num?)?.toDouble() ?? 8,
      distance: (json['distance'] as num?)?.toDouble() ?? 6,
      angle: (json['angle'] as num?)?.toDouble() ?? 120,
      color: json['color'] as int? ?? 0xFF000000,
      colorB: json['colorB'] as int? ?? 0xFFFFFFFF,
      softness: (json['softness'] as num?)?.toDouble() ?? 0.5,
      spread: (json['spread'] as num?)?.toDouble() ?? 0,
      choke: (json['choke'] as num?)?.toDouble() ?? 0,
      blendMode: KotaBlendMode.values.firstWhere(
        (m) => m.name == json['blendMode'],
        orElse: () => KotaBlendMode.normal,
      ),
      bevelStyle: BevelStyle.values.firstWhere(
        (s) => s.name == json['bevelStyle'],
        orElse: () => BevelStyle.innerBevel,
      ),
      bevelDirection: BevelDirection.values.firstWhere(
        (d) => d.name == json['bevelDirection'],
        orElse: () => BevelDirection.up,
      ),
      highlightOpacity: (json['highlightOpacity'] as num?)?.toDouble() ?? 0.75,
      shadowOpacity: (json['shadowOpacity'] as num?)?.toDouble() ?? 0.75,
      textureId: TextureLibraryId.values.firstWhere(
        (t) => t.name == json['textureId'],
        orElse: () => TextureLibraryId.canvasWeave,
      ),
      textureScale: (json['textureScale'] as num?)?.toDouble() ?? 1,
      invertTexture: json['invertTexture'] as bool? ?? false,
      customTexturePng: json['customTexturePng'] as String?,
      gradientPreset: GradientPresetId.values.firstWhere(
        (g) => g.name == json['gradientPreset'],
        orElse: () => GradientPresetId.sunset,
      ),
      gradientStyle: GradientOverlayStyle.values.firstWhere(
        (g) => g.name == json['gradientStyle'],
        orElse: () => GradientOverlayStyle.linear,
      ),
      gradientScale: (json['gradientScale'] as num?)?.toDouble() ?? 1,
      reverseGradient: json['reverseGradient'] as bool? ?? false,
      patternId: PatternLibraryId.values.firstWhere(
        (p) => p.name == json['patternId'],
        orElse: () => PatternLibraryId.checker,
      ),
      patternScale: (json['patternScale'] as num?)?.toDouble() ?? 1,
      strokePosition: StrokePosition.values.firstWhere(
        (p) => p.name == json['strokePosition'],
        orElse: () => StrokePosition.outside,
      ),
    );
  }

  static LayerStyle defaultsFor(LayerStyleKind kind) {
    switch (kind) {
      case LayerStyleKind.dropShadow:
        return LayerStyle(kind: kind, enabled: false, blendMode: KotaBlendMode.multiply);
      case LayerStyleKind.innerShadow:
        return LayerStyle(kind: kind, enabled: false, blendMode: KotaBlendMode.multiply);
      case LayerStyleKind.outerGlow:
        return LayerStyle(
          kind: kind,
          enabled: false,
          color: 0xFFFF603B,
          blendMode: KotaBlendMode.screen,
        );
      case LayerStyleKind.innerGlow:
        return LayerStyle(
          kind: kind,
          enabled: false,
          color: 0xFFFF603B,
          blendMode: KotaBlendMode.screen,
        );
      case LayerStyleKind.bevelEmboss:
        return LayerStyle(kind: kind, enabled: false, size: 6);
      case LayerStyleKind.texture:
        return LayerStyle(
          kind: kind,
          enabled: false,
          opacity: 0.55,
          blendMode: KotaBlendMode.overlay,
          textureId: TextureLibraryId.canvasWeave,
        );
      case LayerStyleKind.gradientOverlay:
        return LayerStyle(
          kind: kind,
          enabled: false,
          color: GradientPresetId.sunset.colors.$1,
          colorB: GradientPresetId.sunset.colors.$2,
        );
      case LayerStyleKind.colorOverlay:
        return LayerStyle(kind: kind, enabled: false, color: 0xFFFF603B);
      case LayerStyleKind.patternOverlay:
        return LayerStyle(
          kind: kind,
          enabled: false,
          opacity: 0.45,
          blendMode: KotaBlendMode.overlay,
        );
      case LayerStyleKind.stroke:
        return LayerStyle(kind: kind, enabled: false, color: 0xFF171719, size: 3);
    }
  }

  static List<LayerStyle> defaultStack() =>
      LayerStyleKind.values.map(LayerStyle.defaultsFor).toList();

  /// Ensures every Photoshop-style effect exists so the Layer Style dialog
  /// always lists Texture, Pattern Overlay, and the rest.
  static List<LayerStyle> completeStack(List<LayerStyle> styles) {
    final byKind = <LayerStyleKind, LayerStyle>{};
    final extras = <LayerStyle>[];
    for (final style in styles) {
      if (byKind.containsKey(style.kind)) {
        extras.add(style);
      } else {
        byKind[style.kind] = style;
      }
    }
    final out = <LayerStyle>[];
    for (final style in styles) {
      if (byKind[style.kind] == style) {
        out.add(style);
      }
    }
    for (final kind in LayerStyleKind.values) {
      if (!byKind.containsKey(kind)) {
        out.add(LayerStyle.defaultsFor(kind));
      }
    }
    out.addAll(extras);
    return out;
  }
}
