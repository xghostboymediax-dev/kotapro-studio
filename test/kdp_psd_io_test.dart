import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotapro/io/document_io.dart';
import 'package:kotapro/io/image_codec.dart';
import 'package:kotapro/io/kdp_codec.dart';
import 'package:kotapro/io/kota_codec.dart';
import 'package:kotapro/io/ora_codec.dart';
import 'package:kotapro/io/psd_codec.dart';
import 'package:kotapro/models/blend_mode.dart';
import 'package:kotapro/models/document.dart';
import 'package:kotapro/models/layer_style.dart';

void main() {
  test('.kdp and .psd start with the 8BPS Photoshop header', () {
    final doc = _sampleDoc();
    final kdp = KdpCodec.encode(doc);
    final psd = DocumentIo.exportPsd(doc);
    expect(ascii.decode(kdp.sublist(0, 4)), '8BPS');
    expect(ascii.decode(psd.sublist(0, 4)), '8BPS');
    expect(kdp[5], 1); // version low byte after 4-byte sig + high version byte 0
    expect(PsdCodec.looksLikePsd(kdp), isTrue);
  });

  test('.kdp round-trip preserves layers, styles, animation, and pixels', () {
    final doc = _sampleDoc();
    final restored = KdpCodec.decode(KdpCodec.encode(doc));
    expect(restored.name, 'Roundtrip');
    expect(restored.width, 8);
    expect(restored.height, 8);
    expect(restored.layers, hasLength(2));
    expect(restored.layers[0].name, 'Background');
    expect(restored.layers[1].name, 'Ink');
    expect(restored.layers[1].visible, isFalse);
    expect(restored.layers[1].opacity, closeTo(0.5, 0.01));
    expect(restored.layers[1].blendMode, KotaBlendMode.multiply);
    expect(restored.layers[1].pixels[0], 12);
    expect(restored.layers[1].pixels[1], 34);
    expect(restored.layers[1].pixels[2], 56);
    expect(restored.layers[1].pixels[3], 255);
    expect(restored.layers[1].styles.map((s) => s.kind).toList(), <LayerStyleKind>[
      LayerStyleKind.stroke,
      LayerStyleKind.dropShadow,
    ]);
    expect(restored.frames, hasLength(1));
    expect(restored.frames.first.hold, 2);
    expect(restored.fps, 10);
    expect(restored.embeddedPhoto, isNotNull);
    expect(PsdCodec.readKotaMetadata(KdpCodec.encode(doc))?['magic'], 'KDP');
  });

  test('PSD reader opens a multi-layer document written by KotaPro', () {
    final doc = _sampleDoc();
    final restored = PsdCodec.decode(PsdCodec.encode(doc));
    expect(restored.layers, hasLength(2));
    expect(restored.layers[1].name, 'Ink');
    expect(restored.layers[1].blendMode, KotaBlendMode.multiply);
    expect(restored.layers[1].visible, isFalse);
    expect(restored.layers[1].pixels[3], 255);
  });

  test('RLE/PackBits PSD channels decode to the original pixels', () {
    final bytes = _rlePsd();
    expect(ascii.decode(bytes.sublist(0, 4)), '8BPS');
    final doc = PsdCodec.decode(bytes);
    expect(doc.width, 4);
    expect(doc.height, 2);
    expect(doc.layers, hasLength(1));
    expect(doc.layers.first.name, 'RLE');
    expect(doc.layers.first.pixels[0], 10);
    expect(doc.layers.first.pixels[1], 20);
    expect(doc.layers.first.pixels[2], 30);
    expect(doc.layers.first.pixels[3], 255);
    expect(doc.layers.first.pixels[4], 10);
  });

  test('PSD without layer records falls back to the merged composite', () {
    final bytes = _flatPsd();
    final doc = PsdCodec.decode(bytes);
    expect(doc.layers, hasLength(1));
    expect(doc.layers.first.pixels[0], 200);
    expect(doc.layers.first.pixels[1], 10);
    expect(doc.layers.first.pixels[2], 10);
    expect(doc.layers.first.pixels[3], 255);
  });

  test('.ora import restores stacked layers, opacity, and names', () {
    final bytes = _oraFile();
    expect(OraCodec.looksLikeOra(bytes), isTrue);
    final doc = OraCodec.decode(bytes);
    expect(doc.width, 4);
    expect(doc.height, 4);
    expect(doc.layers, hasLength(2));
    expect(doc.layers.first.name, 'Paper');
    expect(doc.layers.last.name, 'Ink');
    expect(doc.layers.last.opacity, closeTo(0.4, 0.001));
    expect(doc.layers.last.blendMode, KotaBlendMode.multiply);
    expect(doc.layers.last.pixels[3], 255);
  });

  test('legacy .kota and .kota.json still open', () {
    final doc = _sampleDoc();
    final kota = KotaCodec.decode(KotaCodec.encode(doc));
    expect(kota.layers[1].pixels[0], 12);
    final json = KotaCodec.decode(KotaCodec.encodeJson(doc));
    expect(json.name, 'Roundtrip');
    expect(json.layers[1].blendMode, KotaBlendMode.multiply);
    final opened = DocumentIo.open(KotaCodec.encode(doc), filename: 'art.kota');
    expect(opened.kind, OpenedKind.layered);
  });

  test('raster import and export round-trip common photo formats', () {
    final pixels = Uint8List(4 * 4 * 4);
    for (var i = 0; i < pixels.length; i += 4) {
      pixels[i] = 12;
      pixels[i + 1] = 80;
      pixels[i + 2] = 160;
      pixels[i + 3] = 255;
    }
    final formats = <String, Uint8List>{
      'png': ImageCodec.encodePng(pixels, 4, 4),
      'jpg': ImageCodec.encodeJpg(pixels, 4, 4),
      'webp': ImageCodec.encodeWebp(pixels, 4, 4),
      'tiff': ImageCodec.encodeTiff(pixels, 4, 4),
      'bmp': ImageCodec.encodeBmp(pixels, 4, 4),
      'gif': ImageCodec.encodeGif(<DecodedRaster>[
        DecodedRaster(width: 4, height: 4, pixels: pixels),
      ]),
      'tga': ImageCodec.encodeTga(pixels, 4, 4),
      'ico': ImageCodec.encodeIco(pixels, 4, 4),
    };
    for (final entry in formats.entries) {
      expect(entry.value, isNotEmpty, reason: entry.key);
      final decoded = ImageCodec.decode(entry.value);
      expect(decoded, isNotNull, reason: entry.key);
      expect(decoded!.width, 4, reason: entry.key);
      expect(decoded.height, 4, reason: entry.key);
      final opened = DocumentIo.open(entry.value, filename: 'photo.${entry.key}');
      expect(opened.kind, OpenedKind.raster, reason: entry.key);
      expect(opened.document.layers, isNotEmpty, reason: entry.key);
    }
    final exported = DocumentIo.exportRaster(
      DocumentIo.documentFromRaster(DecodedRaster(width: 4, height: 4, pixels: pixels)),
      RasterExportFormat.webp,
    );
    expect(ImageCodec.decode(exported), isNotNull);
  });
}

