import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;

import '../models/document.dart';
import '../models/layer.dart';
import '../models/photo_settings.dart';
import 'image_codec.dart';

class KotaCodec {
  static const String magic = 'KOTA';
  static const int version = 1;

  static Uint8List encode(KotaDocument doc) {
    final archive = Archive();
    final manifest = <String, Object?>{
      'magic': magic,
      'version': version,
      'name': doc.name,
      'width': doc.width,
      'height': doc.height,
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
              'layers': f.layers.map((l) => l.id).toList(),
            },
          )
          .toList(),
    };
    archive.add(ArchiveFile.string('manifest.json', jsonEncode(manifest)));
    for (final layer in doc.layers) {
      archive.add(ArchiveFile.bytes(
        'layers/${layer.id}.png',
        ImageCodec.encodePng(layer.pixels, doc.width, doc.height),
      ));
      if (layer.mask != null) {
        archive.add(ArchiveFile.bytes(
          'masks/${layer.id}.png',
          _encodeMask(layer.mask!, doc.width, doc.height),
        ));
      }
    }
    for (final frame in doc.frames) {
      for (final layer in frame.layers) {
        archive.add(ArchiveFile.bytes(
          'frames/${frame.id}/${layer.id}.png',
          ImageCodec.encodePng(layer.pixels, doc.width, doc.height),
        ));
      }
    }
    if (doc.embeddedPhoto != null) {
      archive.add(ArchiveFile.bytes('photos/embedded.bin', doc.embeddedPhoto!));
    }
    return ZipEncoder().encodeBytes(archive);
  }

  static bool looksLikeKota(Uint8List bytes) {
    if (bytes.length >= 2 && bytes[0] == 0x50 && bytes[1] == 0x4B) {
      try {
        final archive = ZipDecoder().decodeBytes(bytes);
        final manifestFile = archive.findFile('manifest.json');
        if (manifestFile == null) {
          return false;
        }
        final manifest = jsonDecode(utf8.decode(manifestFile.content)) as Map<String, dynamic>;
        return manifest['magic'] == magic;
      } catch (_) {
        return false;
      }
    }
    if (bytes.isNotEmpty && bytes[0] == 0x7B) {
      try {
        final manifest = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
        return manifest['magic'] == magic;
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  static KotaDocument decode(Uint8List bytes) {
    if (bytes.isNotEmpty && bytes[0] == 0x7B) {
      return decodeJson(bytes);
    }
    final archive = ZipDecoder().decodeBytes(bytes);
    final manifestFile = archive.findFile('manifest.json');
    if (manifestFile == null) {
      throw const FormatException('Missing Kota manifest');
    }
    final manifest = jsonDecode(utf8.decode(manifestFile.content)) as Map<String, dynamic>;
    if (manifest['magic'] != magic) {
      throw const FormatException('Not a .kota project');
    }
    final width = manifest['width'] as int;
    final height = manifest['height'] as int;
    final layersJson = (manifest['layers'] as List).cast<dynamic>();
    final layers = <KotaLayer>[];
    for (final raw in layersJson) {
      final json = Map<String, Object?>.from(raw as Map);
      final id = json['id'] as String;
      final png = archive.findFile('layers/$id.png');
      if (png == null) {
        throw FormatException('Missing layer $id');
      }
      final decoded = img.decodePng(png.content);
      if (decoded == null) {
        throw FormatException('Unreadable layer $id');
      }
      Uint8List? mask;
      if (json['hasMask'] == true) {
        final maskFile = archive.findFile('masks/$id.png');
        if (maskFile != null) {
          final maskImg = img.decodePng(maskFile.content);
          if (maskImg != null) {
            final rgba = ImageCodec.rgbaFromImage(maskImg);
            mask = Uint8List(width * height);
            for (var p = 0; p < mask.length; p++) {
              mask[p] = rgba[p * 4];
            }
          }
        }
      }
      layers.add(KotaLayer.fromJson(
        json,
        width: width,
        height: height,
        pixels: ImageCodec.rgbaFromImage(decoded),
        mask: mask,
      ));
    }
    final frames = <AnimFrame>[];
    for (final raw in (manifest['frames'] as List? ?? const [])) {
      final json = Map<String, Object?>.from(raw as Map);
      final frameLayers = <KotaLayer>[];
      for (final layer in layers) {
        final file = archive.findFile('frames/${json['id']}/${layer.id}.png');
        if (file == null) {
          frameLayers.add(layer.duplicate(name: layer.name));
        } else {
          final decoded = img.decodePng(file.content)!;
          frameLayers.add(layer.duplicate(name: layer.name)
            ..pixels = ImageCodec.rgbaFromImage(decoded));
        }
      }
      frames.add(AnimFrame(
        id: json['id'] as String,
        hold: json['hold'] as int? ?? 1,
        layers: frameLayers,
      ));
    }
    final photoFile = archive.findFile('photos/embedded.bin');
    final doc = KotaDocument(
      width: width,
      height: height,
      layers: layers,
      frames: frames,
      fps: manifest['fps'] as int? ?? 12,
      currentFrame: manifest['currentFrame'] as int? ?? 0,
      photo: PhotoSettings.fromJson(
        Map<String, Object?>.from(manifest['photo'] as Map? ?? const {}),
      ),
      name: manifest['name'] as String? ?? 'Untitled',
    );
    doc.activeLayerIndex = manifest['activeLayer'] as int? ?? 0;
    if (photoFile != null) {
      doc.embeddedPhoto = Uint8List.fromList(photoFile.content);
    }
    return doc;
  }

  static KotaDocument decodeJson(Uint8List bytes) {
    final manifest = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    if (manifest['magic'] != magic) {
      throw const FormatException('Not a .kota.json project');
    }
    final width = manifest['width'] as int;
    final height = manifest['height'] as int;
    final layers = <KotaLayer>[];
    for (final raw in (manifest['layers'] as List).cast<dynamic>()) {
      final json = Map<String, Object?>.from(raw as Map);
      Uint8List pixels = Uint8List(width * height * 4);
      final png = json['png'] as String?;
      if (png != null) {
        final decoded = img.decodePng(base64Decode(png));
        if (decoded != null) {
          pixels = ImageCodec.rgbaFromImage(decoded);
        }
      }
      layers.add(KotaLayer.fromJson(
        json,
        width: width,
        height: height,
        pixels: pixels,
      ));
    }
    if (layers.isEmpty) {
      throw const FormatException('JSON Kota project has no layers');
    }
    final doc = KotaDocument(
      width: width,
      height: height,
      layers: layers,
      fps: manifest['fps'] as int? ?? 12,
      currentFrame: manifest['currentFrame'] as int? ?? 0,
      photo: PhotoSettings.fromJson(
        Map<String, Object?>.from(manifest['photo'] as Map? ?? const {}),
      ),
      name: manifest['name'] as String? ?? 'Untitled',
    );
    doc.activeLayerIndex = manifest['activeLayer'] as int? ?? 0;
    return doc;
  }

  static Uint8List encodeJson(KotaDocument doc) {
    final manifest = <String, Object?>{
      'magic': magic,
      'version': version,
      'name': doc.name,
      'width': doc.width,
      'height': doc.height,
      'fps': doc.fps,
      'currentFrame': doc.currentFrame,
      'activeLayer': doc.activeLayerIndex,
      'photo': doc.photo.toJson(),
      'layers': doc.layers
          .map(
            (l) => <String, Object?>{
              ...l.toJson(),
              'png': base64Encode(ImageCodec.encodePng(l.pixels, doc.width, doc.height)),
            },
          )
          .toList(),
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(manifest)));
  }

  static Uint8List _encodeMask(Uint8List mask, int width, int height) {
    final pixels = Uint8List(width * height * 4);
    for (var p = 0; p < mask.length; p++) {
      pixels[p * 4] = mask[p];
      pixels[p * 4 + 1] = mask[p];
      pixels[p * 4 + 2] = mask[p];
      pixels[p * 4 + 3] = 255;
    }
    return ImageCodec.encodePng(pixels, width, height);
  }
}
