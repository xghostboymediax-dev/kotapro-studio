import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;

import '../models/blend_mode.dart';
import '../models/document.dart';
import '../models/layer.dart';
import 'image_codec.dart';

/// OpenRaster (`.ora`) layered ZIP reader.
class OraCodec {
  static bool looksLikeOra(Uint8List bytes) {
    if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4B) {
      return false;
    }
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      final mime = archive.findFile('mimetype');
      if (mime != null) {
        final text = utf8.decode(mime.content, allowMalformed: true).trim();
        if (text == 'image/openraster') {
          return true;
        }
      }
      return archive.findFile('stack.xml') != null;
    } catch (_) {
      return false;
    }
  }

  static KotaDocument decode(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final stackFile = archive.findFile('stack.xml');
    if (stackFile == null) {
      throw const FormatException('OpenRaster file is missing stack.xml');
    }
    final xml = utf8.decode(stackFile.content);
    final size = _imageSize(xml);
    final width = size.$1;
    final height = size.$2;
    final parsed = _parseLayers(xml);
    final layers = <KotaLayer>[];
    // stack.xml lists the uppermost layer first.
    for (final item in parsed.reversed) {
      final file = archive.findFile(item.src);
      Uint8List pixels = Uint8List(width * height * 4);
      if (file != null) {
        final decoded = img.decodeImage(file.content);
        if (decoded != null) {
          _blit(
            ImageCodec.rgbaFromImage(decoded),
            decoded.width,
            decoded.height,
            pixels,
            width,
            height,
            item.x,
            item.y,
          );
        }
      }
      layers.add(KotaLayer(
        name: item.name,
        width: width,
        height: height,
        pixels: pixels,
        visible: item.visible,
        opacity: item.opacity,
        blendMode: item.blendMode,
      ));
    }
    if (layers.isEmpty) {
      final merged = archive.findFile('mergedimage.png');
      if (merged != null) {
        final decoded = img.decodePng(merged.content);
        if (decoded != null) {
          layers.add(KotaLayer(
            name: 'Background',
            width: width,
            height: height,
            pixels: _fit(ImageCodec.rgbaFromImage(decoded), decoded.width, decoded.height, width, height),
          ));
        }
      }
    }
    if (layers.isEmpty) {
      throw const FormatException('OpenRaster file has no layers');
    }
    final doc = KotaDocument(width: width, height: height, layers: layers, name: 'OpenRaster');
    doc.activeLayerIndex = layers.length - 1;
    return doc;
  }

  static (int, int) _imageSize(String xml) {
    final w = int.tryParse(_attr(xml, 'image', 'w') ?? '') ?? 0;
    final h = int.tryParse(_attr(xml, 'image', 'h') ?? '') ?? 0;
    if (w <= 0 || h <= 0) {
      throw const FormatException('OpenRaster image size is missing');
    }
    return (w, h);
  }

  static List<_OraLayer> _parseLayers(String xml) {
    final layers = <_OraLayer>[];
    final matches = RegExp(r'<layer\b([^>]*)/?>', caseSensitive: false).allMatches(xml);
    for (final match in matches) {
      final attrs = match.group(1) ?? '';
      final src = _attrFrom(attrs, 'src');
      if (src == null) {
        continue;
      }
      layers.add(_OraLayer(
        src: src,
        name: _attrFrom(attrs, 'name') ?? 'Layer',
        x: int.tryParse(_attrFrom(attrs, 'x') ?? '') ?? 0,
        y: int.tryParse(_attrFrom(attrs, 'y') ?? '') ?? 0,
        opacity: double.tryParse(_attrFrom(attrs, 'opacity') ?? '') ?? 1,
        visible: (_attrFrom(attrs, 'visibility') ?? 'visible') != 'hidden',
        blendMode: _blendFromOra(_attrFrom(attrs, 'composite-op') ?? 'svg:src-over'),
      ));
    }
    return layers;
  }

  static String? _attr(String xml, String tag, String name) {
    final match = RegExp('<$tag\\b([^>]*)>', caseSensitive: false).firstMatch(xml);
    if (match == null) {
      return null;
    }
    return _attrFrom(match.group(1) ?? '', name);
  }

  static String? _attrFrom(String attrs, String name) {
    final match = RegExp('$name\\s*=\\s*"([^"]*)"', caseSensitive: false).firstMatch(attrs) ??
        RegExp("$name\\s*=\\s*'([^']*)'", caseSensitive: false).firstMatch(attrs);
    return match?.group(1);
  }

  static KotaBlendMode _blendFromOra(String op) {
    switch (op) {
      case 'svg:multiply':
        return KotaBlendMode.multiply;
      case 'svg:screen':
        return KotaBlendMode.screen;
      case 'svg:overlay':
        return KotaBlendMode.overlay;
      case 'svg:darken':
        return KotaBlendMode.darken;
      case 'svg:lighten':
        return KotaBlendMode.lighten;
      case 'svg:color-dodge':
        return KotaBlendMode.colorDodge;
      case 'svg:color-burn':
        return KotaBlendMode.colorBurn;
      case 'svg:hard-light':
        return KotaBlendMode.hardLight;
      case 'svg:soft-light':
        return KotaBlendMode.softLight;
      case 'svg:difference':
        return KotaBlendMode.difference;
      case 'svg:hue':
        return KotaBlendMode.hue;
      case 'svg:saturation':
        return KotaBlendMode.saturation;
      case 'svg:color':
        return KotaBlendMode.color;
      case 'svg:luminosity':
        return KotaBlendMode.luminosity;
      default:
        return KotaBlendMode.normal;
    }
  }

  static void _blit(
    Uint8List src,
    int sw,
    int sh,
    Uint8List dst,
    int dw,
    int dh,
    int ox,
    int oy,
  ) {
    for (var y = 0; y < sh; y++) {
      final dy = y + oy;
      if (dy < 0 || dy >= dh) {
        continue;
      }
      for (var x = 0; x < sw; x++) {
        final dx = x + ox;
        if (dx < 0 || dx >= dw) {
          continue;
        }
        final si = (y * sw + x) * 4;
        final di = (dy * dw + dx) * 4;
        dst[di] = src[si];
        dst[di + 1] = src[si + 1];
        dst[di + 2] = src[si + 2];
        dst[di + 3] = src[si + 3];
      }
    }
  }

  static Uint8List _fit(Uint8List src, int sw, int sh, int dw, int dh) {
    final dst = Uint8List(dw * dh * 4);
    _blit(src, sw, sh, dst, dw, dh, 0, 0);
    return dst;
  }
}

class _OraLayer {
  _OraLayer({
    required this.src,
    required this.name,
    required this.x,
    required this.y,
    required this.opacity,
    required this.visible,
    required this.blendMode,
  });

  final String src;
  final String name;
  final int x;
  final int y;
  final double opacity;
  final bool visible;
  final KotaBlendMode blendMode;
}
