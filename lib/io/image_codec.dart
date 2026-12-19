import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../core/kp_limits.dart';

class DecodedRaster {
  const DecodedRaster({
    required this.width,
    required this.height,
    required this.pixels,
  });

  final int width;
  final int height;
  final Uint8List pixels;
}

enum RasterExportFormat { png, jpg, webp, tiff, bmp, gif }

class ImageCodec {
  static const List<String> importExtensions = <String>[
    'png',
    'jpg',
    'jpeg',
    'webp',
    'tiff',
    'tif',
    'bmp',
    'gif',
    'tga',
    'ico',
  ];

  static const List<String> exportExtensions = <String>[
    'png',
    'jpg',
    'jpeg',
    'webp',
    'tiff',
    'tif',
    'bmp',
    'gif',
  ];

  static img.Image imageFromRgba(Uint8List pixels, int width, int height) {
    return img.Image.fromBytes(
      width: width,
      height: height,
      bytes: pixels.buffer,
      bytesOffset: pixels.offsetInBytes,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
  }

  static Uint8List encodePng(Uint8List pixels, int width, int height) {
    return img.encodePng(imageFromRgba(pixels, width, height));
  }

  static Uint8List encodeJpg(Uint8List pixels, int width, int height, {int quality = 92}) {
    return img.encodeJpg(_flattenOnWhite(pixels, width, height), quality: quality);
  }

  static Uint8List encodeWebp(Uint8List pixels, int width, int height) {
    return img.encodeWebP(imageFromRgba(pixels, width, height));
  }

  static Uint8List encodeTiff(Uint8List pixels, int width, int height) {
    return img.encodeTiff(imageFromRgba(pixels, width, height));
  }

  static Uint8List encodeBmp(Uint8List pixels, int width, int height) {
    return img.encodeBmp(_flattenOnWhite(pixels, width, height));
  }

  static Uint8List encodeTga(Uint8List pixels, int width, int height) {
    return img.encodeTga(imageFromRgba(pixels, width, height));
  }

  static Uint8List encodeIco(Uint8List pixels, int width, int height) {
    return img.encodeIco(imageFromRgba(pixels, width, height));
  }

  static Uint8List encodeGif(List<DecodedRaster> frames, {int fps = 12}) {
    final encoder = img.GifEncoder(delay: (100 / fps).round().clamp(2, 50));
    for (final frame in frames) {
      encoder.addFrame(imageFromRgba(frame.pixels, frame.width, frame.height));
    }
    return encoder.finish() ?? Uint8List(0);
  }

  static Uint8List encodeFormat(
    RasterExportFormat format,
    Uint8List pixels,
    int width,
    int height,
  ) {
    switch (format) {
      case RasterExportFormat.png:
        return encodePng(pixels, width, height);
      case RasterExportFormat.jpg:
        return encodeJpg(pixels, width, height);
      case RasterExportFormat.webp:
        return encodeWebp(pixels, width, height);
      case RasterExportFormat.tiff:
        return encodeTiff(pixels, width, height);
      case RasterExportFormat.bmp:
        return encodeBmp(pixels, width, height);
      case RasterExportFormat.gif:
        return encodeGif(<DecodedRaster>[
          DecodedRaster(width: width, height: height, pixels: pixels),
        ]);
    }
  }

  static DecodedRaster? decode(Uint8List bytes, {int? maxEdge}) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      return null;
    }
    var image = decoded;
    final limit = maxEdge ?? TrackLimits.current.photoImportMaxEdge;
    final edge = image.width > image.height ? image.width : image.height;
    if (edge > limit) {
      final scale = limit / edge;
      image = img.copyResize(
        image,
        width: (image.width * scale).round().clamp(1, limit),
        height: (image.height * scale).round().clamp(1, limit),
      );
    }
    return DecodedRaster(
      width: image.width,
      height: image.height,
      pixels: rgbaFromImage(image),
    );
  }

  static List<DecodedRaster> decodeAnimation(Uint8List bytes, {int? maxEdge}) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      return const <DecodedRaster>[];
    }
    final frames = <DecodedRaster>[];
    for (final frame in decoded.frames) {
      var image = frame;
      final limit = maxEdge ?? TrackLimits.current.photoImportMaxEdge;
      final edge = image.width > image.height ? image.width : image.height;
      if (edge > limit) {
        final scale = limit / edge;
        image = img.copyResize(
          image,
          width: (image.width * scale).round().clamp(1, limit),
          height: (image.height * scale).round().clamp(1, limit),
        );
      }
      frames.add(DecodedRaster(
        width: image.width,
        height: image.height,
        pixels: rgbaFromImage(image),
      ));
    }
    return frames;
  }

  static Uint8List rgbaFromImage(img.Image image) {
    return image.getBytes(order: img.ChannelOrder.rgba);
  }

  static img.Image _flattenOnWhite(Uint8List pixels, int width, int height) {
    final flat = Uint8List(pixels.length);
    for (var i = 0; i < pixels.length; i += 4) {
      final a = pixels[i + 3] / 255.0;
      flat[i] = (pixels[i] * a + 255 * (1 - a)).round();
      flat[i + 1] = (pixels[i + 1] * a + 255 * (1 - a)).round();
      flat[i + 2] = (pixels[i + 2] * a + 255 * (1 - a)).round();
      flat[i + 3] = 255;
    }
    return imageFromRgba(flat, width, height);
  }
}
