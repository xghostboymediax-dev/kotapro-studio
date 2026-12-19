import 'dart:math' as math;
import 'dart:typed_data';

import '../models/document.dart';
import '../models/layer.dart';
import 'pixels.dart';

enum CanvasAnchor { topLeft, center }

class DocumentOps {
  static void resizeCanvas(
    KotaDocument doc,
    int width,
    int height, {
    CanvasAnchor anchor = CanvasAnchor.center,
    int fill = 0x00000000,
  }) {
    final nw = width.clamp(16, 8192);
    final nh = height.clamp(16, 8192);
    final ox = anchor == CanvasAnchor.center ? ((nw - doc.width) / 2).round() : 0;
    final oy = anchor == CanvasAnchor.center ? ((nh - doc.height) / 2).round() : 0;
    for (var i = 0; i < doc.layers.length; i++) {
      doc.layers[i] = _resizeLayerCanvas(doc.layers[i], doc.width, doc.height, nw, nh, ox, oy, fill);
    }
    for (final frame in doc.frames) {
      for (var i = 0; i < frame.layers.length; i++) {
        frame.layers[i] = _resizeLayerCanvas(frame.layers[i], doc.width, doc.height, nw, nh, ox, oy, fill);
      }
    }
    doc.width = nw;
    doc.height = nh;
  }

  static void resizeImage(KotaDocument doc, int width, int height) {
    final nw = width.clamp(16, 8192);
    final nh = height.clamp(16, 8192);
    for (var i = 0; i < doc.layers.length; i++) {
      doc.layers[i] = _scaleLayer(doc.layers[i], doc.width, doc.height, nw, nh);
    }
    for (final frame in doc.frames) {
      for (var i = 0; i < frame.layers.length; i++) {
        frame.layers[i] = _scaleLayer(frame.layers[i], doc.width, doc.height, nw, nh);
      }
    }
    doc.width = nw;
    doc.height = nh;
  }

  static void crop(KotaDocument doc, int left, int top, int width, int height) {
    final nw = width.clamp(16, doc.width);
    final nh = height.clamp(16, doc.height);
    final x0 = left.clamp(0, doc.width - nw);
    final y0 = top.clamp(0, doc.height - nh);
    for (var i = 0; i < doc.layers.length; i++) {
      doc.layers[i] = _cropLayer(doc.layers[i], doc.width, doc.height, x0, y0, nw, nh);
    }
    for (final frame in doc.frames) {
      for (var i = 0; i < frame.layers.length; i++) {
        frame.layers[i] = _cropLayer(frame.layers[i], doc.width, doc.height, x0, y0, nw, nh);
      }
    }
    doc.width = nw;
    doc.height = nh;
  }

  static void rotateCanvas(KotaDocument doc, int quarterTurns) {
    final turns = quarterTurns % 4;
    if (turns == 0) return;
    final swap = turns.isOdd;
    final nw = swap ? doc.height : doc.width;
    final nh = swap ? doc.width : doc.height;
    for (var i = 0; i < doc.layers.length; i++) {
      doc.layers[i] = _rotateLayer(doc.layers[i], doc.width, doc.height, turns);
    }
    for (final frame in doc.frames) {
      for (var i = 0; i < frame.layers.length; i++) {
        frame.layers[i] = _rotateLayer(frame.layers[i], doc.width, doc.height, turns);
      }
    }
    doc.width = nw;
    doc.height = nh;
  }

  static void flipCanvas(KotaDocument doc, {required bool horizontal}) {
    for (final layer in doc.layers) {
      _flipPixels(layer.pixels, doc.width, doc.height, horizontal: horizontal);
      if (layer.mask != null) {
        _flipMask(layer.mask!, doc.width, doc.height, horizontal: horizontal);
      }
    }
    for (final frame in doc.frames) {
      for (final layer in frame.layers) {
        _flipPixels(layer.pixels, doc.width, doc.height, horizontal: horizontal);
      }
    }
  }