KotaDocument _sampleDoc() {
  final doc = KotaDocument(width: 8, height: 8, name: 'Roundtrip');
  doc.layers[1].name = 'Ink';
  doc.layers[1].visible = false;
  doc.layers[1].opacity = 0.5;
  doc.layers[1].blendMode = KotaBlendMode.multiply;
  doc.layers[1].styles = <LayerStyle>[
    LayerStyle(kind: LayerStyleKind.stroke, enabled: true, color: 0xFFFF603B),
    LayerStyle(kind: LayerStyleKind.dropShadow, enabled: true),
  ];
  doc.layers[1].pixels[0] = 12;
  doc.layers[1].pixels[1] = 34;
  doc.layers[1].pixels[2] = 56;
  doc.layers[1].pixels[3] = 255;
  doc.frames.add(AnimFrame(
    id: 'f1',
    hold: 2,
    layers: doc.layers.map((l) => l.duplicate(name: l.name)).toList(),
  ));
  doc.fps = 10;
  doc.embeddedPhoto = Uint8List.fromList(doc.layers[0].pixels);
  return doc;
}

Uint8List _oraFile() {
  Uint8List solid(int r, int g, int b) {
    final pixels = Uint8List(4 * 4 * 4);
    for (var i = 0; i < pixels.length; i += 4) {
      pixels[i] = r;
      pixels[i + 1] = g;
      pixels[i + 2] = b;
      pixels[i + 3] = 255;
    }
    return ImageCodec.encodePng(pixels, 4, 4);
  }

  final archive = Archive()
    ..add(ArchiveFile.string('mimetype', 'image/openraster'))
    ..add(ArchiveFile.string(
      'stack.xml',
      '''<?xml version="1.0" encoding="UTF-8"?>
<image version="0.0.3" w="4" h="4">
  <stack>
    <layer name="Ink" src="data/ink.png" opacity="0.4" composite-op="svg:multiply"/>
    <layer name="Paper" src="data/paper.png"/>
  </stack>
</image>
''',
    ))
    ..add(ArchiveFile.bytes('data/ink.png', solid(255, 96, 59)))
    ..add(ArchiveFile.bytes('data/paper.png', solid(247, 245, 239)))
    ..add(ArchiveFile.bytes('mergedimage.png', solid(247, 245, 239)));
  return ZipEncoder().encodeBytes(archive);
}

