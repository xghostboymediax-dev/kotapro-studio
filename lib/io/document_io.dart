import 'dart:typed_data';

import '../core/kp_limits.dart';
import '../engine/compositor.dart';
import '../models/document.dart';
import '../models/layer.dart';
import 'image_codec.dart';
import 'kdp_codec.dart';
import 'kota_codec.dart';
import 'ora_codec.dart';
import 'psd_codec.dart';

enum OpenedKind { layered, raster }

class OpenedDocument {
  const OpenedDocument({
    required this.document,
    required this.kind,
    required this.format,
  });

  final KotaDocument document;
  final OpenedKind kind;
  final String format;
}

/// Unified open / save / export for KotaPro projects and photo formats.
class DocumentIo {
  static const List<String> openExtensions = <String>[
    'kdp',
    'psd',
    'ora',
    'kota',
    'json',
    ...ImageCodec.importExtensions,
  ];

  static const List<String> saveExtensions = <String>['kdp'];

  static OpenedDocument open(Uint8List bytes, {String? filename}) {
    final ext = _extension(filename);
    if (PsdCodec.looksLikePsd(bytes) || ext == 'kdp' || ext == 'psd') {
      try {
        final doc = KdpCodec.decode(bytes);
        return OpenedDocument(
          document: _clamp(doc),
          kind: OpenedKind.layered,
          format: ext == 'psd' ? 'psd' : 'kdp',
        );
      } catch (_) {
        final raster = ImageCodec.decode(bytes);
        if (raster != null) {
          return OpenedDocument(
            document: documentFromRaster(raster, name: _basename(filename)),
            kind: OpenedKind.raster,
            format: 'psd',
          );
        }
        rethrow;
      }
    }
    if (OraCodec.looksLikeOra(bytes) || ext == 'ora') {
      return OpenedDocument(
        document: _clamp(OraCodec.decode(bytes)),
        kind: OpenedKind.layered,
        format: 'ora',
      );
    }
    if (KotaCodec.looksLikeKota(bytes) || ext == 'kota' || filename?.endsWith('.kota.json') == true) {
      return OpenedDocument(
        document: _clamp(KotaCodec.decode(bytes)),
        kind: OpenedKind.layered,
        format: 'kota',
      );
    }
    final raster = ImageCodec.decode(bytes);
    if (raster == null) {
      throw const FormatException('Unrecognized or unreadable file');
    }
    return OpenedDocument(
      document: documentFromRaster(raster, name: _basename(filename)),
      kind: OpenedKind.raster,
      format: ext ?? 'raster',
    );
  }

  static KotaDocument documentFromRaster(DecodedRaster raster, {String? name}) {
    final fitted = TrackLimits.current.clampCanvas(raster.width, raster.height);
    final pixels = (fitted.width == raster.width && fitted.height == raster.height)
        ? raster.pixels
        : _resizeNearest(raster, fitted.width, fitted.height);
    final background = KotaLayer(
      name: 'Background',
      width: fitted.width,
      height: fitted.height,
      pixels: pixels,
    );
    final doc = KotaDocument(
      width: fitted.width,
      height: fitted.height,
      layers: <KotaLayer>[background],
      name: name ?? 'Untitled',
    );
    doc.activeLayerIndex = 0;
    return doc;
  }

  static Uint8List saveKdp(KotaDocument doc) => KdpCodec.encode(doc);

  static Uint8List exportPsd(KotaDocument doc) => KdpCodec.encode(doc);

  static Uint8List exportRaster(KotaDocument doc, RasterExportFormat format) {
    if (format == RasterExportFormat.gif) {
      return exportGif(doc);
    }
    final raster = Compositor.composite(doc);
    return ImageCodec.encodeFormat(format, raster.pixels, raster.width, raster.height);
  }

  static Uint8List exportGif(KotaDocument doc) {
    final frames = <DecodedRaster>[];
    if (doc.frames.isEmpty) {
      final raster = Compositor.composite(doc);
      frames.add(DecodedRaster(width: raster.width, height: raster.height, pixels: raster.pixels));
    } else {
      final live = doc.layers;
      for (final frame in doc.frames) {
        doc.layers = frame.layers;
        final raster = Compositor.composite(doc);
        for (var h = 0; h < frame.hold; h++) {
          frames.add(DecodedRaster(width: raster.width, height: raster.height, pixels: raster.pixels));
        }
      }
      doc.layers = live;
    }
    return ImageCodec.encodeGif(frames, fps: doc.fps);
  }

  static KotaDocument _clamp(KotaDocument doc) => doc;

  static String? _extension(String? filename) {
    if (filename == null) {
      return null;
    }
    final lower = filename.toLowerCase();
    if (lower.endsWith('.kota.json')) {
      return 'kota';
    }
    final dot = lower.lastIndexOf('.');
    if (dot < 0 || dot == lower.length - 1) {
      return null;
    }
    return lower.substring(dot + 1);
  }

  static String? _basename(String? filename) {
    if (filename == null || filename.isEmpty) {
      return null;
    }
    final slash = filename.replaceAll('\\', '/').split('/').last;
    final dot = slash.lastIndexOf('.');
    return dot <= 0 ? slash : slash.substring(0, dot);
  }

  static Uint8List _resizeNearest(DecodedRaster src, int dw, int dh) {
    final dst = Uint8List(dw * dh * 4);
    for (var y = 0; y < dh; y++) {
      final sy = (y * src.height / dh).floor().clamp(0, src.height - 1);
      for (var x = 0; x < dw; x++) {
        final sx = (x * src.width / dw).floor().clamp(0, src.width - 1);
        final si = (sy * src.width + sx) * 4;
        final di = (y * dw + x) * 4;
        dst[di] = src.pixels[si];
        dst[di + 1] = src.pixels[si + 1];
        dst[di + 2] = src.pixels[si + 2];
        dst[di + 3] = src.pixels[si + 3];
      }
    }
    return dst;
  }
}
