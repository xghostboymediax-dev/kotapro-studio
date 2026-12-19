import 'package:flutter_test/flutter_test.dart';
import 'package:kotapro/io/kota_codec.dart';
import 'package:kotapro/models/blend_mode.dart';
import 'package:kotapro/models/document.dart';
import 'package:kotapro/models/layer_style.dart';

void main() {
  test('.kota roundtrip preserves layers, styles, and animation frames', () {
    final doc = KotaDocument(width: 16, height: 16, name: 'Roundtrip');
    doc.layers[1].blendMode = KotaBlendMode.multiply;
    doc.layers[1].styles.first.enabled = true;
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
    doc.embeddedPhoto = doc.layers[0].pixels;

    final bytes = KotaCodec.encode(doc);
    expect(bytes, isNotEmpty);
    final restored = KotaCodec.decode(bytes);
    expect(restored.name, 'Roundtrip');
    expect(restored.width, 16);
    expect(restored.layers, hasLength(2));
    expect(restored.layers[1].blendMode, KotaBlendMode.multiply);
    expect(restored.layers[1].styles.map((s) => s.kind).toList(), <LayerStyleKind>[
      LayerStyleKind.stroke,
      LayerStyleKind.dropShadow,
    ]);
    expect(restored.layers[1].pixels[0], 12);
    expect(restored.layers[1].pixels[3], 255);
    expect(restored.frames, hasLength(1));
    expect(restored.frames.first.hold, 2);
    expect(restored.fps, 10);
    expect(restored.embeddedPhoto, isNotNull);
  });
}