Uint8List _flatPsd() {
  final out = BytesBuilder();
  void u16(int v) {
    out.addByte((v >> 8) & 0xFF);
    out.addByte(v & 0xFF);
  }

  void u32(int v) {
    out.addByte((v >> 24) & 0xFF);
    out.addByte((v >> 16) & 0xFF);
    out.addByte((v >> 8) & 0xFF);
    out.addByte(v & 0xFF);
  }

  out.add(ascii.encode('8BPS'));
  u16(1);
  out.add(Uint8List(6));
  u16(3);
  u32(1);
  u32(1);
  u16(8);
  u16(3);
  u32(0);
  u32(0);
  u32(0);
  u16(0);
  out.add(<int>[200, 10, 10]);
  return out.takeBytes();
}

Uint8List _rlePsd() {
  // 4x2 RGB layer, PackBits rows of repeating pixels.
  void u16(BytesBuilder b, int v) {
    b.addByte((v >> 8) & 0xFF);
    b.addByte(v & 0xFF);
  }

  void i16(BytesBuilder b, int v) => u16(b, v & 0xFFFF);

  void u32(BytesBuilder b, int v) {
    b.addByte((v >> 24) & 0xFF);
    b.addByte((v >> 16) & 0xFF);
    b.addByte((v >> 8) & 0xFF);
    b.addByte(v & 0xFF);
  }

  void i32(BytesBuilder b, int v) => u32(b, v);

  Uint8List packRow(int value) => Uint8List.fromList(<int>[0xFD, value]); // repeat 4
  List<int> channelBlob(int value) {
    final row = packRow(value);
    final blob = BytesBuilder();
    u16(blob, 1); // RLE
    u16(blob, row.length);
    u16(blob, row.length);
    blob.add(row);
    blob.add(row);
    return blob.takeBytes();
  }

  final alpha = channelBlob(255);
  final red = channelBlob(10);
  final green = channelBlob(20);
  final blue = channelBlob(30);

  final layerInfo = BytesBuilder();
  i16(layerInfo, -1);
  i32(layerInfo, 0);
  i32(layerInfo, 0);
  i32(layerInfo, 2);
  i32(layerInfo, 4);
  u16(layerInfo, 4);
  void channelHead(int id, int length) {
    i16(layerInfo, id);
    u32(layerInfo, length);
  }

  channelHead(-1, alpha.length);
  channelHead(0, red.length);
  channelHead(1, green.length);
  channelHead(2, blue.length);
  layerInfo.add(ascii.encode('8BIMnorm'));
  layerInfo.addByte(255);
  layerInfo.addByte(0);
  layerInfo.addByte(0x08);
  layerInfo.addByte(0);
  final extra = BytesBuilder();
  extra.add(<int>[0, 0, 0, 0]); // mask
  extra.add(<int>[0, 0, 0, 0]); // ranges
  extra.addByte(3);
  extra.add(ascii.encode('RLE'));
  final extraBytes = extra.takeBytes();
  u32(layerInfo, extraBytes.length);
  layerInfo.add(extraBytes);
  layerInfo.add(alpha);
  layerInfo.add(red);
  layerInfo.add(green);
  layerInfo.add(blue);
  var info = layerInfo.takeBytes();
  if (info.length.isOdd) {
    info = Uint8List.fromList(<int>[...info, 0]);
  }

  final section = BytesBuilder();
  u32(section, info.length);
  section.add(info);
  section.add(<int>[0, 0, 0, 0]);
  final sectionBytes = section.takeBytes();

  final out = BytesBuilder();
  out.add(ascii.encode('8BPS'));
  u16(out, 1);
  out.add(Uint8List(6));
  u16(out, 4);
  u32(out, 2);
  u32(out, 4);
  u16(out, 8);
  u16(out, 3);
  u32(out, 0);
  u32(out, 0);
  u32(out, sectionBytes.length);
  out.add(sectionBytes);
  u16(out, 0);
  out.add(List<int>.filled(8, 10));
  out.add(List<int>.filled(8, 20));
  out.add(List<int>.filled(8, 30));
  out.add(List<int>.filled(8, 255));
  return out.takeBytes();
}
