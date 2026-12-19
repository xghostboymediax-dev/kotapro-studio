import 'package:uuid/uuid.dart';

enum LayerStyleKind {
  dropShadow,
  innerShadow,
  outerGlow,
  innerGlow,
  bevelEmboss,
  colorOverlay,
  gradientOverlay,
  stroke,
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
      case LayerStyleKind.colorOverlay:
        return 'Color Overlay';
      case LayerStyleKind.gradientOverlay:
        return 'Gradient Overlay';
      case LayerStyleKind.stroke:
        return 'Stroke';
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
      );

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
    );
  }

  static List<LayerStyle> defaultStack() => <LayerStyle>[
        LayerStyle(kind: LayerStyleKind.dropShadow, enabled: false),
        LayerStyle(kind: LayerStyleKind.innerShadow, enabled: false),
        LayerStyle(kind: LayerStyleKind.outerGlow, enabled: false, color: 0xFFFF603B),
        LayerStyle(kind: LayerStyleKind.innerGlow, enabled: false, color: 0xFFFF603B),
        LayerStyle(kind: LayerStyleKind.bevelEmboss, enabled: false),
        LayerStyle(kind: LayerStyleKind.colorOverlay, enabled: false, color: 0xFFFF603B),
        LayerStyle(kind: LayerStyleKind.gradientOverlay, enabled: false),
        LayerStyle(kind: LayerStyleKind.stroke, enabled: false, color: 0xFF171719, size: 3),
      ];
}
