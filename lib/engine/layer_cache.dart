import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../models/blend_mode.dart';
import '../models/document.dart';
import '../models/layer.dart';
import 'layer_styles.dart';

class CachedLayerImage {
  CachedLayerImage({
    required this.revision,
    required this.image,
    required this.thumb,
  });

  final int revision;
  final ui.Image image;
  final ui.Image thumb;

  void dispose() {
    image.dispose();
    thumb.dispose();
  }
}

/// Caches committed layer rasters and 32×32 thumbnails as [ui.Image]s.
/// Re-bakes a layer only when [KotaLayer.revision] changes.
class LayerImageCache {
  final Map<String, CachedLayerImage> _layers = <String, CachedLayerImage>{};
  int bakeCount = 0;
  int thumbBakeCount = 0;

  ui.Image? imageFor(String layerId) => _layers[layerId]?.image;
  ui.Image? thumbFor(String layerId) => _layers[layerId]?.thumb;
  int? revisionFor(String layerId) => _layers[layerId]?.revision;

  bool isCurrent(KotaLayer layer) => _layers[layer.id]?.revision == layer.revision;

  Future<void> ensure(KotaDocument doc, {String? onlyLayerId}) async {
    final live = <String>{};
    for (final layer in doc.layers) {
      live.add(layer.id);
      if (onlyLayerId != null && layer.id != onlyLayerId && isCurrent(layer)) {
        continue;
      }
      if (isCurrent(layer)) {
        continue;
      }
      await _bake(layer, doc.width, doc.height);
    }
    final stale = _layers.keys.where((id) => !live.contains(id)).toList();
    for (final id in stale) {
      _layers.remove(id)?.dispose();
    }
  }

  Future<void> _bake(KotaLayer layer, int width, int height) async {
    var pixels = LayerStyleRenderer.apply(
      pixels: layer.pixels,
      width: width,
      height: height,
      styles: layer.styles,
    );
    if (layer.mask != null) {
      pixels = _applyMask(pixels, layer.mask!);
    }
    final image = await decodeRgba(premultiply(pixels), width, height);
    final thumbPixels = downsample(pixels, width, height, 32, 32);
    final thumb = await decodeRgba(premultiply(thumbPixels), 32, 32);
    _layers.remove(layer.id)?.dispose();
    if (image == null || thumb == null) {
      image?.dispose();
      thumb?.dispose();
      return;
    }
    bakeCount++;
    thumbBakeCount++;
    _layers[layer.id] = CachedLayerImage(revision: layer.revision, image: image, thumb: thumb);
  }

  Future<ui.Image?> flatten(KotaDocument doc) async {
    await ensure(doc);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    for (final layer in doc.layers) {
      if (!layer.visible) {
        continue;
      }
      final image = imageFor(layer.id);
      if (image == null) {
        continue;
      }
      final opacity = (layer.opacity * layer.fill).clamp(0.0, 1.0);
      final paint = ui.Paint()
        ..blendMode = blendModeOf(layer.blendMode)
        ..color = ui.Color.fromRGBO(255, 255, 255, opacity)
        ..filterQuality = ui.FilterQuality.none;
      canvas.drawImage(image, ui.Offset.zero, paint);
    }
    final picture = recorder.endRecording();
    final flat = await picture.toImage(doc.width, doc.height);
    picture.dispose();
    return flat;
  }

  void invalidate(String layerId) {
    _layers.remove(layerId)?.dispose();
  }

  void invalidateAll() {
    for (final cached in _layers.values) {
      cached.dispose();
    }
    _layers.clear();
  }

  void dispose() => invalidateAll();

  static ui.BlendMode blendModeOf(KotaBlendMode mode) {
    switch (mode) {
      case KotaBlendMode.normal:
        return ui.BlendMode.srcOver;
      case KotaBlendMode.multiply:
        return ui.BlendMode.multiply;
      case KotaBlendMode.screen:
        return ui.BlendMode.screen;
      case KotaBlendMode.overlay:
        return ui.BlendMode.overlay;
      case KotaBlendMode.darken:
        return ui.BlendMode.darken;
      case KotaBlendMode.lighten:
        return ui.BlendMode.lighten;
      case KotaBlendMode.colorDodge:
        return ui.BlendMode.colorDodge;
      case KotaBlendMode.colorBurn:
        return ui.BlendMode.colorBurn;
      case KotaBlendMode.hardLight:
        return ui.BlendMode.hardLight;
      case KotaBlendMode.softLight:
        return ui.BlendMode.softLight;
      case KotaBlendMode.difference:
        return ui.BlendMode.difference;
      case KotaBlendMode.exclusion:
        return ui.BlendMode.exclusion;
      case KotaBlendMode.hue:
        return ui.BlendMode.hue;
      case KotaBlendMode.saturation:
        return ui.BlendMode.saturation;
      case KotaBlendMode.color:
        return ui.BlendMode.color;
      case KotaBlendMode.luminosity:
        return ui.BlendMode.luminosity;
    }
  }

  static Uint8List premultiply(Uint8List pixels) {
    final out = Uint8List(pixels.length);
    for (var i = 0; i < pixels.length; i += 4) {
      final a = pixels[i + 3];
      out[i] = (pixels[i] * a / 255).round();
      out[i + 1] = (pixels[i + 1] * a / 255).round();
      out[i + 2] = (pixels[i + 2] * a / 255).round();
      out[i + 3] = a;
    }
    return out;
  }

  static Uint8List downsample(Uint8List src, int sw, int sh, int dw, int dh) {
    final out = Uint8List(dw * dh * 4);
    for (var y = 0; y < dh; y++) {
      final sy = ((y + 0.5) * sh / dh).floor().clamp(0, sh - 1);
      for (var x = 0; x < dw; x++) {
        final sx = ((x + 0.5) * sw / dw).floor().clamp(0, sw - 1);
        final si = (sy * sw + sx) * 4;
        final di = (y * dw + x) * 4;
        out[di] = src[si];
        out[di + 1] = src[si + 1];
        out[di + 2] = src[si + 2];
        out[di + 3] = src[si + 3];
      }
    }
    return out;
  }

  static Uint8List _applyMask(Uint8List pixels, Uint8List mask) {
    final out = Uint8List.fromList(pixels);
    final count = mask.length;
    for (var p = 0; p < count; p++) {
      out[p * 4 + 3] = ((out[p * 4 + 3] * mask[p]) / 255).round();
    }
    return out;
  }
}

Future<ui.Image?> decodeRgba(Uint8List pixels, int width, int height) {
  final completer = Completer<ui.Image?>();
  try {
    ui.decodeImageFromPixels(
      pixels,
      width,
      height,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
  } catch (_) {
    return Future<ui.Image?>.value(null);
  }
  return completer.future;
}
