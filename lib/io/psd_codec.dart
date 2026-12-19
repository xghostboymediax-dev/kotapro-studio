import 'dart:convert';
import 'dart:typed_data';

import '../core/pixel_scale.dart';
import '../core/ppi.dart';
import '../engine/compositor.dart';
import '../models/blend_mode.dart';
import '../models/document.dart';
import '../models/layer.dart';
import '../models/layer_style.dart';
import '../models/photo_settings.dart';

/// Adobe Photoshop PSD (`8BPS`) reader and writer.
///
/// Writes RGB 8-bit documents with per-layer RGBA (and optional mask)
/// channels, Pascal + Unicode names, opacity, visibility, blend-mode keys,
/// and a merged composite. Reads uncompressed and PackBits/RLE channels.
class PsdCodec {
  static const String signature = '8BPS';
  static const int kotaResourceId = 4010;
  static const String kotaResourceName = 'KotaPro';

  static bool looksLikePsd(Uint8List bytes) {
    return bytes.length >= 4 &&
        bytes[0] == 0x38 &&
        bytes[1] == 0x42 &&
        bytes[2] == 0x50 &&
        bytes[3] == 0x53;
  }

  static Uint8List encode(
    KotaDocument doc, {
    Map<String, Object?>? kotaMetadata,
  }) {
    final writer = _PsdWriter(doc, kotaMetadata: kotaMetadata);
    return writer.encode();
  }

  static KotaDocument decode(Uint8List bytes) {
    return _PsdReader(bytes).decode();
  }

  static Map<String, Object?>? readKotaMetadata(Uint8List bytes) {
    if (!looksLikePsd(bytes)) {
      return null;
    }
    try {
      return _PsdReader(bytes).readKotaMetadata();
    } catch (_) {
      return null;
    }
  }

  static String blendKey(KotaBlendMode mode) {
    switch (mode) {
      case KotaBlendMode.normal:
        return 'norm';
      case KotaBlendMode.multiply:
        return 'mul ';
      case KotaBlendMode.screen:
        return 'scrn';
      case KotaBlendMode.overlay:
        return 'over';
      case KotaBlendMode.darken:
        return 'dark';
      case KotaBlendMode.lighten:
        return 'lite';
      case KotaBlendMode.colorDodge:
        return 'div ';
      case KotaBlendMode.colorBurn:
        return 'idiv';
      case KotaBlendMode.hardLight:
        return 'hLit';
      case KotaBlendMode.softLight:
        return 'sLit';
      case KotaBlendMode.difference:
        return 'diff';
      case KotaBlendMode.exclusion:
        return 'smud';
      case KotaBlendMode.hue:
        return 'hue ';
      case KotaBlendMode.saturation:
        return 'sat ';
      case KotaBlendMode.color:
        return 'colr';
      case KotaBlendMode.luminosity:
        return 'lum ';
    }
  }

  static KotaBlendMode blendFromKey(String key) {
    switch (key) {
      case 'mul ':
        return KotaBlendMode.multiply;
      case 'scrn':
        return KotaBlendMode.screen;
      case 'over':
        return KotaBlendMode.overlay;
      case 'dark':
        return KotaBlendMode.darken;
      case 'lite':
        return KotaBlendMode.lighten;
      case 'div ':
        return KotaBlendMode.colorDodge;
      case 'idiv':
        return KotaBlendMode.colorBurn;
      case 'hLit':
        return KotaBlendMode.hardLight;
      case 'sLit':
        return KotaBlendMode.softLight;
      case 'diff':
        return KotaBlendMode.difference;
      case 'smud':
        return KotaBlendMode.exclusion;
      case 'hue ':
        return KotaBlendMode.hue;
      case 'sat ':
        return KotaBlendMode.saturation;
      case 'colr':
        return KotaBlendMode.color;
      case 'lum ':
        return KotaBlendMode.luminosity;
      default:
        return KotaBlendMode.normal;
    }
  }
}

class _PsdWriter {
  _PsdWriter(this.doc, {this.kotaMetadata});

  final KotaDocument doc;
  final Map<String, Object?>? kotaMetadata;

  Uint8List encode() {
    final out = BytesBuilder(copy: false);
    _writeHeader(out);
    _writeSection(out, Uint8List(0)); // Color mode data
    _writeSection(out, _imageResources());
    _writeSection(out, _layerAndMask());
    out.add(_mergedImage());
    return out.takeBytes();
  }

