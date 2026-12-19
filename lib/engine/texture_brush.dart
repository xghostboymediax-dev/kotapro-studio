import 'dart:typed_data';

import 'pixels.dart';

class TextureBrush {
  static TextureStamp extract({
    required Uint8List pixels,
    required int width,
    required int height,
    double threshold = 0.82,
    bool invert = false,
  }) {
    final out = Uint8List(pixels.length);
    for (var i = 0; i < pixels.length; i += 4) {
      final lum = luminance(pixels[i], pixels[i + 1], pixels[i + 2]);
      var alpha = invert ? lum : (1 - lum);
      if (lum >= threshold && !invert) {
        alpha = 0;
      }
      if (lum <= (1 - threshold) && invert) {
        alpha = 0;
      }
      out[i] = pixels[i];
      out[i + 1] = pixels[i + 1];
      out[i + 2] = pixels[i + 2];
      out[i + 3] = clamp8(alpha * pixels[i + 3]);
    }
    return TextureStamp(width: width, height: height, pixels: out);
  }
}

class TextureStamp {
  const TextureStamp({
    required this.width,
    required this.height,
    required this.pixels,
  });

  final int width;
  final int height;
  final Uint8List pixels;
}
