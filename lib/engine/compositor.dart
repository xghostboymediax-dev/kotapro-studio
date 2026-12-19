import 'dart:typed_data';

import '../models/document.dart';
import '../models/layer.dart';
import 'blend.dart';
import 'layer_styles.dart';
import 'pixels.dart';

class Compositor {
  static Raster composite(KotaDocument doc, {bool applyPhoto = false}) {
    final out = Raster(doc.width, doc.height);
    Uint8List? clipBase;
    for (final layer in doc.layers) {
      if (!layer.visible) {
        continue;
      }
      var pixels = LayerStyleRenderer.apply(
        pixels: layer.pixels,
        width: doc.width,
        height: doc.height,
        styles: layer.styles,
      );
      if (layer.mask != null) {
        pixels = _applyMask(pixels, layer.mask!);
      }
      if (layer.clippingMask && clipBase != null) {
        pixels = _applyMask(pixels, clipBase);
      }
      _blendLayer(out.pixels, pixels, layer.opacity * layer.fill, layer);
      if (!layer.clippingMask) {
        clipBase = _alphaOf(layer.pixels);
      }
    }
    return out;
  }

  static void _blendLayer(
    Uint8List dst,
    Uint8List src,
    double opacity,
    KotaLayer layer,
  ) {
    for (var i = 0; i < dst.length; i += 4) {
      final sa = (src[i + 3] / 255.0) * opacity;
      if (sa <= 0) continue;
      Blend.compositePixel(dst, i, src[i], src[i + 1], src[i + 2], sa, layer.blendMode);
    }
  }

  static Uint8List _applyMask(Uint8List pixels, Uint8List mask) {
    final out = Uint8List.fromList(pixels);
    final count = mask.length;
    for (var p = 0; p < count; p++) {
      out[p * 4 + 3] = ((out[p * 4 + 3] * mask[p]) / 255).round();
    }
    return out;
  }

  static Uint8List _alphaOf(Uint8List pixels) {
    final a = Uint8List(pixels.length ~/ 4);
    for (var p = 0; p < a.length; p++) {
      a[p] = pixels[p * 4 + 3];
    }
    return a;
  }

  static void mergeDown(KotaDocument doc, int index) {
    if (index <= 0 || index >= doc.layers.length) {
      return;
    }
    final upper = doc.layers[index];
    final lower = doc.layers[index - 1];
    final styled = LayerStyleRenderer.apply(
      pixels: upper.pixels,
      width: doc.width,
      height: doc.height,
      styles: upper.styles,
    );
    for (var i = 0; i < lower.pixels.length; i += 4) {
      Blend.compositePixel(
        lower.pixels,
        i,
        styled[i],
        styled[i + 1],
        styled[i + 2],
        (styled[i + 3] / 255.0) * upper.opacity * upper.fill,
        upper.blendMode,
      );
    }
    doc.layers.removeAt(index);
    doc.activeLayerIndex = index - 1;
  }

  static void mergeVisible(KotaDocument doc) {
    final visible = doc.layers.where((l) => l.visible).toList();
    if (visible.length <= 1) {
      return;
    }
    final flat = composite(doc);
    final merged = KotaLayer(
      name: 'Merged',
      width: doc.width,
      height: doc.height,
      pixels: flat.pixels,
    );
    doc.layers.removeWhere((l) => l.visible);
    doc.layers.add(merged);
    doc.activeLayerIndex = doc.layers.length - 1;
  }

  static void flatten(KotaDocument doc) {
    final flat = composite(doc);
    doc.layers
      ..clear()
      ..add(KotaLayer(
        name: 'Background',
        width: doc.width,
        height: doc.height,
        pixels: flat.pixels,
      ));
    doc.activeLayerIndex = 0;
  }
}
