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

class ImageCodec {
  static Uint8List encodePng(Uint8List pixels, int width, int height) {
    final image = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: pixels.buffer,
      bytesOffset: pixels.offsetInBytes,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
    return img.encodePng(image);
  }

  static Uint8List encodeJpg(Uint8List pixels, int width, int height, {int quality = 92}) {
    final image = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: pixels.buffer,
      bytesOffset: pixels.offsetInBytes,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
    return img.encodeJpg(image, quality: quality);
  }

  static Uint8List encodeGif(List<DecodedRaster> frames, {int fps = 12}) {
    final encoder = img.GifEncoder(delay: (100 / fps).round().clamp(2, 50));
    for (final frame in frames) {
      final image = img.Image.fromBytes(
        width: frame.width,
        height: frame.height,
        bytes: frame.pixels.buffer,
        bytesOffset: frame.pixels.offsetInBytes,
        numChannels: 4,
        order: img.ChannelOrder.rgba,
      );
      encoder.addFrame(image);
    }
    return encoder.finish() ?? Uint8List(0);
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

  static Uint8List rgbaFromImage(img.Image image) {
    return image.getBytes(order: img.ChannelOrder.rgba);
  }
}
