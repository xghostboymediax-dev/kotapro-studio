import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../core/pixel_scale.dart';
import '../models/document.dart';
import '../models/layer.dart';
import '../models/photo_settings.dart';
import 'image_codec.dart';
import 'psd_codec.dart';

/// KotaPro Document (`.kdp`): a Photoshop-compatible PSD with a KotaPro
/// image-resource block for styles, animation, vectors, and document settings.
class KdpCodec {
  static const String extension = 'kdp';
  static const String magic = 'KDP';
  static const int version = 1;

  static bool looksLikeKdp(Uint8List bytes) => PsdCodec.looksLikePsd(bytes);

  static Uint8List encode(KotaDocument doc) {
    return PsdCodec.encode(doc, kotaMetadata: metadataOf(doc));
  }

  static KotaDocument decode(Uint8List bytes) {
    final doc = PsdCodec.decode(bytes);
    final meta = PsdCodec.readKotaMetadata(bytes);
    if (meta != null) {
      _restoreKotaState(doc, meta);
    }
    return doc;
  }

  static Map<String, Object?> metadataOf(KotaDocument doc) {
    return <String, Object?>{
      'magic': magic,
      'version': version,
      'name': doc.name,
      'width': doc.width,
      'height': doc.height,
      'dpi': doc.dpi,
      'ppi': doc.ppi,
      'pixelScale': doc.pixelScale,
      'showPixelGrid': doc.showPixelGrid,
      'snapToPixel': doc.snapToPixel,
      'backgroundColor': doc.backgroundColor,
      'fps': doc.fps,
      'currentFrame': doc.currentFrame,
      'activeLayer': doc.activeLayerIndex,
      'photo': doc.photo.toJson(),
      'layers': doc.layers.map((l) => l.toJson()).toList(),
      'frames': doc.frames
          .map(
            (f) => <String, Object?>{
              'id': f.id,
              'hold': f.hold,
              'layers': f.layers
                  .map(
                    (l) => <String, Object?>{
                      'id': l.id,
                      'png': base64Encode(ImageCodec.encodePng(l.pixels, doc.width, doc.height)),
                    },
                  )
                  .toList(),
            },
          )
          .toList(),
      if (doc.embeddedPhoto != null) 'embeddedPhoto': base64Encode(doc.embeddedPhoto!),
    };
  }

  static void _restoreKotaState(KotaDocument doc, Map<String, Object?> meta) {
    doc.name = meta['name'] as String? ?? doc.name;
    doc.ppi = (meta['ppi'] as num?)?.round() ?? (meta['dpi'] as num?)?.round() ?? doc.ppi;
    doc.pixelScale = PixelScaleMath.clampScale((meta['pixelScale'] as num?) ?? doc.pixelScale);
    doc.showPixelGrid = meta['showPixelGrid'] as bool? ?? doc.showPixelGrid;
    doc.snapToPixel = meta['snapToPixel'] as bool? ?? doc.snapToPixel;
    doc.backgroundColor = meta['backgroundColor'] as int? ?? doc.backgroundColor;
    doc.fps = meta['fps'] as int? ?? doc.fps;
    doc.currentFrame = meta['currentFrame'] as int? ?? 0;
    doc.activeLayerIndex = meta['activeLayer'] as int? ?? doc.activeLayerIndex;
    if (meta['photo'] is Map) {
      doc.photo = PhotoSettings.fromJson(Map<String, Object?>.from(meta['photo'] as Map));
    }
    final layerMeta = (meta['layers'] as List?) ?? const [];
    for (var i = 0; i < doc.layers.length && i < layerMeta.length; i++) {
      final json = Map<String, Object?>.from(layerMeta[i] as Map);
      final restored = KotaLayer.fromJson(
        json,
        width: doc.width,
        height: doc.height,
        pixels: doc.layers[i].pixels,
        mask: doc.layers[i].mask,
      );
      restored.visible = doc.layers[i].visible;
      restored.opacity = doc.layers[i].opacity;
      restored.blendMode = doc.layers[i].blendMode;
      restored.name = doc.layers[i].name;
      doc.layers[i] = restored;
    }
    final frames = <AnimFrame>[];
    for (final raw in (meta['frames'] as List? ?? const [])) {
      final json = Map<String, Object?>.from(raw as Map);
      final frameLayers = <KotaLayer>[];
      final stored = (json['layers'] as List? ?? const []);
      for (var i = 0; i < doc.layers.length; i++) {
        final layer = doc.layers[i];
        var pixels = Uint8List.fromList(layer.pixels);
        if (i < stored.length) {
          final item = Map<String, Object?>.from(stored[i] as Map);
          final png = item['png'] as String?;
          if (png != null) {
            final decoded = img.decodePng(base64Decode(png));
            if (decoded != null) {
              pixels = ImageCodec.rgbaFromImage(decoded);
            }
          }
        }
        frameLayers.add(layer.duplicate(name: layer.name)..pixels = pixels);
      }
      frames.add(AnimFrame(
        id: json['id'] as String? ?? 'frame',
        hold: json['hold'] as int? ?? 1,
        layers: frameLayers,
      ));
    }
    doc.frames = frames;
    if (doc.frames.isNotEmpty) {
      doc.currentFrame = doc.currentFrame.clamp(0, doc.frames.length - 1);
      doc.layers = doc.frames[doc.currentFrame].layers;
    }
    final photo = meta['embeddedPhoto'] as String?;
    if (photo != null) {
      doc.embeddedPhoto = Uint8List.fromList(base64Decode(photo));
    }
  }
}