  void _writeSection(BytesBuilder out, Uint8List data) {
    _u32(out, data.length);
    out.add(data);
  }

  void _writeHeader(BytesBuilder out) {
    out.add(ascii.encode(PsdCodec.signature));
    _u16(out, 1);
    out.add(Uint8List(6));
    _u16(out, 4); // RGBA merged image
    _u32(out, doc.height);
    _u32(out, doc.width);
    _u16(out, 8);
    _u16(out, 3); // RGB
  }

  Uint8List _imageResources() {
    final out = BytesBuilder(copy: false);
    _writeResource(out, 1005, '', _resolutionInfo());
    if (kotaMetadata != null) {
      final payload = utf8.encode(jsonEncode(kotaMetadata));
      _writeResource(out, PsdCodec.kotaResourceId, PsdCodec.kotaResourceName, payload);
    }
    return out.takeBytes();
  }

  Uint8List _resolutionInfo() {
    final out = BytesBuilder(copy: false);
    final fixed = PpiMath.ppiToFixed16(doc.ppi);
    _u32(out, fixed);
    _u16(out, 1);
    _u16(out, 1);
    _u32(out, fixed);
    _u16(out, 1);
    _u16(out, 1);
    return out.takeBytes();
  }

  void _writeResource(BytesBuilder out, int id, String name, List<int> data) {
    out.add(ascii.encode('8BIM'));
    _u16(out, id);
    _pascal(out, name, padEven: true);
    _u32(out, data.length);
    out.add(data);
    if (data.length.isOdd) {
      out.addByte(0);
    }
  }

  Uint8List _layerAndMask() {
    final layers = doc.layers;
    final info = BytesBuilder(copy: false);
    _i16(info, layers.isEmpty ? 0 : -layers.length);
    final channelBlobs = <Uint8List>[];
    for (final layer in layers) {
      channelBlobs.add(_writeLayerRecord(info, layer));
    }
    for (final blob in channelBlobs) {
      info.add(blob);
    }
    var layerInfo = info.takeBytes();
    if (layerInfo.length.isOdd) {
      layerInfo = Uint8List.fromList(<int>[...layerInfo, 0]);
    }
    final out = BytesBuilder(copy: false);
    _u32(out, layerInfo.length);
    out.add(layerInfo);
    _u32(out, 0); // global layer mask info
    return out.takeBytes();
  }

  Uint8List _writeLayerRecord(BytesBuilder info, KotaLayer layer) {
    _i32(info, 0);
    _i32(info, 0);
    _i32(info, doc.height);
    _i32(info, doc.width);

    final channels = <int, Uint8List>{
      -1: _plane(layer.pixels, 3),
      0: _plane(layer.pixels, 0),
      1: _plane(layer.pixels, 1),
      2: _plane(layer.pixels, 2),
    };
    if (layer.mask != null) {
      channels[-2] = Uint8List.fromList(layer.mask!);
    }
    _u16(info, channels.length);
    final blobs = <Uint8List>[];
    for (final entry in channels.entries) {
      final blob = _channelBlob(entry.value);
      blobs.add(blob);
      _i16(info, entry.key);
      _u32(info, blob.length);
    }

    info.add(ascii.encode('8BIM'));
    info.add(ascii.encode(PsdCodec.blendKey(layer.blendMode)));
    info.addByte((layer.opacity.clamp(0, 1) * 255).round());
    info.addByte(layer.clippingMask ? 1 : 0);
    info.addByte(layer.visible ? 0x08 : 0x0A);
    info.addByte(0);

    final extra = BytesBuilder(copy: false);
    if (layer.mask != null) {
      _u32(extra, 20);
      _i32(extra, 0);
      _i32(extra, 0);
      _i32(extra, doc.height);
      _i32(extra, doc.width);
      extra.addByte(0);
      extra.addByte(0);
      _u16(extra, 0);
    } else {
      _u32(extra, 0);
    }
    _u32(extra, 0); // blending ranges
    _pascal(extra, layer.name, padTo4: true);
    _writeLuni(extra, layer.name);
    final extraBytes = extra.takeBytes();
    _u32(info, extraBytes.length);
    info.add(extraBytes);

    final channelData = BytesBuilder(copy: false);
    for (final blob in blobs) {
      channelData.add(blob);
    }
    return channelData.takeBytes();
  }

