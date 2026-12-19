import 'dart:math' as math;
import 'dart:typed_data';

import '../io/image_codec.dart';
import '../models/layer_style.dart';
import 'pixels.dart';

class TextureSample {
  const TextureSample({
    required this.width,
    required this.height,
    required this.pixels,
  });

  final int width;
  final int height;
  final Uint8List pixels;
}

/// Procedural built-in textures and pattern tiles used by Layer Styles.
class TextureLibrary {
  static const int tileSize = 64;

  static TextureSample texture(TextureLibraryId id, {Uint8List? customPng}) {
    if (id == TextureLibraryId.custom && customPng != null) {
      final decoded = ImageCodec.decode(customPng, maxEdge: 512);
      if (decoded != null) {
        return TextureSample(
          width: decoded.width,
          height: decoded.height,
          pixels: decoded.pixels,
        );
      }
    }
    return _generateTexture(id == TextureLibraryId.custom ? TextureLibraryId.canvasWeave : id);
  }

  static TextureSample pattern(PatternLibraryId id) {
    final pixels = Uint8List(tileSize * tileSize * 4);
    for (var y = 0; y < tileSize; y++) {
      for (var x = 0; x < tileSize; x++) {
        var v = 180;
        switch (id) {
          case PatternLibraryId.checker:
            v = ((x ~/ 8) + (y ~/ 8)).isEven ? 230 : 40;
            break;
          case PatternLibraryId.dots:
            final dx = (x % 12) - 6;
            final dy = (y % 12) - 6;
            v = (dx * dx + dy * dy) < 10 ? 30 : 220;
            break;
          case PatternLibraryId.stripes:
            v = (x % 10) < 4 ? 40 : 220;
            break;
          case PatternLibraryId.diamonds:
            v = ((x + y) % 12 < 6) ^ ((x - y) % 12 < 6) ? 50 : 210;
            break;
          case PatternLibraryId.grid:
            v = (x % 16 == 0 || y % 16 == 0) ? 40 : 220;
            break;
          case PatternLibraryId.custom:
            v = ((x ~/ 8) + (y ~/ 8)).isEven ? 200 : 80;
            break;
        }
        final i = (y * tileSize + x) * 4;
        pixels[i] = v;
        pixels[i + 1] = v;
        pixels[i + 2] = v;
        pixels[i + 3] = 255;
      }
    }
    return TextureSample(width: tileSize, height: tileSize, pixels: pixels);
  }

  static TextureSample thumbnail(TextureLibraryId id, {int size = 36}) {
    final src = texture(id);
    final pixels = Uint8List(size * size * 4);
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final sx = (x * src.width / size).floor().clamp(0, src.width - 1);
        final sy = (y * src.height / size).floor().clamp(0, src.height - 1);
        final si = (sy * src.width + sx) * 4;
        final di = (y * size + x) * 4;
        pixels[di] = src.pixels[si];
        pixels[di + 1] = src.pixels[si + 1];
        pixels[di + 2] = src.pixels[si + 2];
        pixels[di + 3] = 255;
      }
    }
    return TextureSample(width: size, height: size, pixels: pixels);
  }

  static TextureSample _generateTexture(TextureLibraryId id) {
    final pixels = Uint8List(tileSize * tileSize * 4);
    for (var y = 0; y < tileSize; y++) {
      for (var x = 0; x < tileSize; x++) {
        final n = valueNoise(x / 8, y / 8, id.index + 11);
        final n2 = valueNoise(x / 3.2, y / 3.2, id.index + 29);
        var r = 160, g = 150, b = 140;
        switch (id) {
          case TextureLibraryId.canvasWeave:
            final weave = ((x % 6) < 3 ? 18 : -12) + ((y % 6) < 3 ? 10 : -8);
            r = clamp8(188 + weave + n * 18);
            g = clamp8(176 + weave + n * 14);
            b = clamp8(150 + weave);
            break;
          case TextureLibraryId.watercolorPaper:
            r = clamp8(230 + n * 20 - 10);
            g = clamp8(224 + n2 * 16 - 8);
            b = clamp8(210 + n * 12);
            break;
          case TextureLibraryId.grungeDistress:
            final blot = n > 0.62 ? 40 : 0;
            r = clamp8(90 + n2 * 80 - blot);
            g = clamp8(86 + n * 70 - blot);
            b = clamp8(78 + n2 * 60 - blot);
            break;
          case TextureLibraryId.brushedMetal:
            final brush = math.sin(y * 0.9 + n * 4) * 28;
            r = clamp8(168 + brush + n2 * 10);
            g = clamp8(172 + brush + n2 * 10);
            b = clamp8(178 + brush + n2 * 12);
            break;
          case TextureLibraryId.concrete:
            r = clamp8(140 + n * 50 - 20);
            g = clamp8(138 + n2 * 46 - 18);
            b = clamp8(132 + n * 40 - 16);
            break;
          case TextureLibraryId.halftoneDots:
            final dx = (x % 8) - 4;
            final dy = (y % 8) - 4;
            final d = math.sqrt(dx * dx + dy * dy);
            final v = d < 2.2 + n ? 40 : 220;
            r = g = b = v;
            break;
          case TextureLibraryId.woodGrain:
            final grain = math.sin((x + n * 10) * 0.35) * 30;
            r = clamp8(150 + grain + n2 * 12);
            g = clamp8(104 + grain * 0.7);
            b = clamp8(62 + grain * 0.4);
            break;
          case TextureLibraryId.fineLinen:
            final linen = ((x % 3) == 0 ? 16 : 0) + ((y % 3) == 0 ? 12 : 0);
            r = clamp8(210 + linen + n * 8);
            g = clamp8(204 + linen);
            b = clamp8(190 + linen);
            break;
          case TextureLibraryId.marble:
            final vein = math.sin((x + y) * 0.18 + n * 6);
            r = clamp8(220 + vein * 20);
            g = clamp8(218 + vein * 16);
            b = clamp8(214 + n2 * 18);
            break;
          case TextureLibraryId.filmGrain:
            final grain = hashNoise(x, y, 17) / 0x7fffffff;
            r = g = b = clamp8(80 + grain * 140);
            break;
          case TextureLibraryId.custom:
            r = g = b = 180;
            break;
        }
        final i = (y * tileSize + x) * 4;
        pixels[i] = r;
        pixels[i + 1] = g;
        pixels[i + 2] = b;
        pixels[i + 3] = 255;
      }
    }
    return TextureSample(width: tileSize, height: tileSize, pixels: pixels);
  }
}