  static void transformLayer(
    KotaLayer layer, {
    double scaleX = 1,
    double scaleY = 1,
    double rotationDeg = 0,
    double skewX = 0,
    double skewY = 0,
    bool flipH = false,
    bool flipV = false,
  }) {
    layer.transformOrigin ??= Uint8List.fromList(layer.pixels);
    final src = layer.transformOrigin!;
    final w = layer.width;
    final h = layer.height;
    final cx = (w - 1) / 2;
    final cy = (h - 1) / 2;
    final rad = rotationDeg * math.pi / 180;
    final cosA = math.cos(rad);
    final sinA = math.sin(rad);
    final sx = (flipH ? -1.0 : 1.0) * (scaleX == 0 ? 0.01 : scaleX);
    final sy = (flipV ? -1.0 : 1.0) * (scaleY == 0 ? 0.01 : scaleY);
    final out = Uint8List(src.length);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var dx = (x - cx) / sx;
        var dy = (y - cy) / sy;
        dx -= dy * skewX;
        dy -= dx * skewY;
        final rx = dx * cosA + dy * sinA + cx;
        final ry = -dx * sinA + dy * cosA + cy;
        _sample(src, out, w, h, x, y, rx, ry);
      }
    }
    layer.pixels = out;
  }

  static ({int left, int top, int right, int bottom})? contentBounds(KotaLayer layer) {
    var left = layer.width;
    var top = layer.height;
    var right = -1;
    var bottom = -1;
    for (var y = 0; y < layer.height; y++) {
      for (var x = 0; x < layer.width; x++) {
        if (layer.pixels[(y * layer.width + x) * 4 + 3] == 0) continue;
        if (x < left) left = x;
        if (y < top) top = y;
        if (x > right) right = x;
        if (y > bottom) bottom = y;
      }
    }
    if (right < left || bottom < top) return null;
    return (left: left, top: top, right: right, bottom: bottom);
  }

  static void translateLayer(KotaLayer layer, int dx, int dy) {
    if (dx == 0 && dy == 0) return;
    final src = Uint8List.fromList(layer.pixels);
    layer.pixels.fillRange(0, layer.pixels.length, 0);
    for (var y = 0; y < layer.height; y++) {
      for (var x = 0; x < layer.width; x++) {
        final nx = x + dx;
        final ny = y + dy;
        if (nx < 0 || ny < 0 || nx >= layer.width || ny >= layer.height) continue;
        final si = (y * layer.width + x) * 4;
        final di = (ny * layer.width + nx) * 4;
        layer.pixels[di] = src[si];
        layer.pixels[di + 1] = src[si + 1];
        layer.pixels[di + 2] = src[si + 2];
        layer.pixels[di + 3] = src[si + 3];
      }
    }
  }

  static void alignLayer(KotaLayer layer, {required String edge}) {
    final bounds = contentBounds(layer);
    if (bounds == null) return;
    final contentW = bounds.right - bounds.left + 1;
    final contentH = bounds.bottom - bounds.top + 1;
    var dx = 0;
    var dy = 0;
    switch (edge) {
      case 'left':
        dx = -bounds.left;
        break;
      case 'right':
        dx = layer.width - 1 - bounds.right;
        break;
      case 'hcenter':
        dx = ((layer.width - contentW) / 2).round() - bounds.left;
        break;
      case 'top':
        dy = -bounds.top;
        break;
      case 'bottom':
        dy = layer.height - 1 - bounds.bottom;
        break;
      case 'vcenter':
        dy = ((layer.height - contentH) / 2).round() - bounds.top;
        break;
      case 'center':
        dx = ((layer.width - contentW) / 2).round() - bounds.left;
        dy = ((layer.height - contentH) / 2).round() - bounds.top;
        break;
    }
    translateLayer(layer, dx, dy);
  }

  static void fitLayerContent(
    KotaLayer layer, {
    required bool fillFrame,
    required bool proportional,
  }) {
    final bounds = contentBounds(layer);
    if (bounds == null) return;
    final contentW = (bounds.right - bounds.left + 1).clamp(1, layer.width);
    final contentH = (bounds.bottom - bounds.top + 1).clamp(1, layer.height);
    late double scaleX;
    late double scaleY;
    if (proportional) {
      final sx = layer.width / contentW;
      final sy = layer.height / contentH;
      final scale = fillFrame ? (sx > sy ? sx : sy) : (sx < sy ? sx : sy);
      scaleX = scale;
      scaleY = scale;
    } else {
      scaleX = layer.width / contentW;
      scaleY = layer.height / contentH;
    }
    final src = Uint8List.fromList(layer.pixels);
    layer.pixels.fillRange(0, layer.pixels.length, 0);
    final destW = contentW * scaleX;
    final destH = contentH * scaleY;
    final ox = ((layer.width - destW) / 2);
    final oy = ((layer.height - destH) / 2);
    for (var y = 0; y < layer.height; y++) {
      for (var x = 0; x < layer.width; x++) {
        final sx = bounds.left + (x - ox) / scaleX;
        final sy = bounds.top + (y - oy) / scaleY;
        if (sx < bounds.left || sy < bounds.top || sx > bounds.right || sy > bounds.bottom) {
          continue;
        }
        _sample(src, layer.pixels, layer.width, layer.height, x, y, sx, sy);
      }
    }
  }

  static void resetTransform(KotaLayer layer) {
    if (layer.transformOrigin != null) {
      layer.pixels = Uint8List.fromList(layer.transformOrigin!);
      layer.transformOrigin = null;
    }
  }

  static void fillLayer(KotaLayer layer, int argb, {Uint8List? selection}) {
    final a = (argb >> 24) & 0xFF;
    final r = (argb >> 16) & 0xFF;
    final g = (argb >> 8) & 0xFF;
    final b = argb & 0xFF;
    for (var p = 0; p < layer.width * layer.height; p++) {
      if (selection != null && selection[p] == 0) continue;
      final i = p * 4;
      layer.pixels[i] = r;
      layer.pixels[i + 1] = g;
      layer.pixels[i + 2] = b;
      layer.pixels[i + 3] = a == 0 ? 255 : a;
    }
  }

  static void clearLayer(KotaLayer layer, {Uint8List? selection}) {
    for (var p = 0; p < layer.width * layer.height; p++) {
      if (selection != null && selection[p] == 0) continue;
      final i = p * 4;
      layer.pixels[i] = 0;
      layer.pixels[i + 1] = 0;
      layer.pixels[i + 2] = 0;
      layer.pixels[i + 3] = 0;
    }
  }

  static void strokeSelection(
    KotaLayer layer,
    Uint8List? selection,
    int argb,
    int size,
  ) {
    final mask = selection ?? _alpha(layer.pixels, layer.width, layer.height);
    final r = (argb >> 16) & 0xFF;
    final g = (argb >> 8) & 0xFF;
    final b = argb & 0xFF;
    final radius = size.clamp(1, 24);
    for (var y = 0; y < layer.height; y++) {
      for (var x = 0; x < layer.width; x++) {
        final p = y * layer.width + x;
        if (mask[p] == 0) continue;
        var edge = false;
        for (var oy = -radius; oy <= radius && !edge; oy++) {
          for (var ox = -radius; ox <= radius; ox++) {
            final xx = x + ox;
            final yy = y + oy;
            if (xx < 0 || yy < 0 || xx >= layer.width || yy >= layer.height || mask[yy * layer.width + xx] == 0) {
              edge = true;
              break;
            }
          }
        }
        if (!edge) continue;
        final i = p * 4;
        srcOver(layer.pixels, i, r, g, b, 1);
      }
    }
  }

  static KotaLayer _resizeLayerCanvas(
    KotaLayer layer,
    int ow,
    int oh,
    int nw,
    int nh,
    int ox,
    int oy,
    int fill,
  ) {
    final pixels = Uint8List(nw * nh * 4);
    final fa = (fill >> 24) & 0xFF;
    final fr = (fill >> 16) & 0xFF;
    final fg = (fill >> 8) & 0xFF;
    final fb = fill & 0xFF;
    if (fa > 0) {
      for (var i = 0; i < pixels.length; i += 4) {
        pixels[i] = fr;
        pixels[i + 1] = fg;
        pixels[i + 2] = fb;
        pixels[i + 3] = fa;
      }
    }
    for (var y = 0; y < oh; y++) {
      for (var x = 0; x < ow; x++) {
        final dx = x + ox;
        final dy = y + oy;
        if (dx < 0 || dy < 0 || dx >= nw || dy >= nh) continue;
        final si = (y * ow + x) * 4;
        final di = (dy * nw + dx) * 4;
        pixels[di] = layer.pixels[si];
        pixels[di + 1] = layer.pixels[si + 1];
        pixels[di + 2] = layer.pixels[si + 2];
        pixels[di + 3] = layer.pixels[si + 3];
      }
    }
    return _cloneLayer(layer, nw, nh, pixels);
  }

  static KotaLayer _cropLayer(KotaLayer layer, int ow, int oh, int x0, int y0, int nw, int nh) {
    final pixels = Uint8List(nw * nh * 4);
    Uint8List? mask;
    if (layer.mask != null) {
      mask = Uint8List(nw * nh);
    }
    for (var y = 0; y < nh; y++) {
      for (var x = 0; x < nw; x++) {
        final sx = x0 + x;
        final sy = y0 + y;
        if (sx < 0 || sy < 0 || sx >= ow || sy >= oh) continue;
        final si = (sy * ow + sx) * 4;
        final di = (y * nw + x) * 4;
        pixels[di] = layer.pixels[si];
        pixels[di + 1] = layer.pixels[si + 1];
        pixels[di + 2] = layer.pixels[si + 2];
        pixels[di + 3] = layer.pixels[si + 3];
        if (mask != null && layer.mask != null) {
          mask[y * nw + x] = layer.mask![sy * ow + sx];
        }
      }
    }
    return _cloneLayer(layer, nw, nh, pixels, mask: mask);
  }

  static KotaLayer _scaleLayer(KotaLayer layer, int ow, int oh, int nw, int nh) {
    final pixels = Uint8List(nw * nh * 4);
    for (var y = 0; y < nh; y++) {
      final sy = (y * oh / nh).floor().clamp(0, oh - 1);
      for (var x = 0; x < nw; x++) {
        final sx = (x * ow / nw).floor().clamp(0, ow - 1);
        final si = (sy * ow + sx) * 4;
        final di = (y * nw + x) * 4;
        pixels[di] = layer.pixels[si];
        pixels[di + 1] = layer.pixels[si + 1];
        pixels[di + 2] = layer.pixels[si + 2];
        pixels[di + 3] = layer.pixels[si + 3];
      }
    }
    return _cloneLayer(layer, nw, nh, pixels);
  }

  static KotaLayer _rotateLayer(KotaLayer layer, int ow, int oh, int turns) {
    final nw = turns.isOdd ? oh : ow;
    final nh = turns.isOdd ? ow : oh;
    final pixels = Uint8List(nw * nh * 4);
    for (var y = 0; y < oh; y++) {
      for (var x = 0; x < ow; x++) {
        late int dx, dy;
        switch (turns) {
          case 1:
            dx = oh - 1 - y;
            dy = x;
            break;
          case 2:
            dx = ow - 1 - x;
            dy = oh - 1 - y;
            break;
          default:
            dx = y;
            dy = ow - 1 - x;
            break;
        }
        final si = (y * ow + x) * 4;
        final di = (dy * nw + dx) * 4;
        pixels[di] = layer.pixels[si];
        pixels[di + 1] = layer.pixels[si + 1];
        pixels[di + 2] = layer.pixels[si + 2];
        pixels[di + 3] = layer.pixels[si + 3];
      }
    }
    return _cloneLayer(layer, nw, nh, pixels);
  }

  static KotaLayer _cloneLayer(KotaLayer layer, int w, int h, Uint8List pixels, {Uint8List? mask}) {
    return KotaLayer(
      id: layer.id,
      name: layer.name,
      width: w,
      height: h,
      pixels: pixels,
      visible: layer.visible,
      locked: layer.locked,
      opacity: layer.opacity,
      blendMode: layer.blendMode,
      clippingMask: layer.clippingMask,
      mask: mask ?? (layer.mask == null ? null : Uint8List(w * h)),
      styles: layer.styles.map((s) => s.copy()).toList(),
      kind: layer.kind,
      vectors: layer.vectors,
      text: layer.text,
    );
  }

  static void _flipPixels(Uint8List pixels, int w, int h, {required bool horizontal}) {
    final src = Uint8List.fromList(pixels);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final sx = horizontal ? w - 1 - x : x;
        final sy = horizontal ? y : h - 1 - y;
        final si = (sy * w + sx) * 4;
        final di = (y * w + x) * 4;
        pixels[di] = src[si];
        pixels[di + 1] = src[si + 1];
        pixels[di + 2] = src[si + 2];
        pixels[di + 3] = src[si + 3];
      }
    }
  }

  static void _flipMask(Uint8List mask, int w, int h, {required bool horizontal}) {
    final src = Uint8List.fromList(mask);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final sx = horizontal ? w - 1 - x : x;
        final sy = horizontal ? y : h - 1 - y;
        mask[y * w + x] = src[sy * w + sx];
      }
    }
  }

  static Uint8List _alpha(Uint8List pixels, int w, int h) {
    final a = Uint8List(w * h);
    for (var p = 0; p < a.length; p++) {
      a[p] = pixels[p * 4 + 3];
    }
    return a;
  }

  static void _sample(
    Uint8List src,
    Uint8List dst,
    int width,
    int height,
    int x,
    int y,
    double sx,
    double sy,
  ) {
    if (sx < 0 || sy < 0 || sx >= width - 1 || sy >= height - 1) {
      return;
    }
    final x0 = sx.floor();
    final y0 = sy.floor();
    final x1 = x0 + 1;
    final y1 = y0 + 1;
    final tx = sx - x0;
    final ty = sy - y0;
    final i00 = (y0 * width + x0) * 4;
    final i10 = (y0 * width + x1) * 4;
    final i01 = (y1 * width + x0) * 4;
    final i11 = (y1 * width + x1) * 4;
    final di = (y * width + x) * 4;
    for (var c = 0; c < 4; c++) {
      final a = src[i00 + c] + (src[i10 + c] - src[i00 + c]) * tx;
      final b = src[i01 + c] + (src[i11 + c] - src[i01 + c]) * tx;
      dst[di + c] = clamp8(a + (b - a) * ty);
    }
  }
}