  Uint8List _channelBlob(Uint8List plane) {
    final out = BytesBuilder(copy: false);
    _u16(out, 0); // uncompressed
    out.add(plane);
    return out.takeBytes();
  }

  Uint8List _plane(Uint8List rgba, int channel) {
    final plane = Uint8List(doc.width * doc.height);
    for (var p = 0; p < plane.length; p++) {
      plane[p] = rgba[p * 4 + channel];
    }
    return plane;
  }

  Uint8List _mergedImage() {
    final composite = Compositor.composite(doc);
    final out = BytesBuilder(copy: false);
    _u16(out, 0);
    for (var c = 0; c < 4; c++) {
      final channel = c == 3 ? 3 : c;
      out.add(_plane(composite.pixels, channel));
    }
    return out.takeBytes();
  }

  void _writeLuni(BytesBuilder out, String name) {
    final units = name.codeUnits;
    final data = BytesBuilder(copy: false);
    _u32(data, units.length);
    for (final unit in units) {
      _u16(data, unit);
    }
    final payload = data.takeBytes();
    out.add(ascii.encode('8BIM'));
    out.add(ascii.encode('luni'));
    _u32(out, payload.length);
    out.add(payload);
    if (payload.length.isOdd) {
      out.addByte(0);
    }
  }
}

class _PsdReader {
  _PsdReader(this.bytes) : data = ByteData.sublistView(bytes);

  final Uint8List bytes;
  final ByteData data;
  int offset = 0;

  int width = 0;
  int height = 0;
  int channels = 0;
  int depth = 8;
  int colorMode = 3;

  KotaDocument decode() {
    _readHeader();
    _skipSection(); // color mode
    final resources = _readResources();
    final layers = _readLayers();
    if (layers.isEmpty) {
      final composite = _readMerged();
      layers.add(KotaLayer(
        name: 'Background',
        width: width,
        height: height,
        pixels: composite,
      ));
    }
    final doc = KotaDocument(
      width: width,
      height: height,
      layers: layers,
      name: 'Untitled',
      ppi: resources.ppi ?? 72,
    );
    doc.activeLayerIndex = layers.length - 1;
    final meta = resources.kota;
    if (meta != null) {
      _applyMetadata(doc, meta);
    }
    return doc;
  }

  Map<String, Object?>? readKotaMetadata() {
    _readHeader();
    _skipSection();
    final resources = _readResources();
    return resources.kota;
  }

  void _readHeader() {
    if (bytes.length < 26) {
      throw const FormatException('PSD header is truncated');
    }
    final sig = _ascii(4);
    if (sig != PsdCodec.signature) {
      throw const FormatException('Not a Photoshop PSD (missing 8BPS header)');
    }
    final version = _u16();
    if (version != 1) {
      throw FormatException('Unsupported PSD version $version');
    }
    offset += 6;
    channels = _u16();
    height = _u32();
    width = _u32();
    depth = _u16();
    colorMode = _u16();
    if (width <= 0 || height <= 0) {
      throw const FormatException('PSD has invalid dimensions');
    }
    if (depth != 8 && depth != 16) {
      throw FormatException('Unsupported PSD depth $depth');
    }
  }

  void _skipSection() {
    final length = _u32();
    offset += length;
  }

  _PsdResources _readResources() {
    final length = _u32();
    final end = offset + length;
    Map<String, Object?>? kota;
    int? ppi;
    while (offset + 8 <= end) {
      final sig = _ascii(4);
      final id = _u16();
      final nameLen = _u8();
      offset += nameLen;
      if ((nameLen + 1).isOdd) {
        offset += 1;
      }
      final size = _u32();
      final payload = _take(size);
      if (size.isOdd) {
        offset += 1;
      }
      if (sig == '8BIM' && id == 1005 && payload.length >= 4) {
        final fixed = (payload[0] << 24) | (payload[1] << 16) | (payload[2] << 8) | payload[3];
        ppi = PpiMath.ppiFromFixed16(fixed);
      }
      if (sig == '8BIM' && id == PsdCodec.kotaResourceId) {
        try {
          final decoded = jsonDecode(utf8.decode(payload));
          if (decoded is Map) {
            kota = Map<String, Object?>.from(decoded);
          }
        } catch (_) {}
      }
    }
    offset = end;
    return _PsdResources(kota: kota, ppi: ppi);
  }

