import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import 'blend_mode.dart';
import 'layer_style.dart';

enum LayerKind { raster, vector, text }

class VectorPrimitive {
  VectorPrimitive({
    required this.kind,
    required this.points,
    required this.color,
    this.strokeWidth = 2,
    this.filled = false,
  });

  final String kind;
  final List<double> points;
  final int color;
  final double strokeWidth;
  final bool filled;

  Map<String, Object?> toJson() => <String, Object?>{
        'kind': kind,
        'points': points,
        'color': color,
        'strokeWidth': strokeWidth,
        'filled': filled,
      };

  factory VectorPrimitive.fromJson(Map<String, Object?> json) {
    return VectorPrimitive(
      kind: json['kind'] as String? ?? 'line',
      points: (json['points'] as List?)?.map((e) => (e as num).toDouble()).toList() ??
          <double>[],
      color: json['color'] as int? ?? 0xFFFFFFFF,
      strokeWidth: (json['strokeWidth'] as num?)?.toDouble() ?? 2,
      filled: json['filled'] as bool? ?? false,
    );
  }
}

class KotaLayer {
  KotaLayer({
    String? id,
    required this.name,
    required this.width,
    required this.height,
    Uint8List? pixels,
    this.visible = true,
    this.locked = false,
    this.lockTransparent = false,
    this.lockPixels = false,
    this.lockPosition = false,
    this.opacity = 1,
    this.fill = 1,
    this.blendMode = KotaBlendMode.normal,
    this.clippingMask = false,
    this.mask,
    List<LayerStyle>? styles,
    this.kind = LayerKind.raster,
    List<VectorPrimitive>? vectors,
    this.text,
    this.transformOrigin,
  })  : id = id ?? const Uuid().v4(),
        pixels = pixels ?? Uint8List(width * height * 4),
        styles = styles ?? LayerStyle.defaultStack(),
        vectors = vectors ?? <VectorPrimitive>[];

  final String id;
  String name;
  int width;
  int height;
  Uint8List pixels;
  bool visible;
  bool locked;
  bool lockTransparent;
  bool lockPixels;
  bool lockPosition;
  double opacity;
  double fill;
  KotaBlendMode blendMode;
  bool clippingMask;
  Uint8List? mask;
  List<LayerStyle> styles;
  LayerKind kind;
  List<VectorPrimitive> vectors;
  String? text;
  Uint8List? transformOrigin;
  int revision = 0;

  void markDirty() => revision++;

  KotaLayer duplicate({String? name}) {
    return KotaLayer(
      name: name ?? '${this.name} copy',
      width: width,
      height: height,
      pixels: Uint8List.fromList(pixels),
      visible: visible,
      locked: locked,
      lockTransparent: lockTransparent,
      lockPixels: lockPixels,
      lockPosition: lockPosition,
      opacity: opacity,
      fill: fill,
      blendMode: blendMode,
      clippingMask: clippingMask,
      mask: mask == null ? null : Uint8List.fromList(mask!),
      styles: styles.map((s) => s.copy()).toList(),
      kind: kind,
      vectors: vectors
          .map(
            (v) => VectorPrimitive(
              kind: v.kind,
              points: List<double>.from(v.points),
              color: v.color,
              strokeWidth: v.strokeWidth,
              filled: v.filled,
            ),
          )
          .toList(),
      text: text,
      transformOrigin: transformOrigin == null ? null : Uint8List.fromList(transformOrigin!),
    );
  }

  void enableMask() {
    mask ??= Uint8List.fromList(List<int>.filled(width * height, 255));
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'visible': visible,
        'locked': locked,
        'lockTransparent': lockTransparent,
        'lockPixels': lockPixels,
        'lockPosition': lockPosition,
        'opacity': opacity,
        'fill': fill,
        'blendMode': blendMode.name,
        'clippingMask': clippingMask,
        'kind': kind.name,
        'text': text,
        'hasMask': mask != null,
        'styles': styles.map((s) => s.toJson()).toList(),
        'vectors': vectors.map((v) => v.toJson()).toList(),
      };

  factory KotaLayer.fromJson(
    Map<String, Object?> json, {
    required int width,
    required int height,
    required Uint8List pixels,
    Uint8List? mask,
  }) {
    return KotaLayer(
      id: json['id'] as String?,
      name: json['name'] as String? ?? 'Layer',
      width: width,
      height: height,
      pixels: pixels,
      visible: json['visible'] as bool? ?? true,
      locked: json['locked'] as bool? ?? false,
      lockTransparent: json['lockTransparent'] as bool? ?? false,
      lockPixels: json['lockPixels'] as bool? ?? false,
      lockPosition: json['lockPosition'] as bool? ?? false,
      opacity: (json['opacity'] as num?)?.toDouble() ?? 1,
      fill: (json['fill'] as num?)?.toDouble() ?? 1,
      blendMode: KotaBlendMode.values.firstWhere(
        (m) => m.name == json['blendMode'],
        orElse: () => KotaBlendMode.normal,
      ),
      clippingMask: json['clippingMask'] as bool? ?? false,
      mask: mask,
      styles: ((json['styles'] as List?) ?? const [])
          .map((e) => LayerStyle.fromJson(Map<String, Object?>.from(e as Map)))
          .toList(),
      kind: LayerKind.values.firstWhere(
        (k) => k.name == json['kind'],
        orElse: () => LayerKind.raster,
      ),
      vectors: ((json['vectors'] as List?) ?? const [])
          .map((e) => VectorPrimitive.fromJson(Map<String, Object?>.from(e as Map)))
          .toList(),
      text: json['text'] as String?,
    );
  }
}