  List<KotaLayer> _readLayers() {
    final sectionLength = _u32();
    final sectionEnd = offset + sectionLength;
    if (sectionLength == 0) {
      return <KotaLayer>[];
    }
    var layerInfoLength = _u32();
    if (layerInfoLength.isOdd) {
      layerInfoLength += 1;
    }
    final layerInfoEnd = offset + layerInfoLength;
    if (layerInfoLength < 2) {
      offset = sectionEnd;
      return <KotaLayer>[];
    }
    var count = _i16();
    if (count < 0) {
      count = -count;
    }
    final records = <_LayerRecord>[];
    for (var i = 0; i < count; i++) {
      records.add(_readLayerRecord());
    }
    final layers = <KotaLayer>[];
    for (final record in records) {
      layers.add(_readLayerPixels(record));
    }
    offset = layerInfoEnd > offset ? layerInfoEnd : offset;
    offset = sectionEnd;
    return layers;
  }

  _LayerRecord _readLayerRecord() {
    final top = _i32();
    final left = _i32();
    final bottom = _i32();
    final right = _i32();
    final channelCount = _u16();
    final channels = <_ChannelInfo>[];
    for (var i = 0; i < channelCount; i++) {
      channels.add(_ChannelInfo(_i16(), _u32()));
    }
    final sig = _ascii(4);
    if (sig != '8BIM') {
      throw const FormatException('Invalid PSD layer blend signature');
    }
    final blend = _ascii(4);
    final opacity = _u8();
    final clipping = _u8();
    final flags = _u8();
    offset += 1;
    final extraLen = _u32();
    final extraEnd = offset + extraLen;
    var name = 'Layer';
    if (extraLen >= 4) {
      final maskLen = _u32();
      offset += maskLen;
      if (offset + 4 <= extraEnd) {
        final ranges = _u32();
        offset += ranges;
      }
      if (offset < extraEnd) {
        final nameLen = _u8();
        name = latin1.decode(_take(nameLen), allowInvalid: true);
        final pad = (4 - ((nameLen + 1) % 4)) % 4;
        offset += pad;
      }
      while (offset + 12 <= extraEnd) {
        final extraSig = _ascii(4);
        if (extraSig != '8BIM' && extraSig != '8B64') {
          break;
        }
        final key = _ascii(4);
        final size = _u32();
        final payload = _take(size);
        if (size.isOdd) {
          offset += 1;
        }
        if (key == 'luni' && payload.length >= 4) {
          final units = ByteData.sublistView(payload).getUint32(0);
          final codes = <int>[];
          for (var i = 0; i < units && 4 + i * 2 + 1 < payload.length; i++) {
            codes.add(ByteData.sublistView(payload).getUint16(4 + i * 2));
          }
          if (codes.isNotEmpty) {
            name = String.fromCharCodes(codes);
          }
        }
      }
    }
    offset = extraEnd;
    return _LayerRecord(
      top: top,
      left: left,
      bottom: bottom,
      right: right,
      channels: channels,
      blend: blend,
      opacity: opacity,
      clipping: clipping != 0,
      visible: (flags & 0x02) == 0,
      name: name.isEmpty ? 'Layer' : name,
    );
  }

  KotaLayer _readLayerPixels(_LayerRecord record) {
    final lw = (record.right - record.left).clamp(0, 30000);
    final lh = (record.bottom - record.top).clamp(0, 30000);
    final planes = <int, Uint8List>{};
    for (final channel in record.channels) {
      final start = offset;
      planes[channel.id] = _readChannel(lw, lh);
      offset = start + channel.length;
    }
    final pixels = Uint8List(width * height * 4);
    final mask = planes.containsKey(-2) ? Uint8List(width * height) : null;
    if (mask != null) {
      mask.fillRange(0, mask.length, 255);
    }
    for (var y = 0; y < lh; y++) {
      final dy = record.top + y;
      if (dy < 0 || dy >= height) {
        continue;
      }
      for (var x = 0; x < lw; x++) {
        final dx = record.left + x;
        if (dx < 0 || dx >= width) {
          continue;
        }
        final si = y * lw + x;
        final di = (dy * width + dx) * 4;
        pixels[di] = _sample(planes[0], si, 0);
        pixels[di + 1] = _sample(planes[1] ?? planes[0], si, 0);
        pixels[di + 2] = _sample(planes[2] ?? planes[0], si, 0);
        pixels[di + 3] = planes.containsKey(-1) ? _sample(planes[-1], si, 255) : 255;
        if (mask != null) {
          mask[dy * width + dx] = _sample(planes[-2], si, 255);
        }
      }
    }
    return KotaLayer(
      name: record.name,
      width: width,
      height: height,
      pixels: pixels,
      visible: record.visible,
      opacity: record.opacity / 255.0,
      blendMode: PsdCodec.blendFromKey(record.blend),
      clippingMask: record.clipping,
      mask: mask,
    );
  }

  Uint8List _readMerged() {
    if (offset + 2 > bytes.length) {
      return Uint8List(width * height * 4);
    }
    final compression = _u16();
    final planeSize = width * height;
    final planes = <Uint8List>[];
    if (compression == 0) {
      for (var c = 0; c < channels; c++) {
        planes.add(_readUncompressedPlane(width, height));
      }
    } else if (compression == 1) {
      final lineLengths = List<int>.generate(height * channels, (_) => _u16());
      for (var c = 0; c < channels; c++) {
        planes.add(_readRlePlane(width, height, lineLengths, c));
      }
    } else {
      throw FormatException('Unsupported PSD composite compression $compression');
    }
    final pixels = Uint8List(planeSize * 4);
    for (var p = 0; p < planeSize; p++) {
      pixels[p * 4] = _sample(planes.isNotEmpty ? planes[0] : null, p, 0);
      pixels[p * 4 + 1] = _sample(planes.length > 1 ? planes[1] : planes[0], p, 0);
      pixels[p * 4 + 2] = _sample(planes.length > 2 ? planes[2] : planes[0], p, 0);
      pixels[p * 4 + 3] = planes.length > 3 ? _sample(planes[3], p, 255) : 255;
    }
    return pixels;
  }

  Uint8List _readChannel(int lw, int lh) {
    if (lw == 0 || lh == 0) {
      if (offset + 2 <= bytes.length) {
        offset += 2;
      }
      return Uint8List(0);
    }
    final compression = _u16();
    if (compression == 0) {
      return _readUncompressedPlane(lw, lh);
    }
    if (compression == 1) {
      final lengths = List<int>.generate(lh, (_) => _u16());
      return _readRlePlane(lw, lh, lengths, 0);
    }
    throw FormatException('Unsupported PSD channel compression $compression');
  }

  Uint8List _readUncompressedPlane(int w, int h) {
    final count = w * h;
    if (depth == 16) {
      final out = Uint8List(count);
      for (var i = 0; i < count; i++) {
        out[i] = _u8();
        offset += 1;
      }
      return out;
    }
    return Uint8List.fromList(_take(count));
  }

  Uint8List _readRlePlane(int w, int h, List<int> lineLengths, int plane) {
    final sampleWidth = depth == 16 ? w * 2 : w;
    final raw = Uint8List(sampleWidth * h);
    for (var y = 0; y < h; y++) {
      final lineIndex = plane * h + y;
      final packedLen = lineIndex < lineLengths.length ? lineLengths[lineIndex] : 0;
      final packed = _take(packedLen);
      _decodePackBits(packed, raw, y * sampleWidth, sampleWidth);
    }
    if (depth != 16) {
      return raw;
    }
    final out = Uint8List(w * h);
    for (var i = 0; i < out.length; i++) {
      out[i] = raw[i * 2];
    }
    return out;
  }

  void _applyMetadata(KotaDocument doc, Map<String, Object?> meta) {
    doc.name = meta['name'] as String? ?? doc.name;
    final metaPpi = (meta['ppi'] as num?)?.round() ?? (meta['dpi'] as num?)?.round();
    if (metaPpi != null) {
      doc.ppi = metaPpi;
    }
    if (meta['pixelScale'] is num) {
      doc.pixelScale = PixelScaleMath.clampScale(meta['pixelScale'] as num);
    }
    doc.showPixelGrid = meta['showPixelGrid'] as bool? ?? doc.showPixelGrid;
    doc.snapToPixel = meta['snapToPixel'] as bool? ?? doc.snapToPixel;
    doc.fps = meta['fps'] as int? ?? doc.fps;
    doc.currentFrame = meta['currentFrame'] as int? ?? 0;
    doc.activeLayerIndex = meta['activeLayer'] as int? ?? doc.activeLayerIndex;
    if (meta['photo'] is Map) {
      doc.photo = PhotoSettings.fromJson(Map<String, Object?>.from(meta['photo'] as Map));
    }
    final layerMeta = (meta['layers'] as List?) ?? const [];
    for (var i = 0; i < doc.layers.length && i < layerMeta.length; i++) {
      final json = Map<String, Object?>.from(layerMeta[i] as Map);
      final layer = doc.layers[i];
      layer.locked = json['locked'] as bool? ?? layer.locked;
      layer.clippingMask = json['clippingMask'] as bool? ?? layer.clippingMask;
      layer.kind = LayerKind.values.firstWhere(
        (k) => k.name == json['kind'],
        orElse: () => layer.kind,
      );
      layer.text = json['text'] as String? ?? layer.text;
      if (json['styles'] is List) {
        layer.styles = (json['styles'] as List)
            .map((e) => LayerStyle.fromJson(Map<String, Object?>.from(e as Map)))
            .toList();
      }
      if (json['vectors'] is List) {
        layer.vectors = (json['vectors'] as List)
            .map((e) => VectorPrimitive.fromJson(Map<String, Object?>.from(e as Map)))
            .toList();
      }
    }
  }

  int _sample(Uint8List? plane, int index, int fallback) {
    if (plane == null || index < 0 || index >= plane.length) {
      return fallback;
    }
    return plane[index];
  }

  int _u8() => data.getUint8(offset++);

  int _u16() {
    final v = data.getUint16(offset);
    offset += 2;
    return v;
  }

  int _i16() {
    final v = data.getInt16(offset);
    offset += 2;
    return v;
  }

  int _u32() {
    final v = data.getUint32(offset);
    offset += 4;
    return v;
  }

  int _i32() {
    final v = data.getInt32(offset);
    offset += 4;
    return v;
  }

  String _ascii(int n) => latin1.decode(_take(n));

  Uint8List _take(int n) {
    if (n < 0 || offset + n > bytes.length) {
      throw const FormatException('PSD data is truncated');
    }
    final slice = Uint8List.sublistView(bytes, offset, offset + n);
    offset += n;
    return slice;
  }
}

class _LayerRecord {
  _LayerRecord({
    required this.top,
    required this.left,
    required this.bottom,
    required this.right,
    required this.channels,
    required this.blend,
    required this.opacity,
    required this.clipping,
    required this.visible,
    required this.name,
  });

  final int top;
  final int left;
  final int bottom;
  final int right;
  final List<_ChannelInfo> channels;
  final String blend;
  final int opacity;
  final bool clipping;
  final bool visible;
  final String name;
}

class _ChannelInfo {
  _ChannelInfo(this.id, this.length);
  final int id;
  final int length;
}

void _decodePackBits(Uint8List src, Uint8List dst, int dstIndex, int expected) {
  var i = 0;
  var written = 0;
  while (i < src.length && written < expected) {
    final n = src[i++];
    final signed = n < 128 ? n : n - 256;
    if (signed >= 0) {
      final count = signed + 1;
      for (var k = 0; k < count && i < src.length && written < expected; k++) {
        dst[dstIndex + written] = src[i++];
        written++;
      }
    } else if (signed != -128) {
      final count = -signed + 1;
      if (i >= src.length) {
        break;
      }
      final value = src[i++];
      for (var k = 0; k < count && written < expected; k++) {
        dst[dstIndex + written] = value;
        written++;
      }
    }
  }
}

void _u16(BytesBuilder out, int value) {
  out.addByte((value >> 8) & 0xFF);
  out.addByte(value & 0xFF);
}

void _i16(BytesBuilder out, int value) => _u16(out, value & 0xFFFF);

void _u32(BytesBuilder out, int value) {
  out.addByte((value >> 24) & 0xFF);
  out.addByte((value >> 16) & 0xFF);
  out.addByte((value >> 8) & 0xFF);
  out.addByte(value & 0xFF);
}

void _i32(BytesBuilder out, int value) => _u32(out, value);

class _PsdResources {
  const _PsdResources({this.kota, this.ppi});

  final Map<String, Object?>? kota;
  final int? ppi;
}

void _pascal(BytesBuilder out, String value, {bool padEven = false, bool padTo4 = false}) {
  final chars = latin1.encode(value.length > 255 ? value.substring(0, 255) : value);
  out.addByte(chars.length);
  out.add(chars);
  final total = 1 + chars.length;
  if (padTo4) {
    final pad = (4 - (total % 4)) % 4;
    for (var i = 0; i < pad; i++) {
      out.addByte(0);
    }
  } else if (padEven && total.isOdd) {
    out.addByte(0);
  }
}
