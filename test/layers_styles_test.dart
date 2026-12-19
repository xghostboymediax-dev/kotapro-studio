import 'package:flutter_test/flutter_test.dart';
import 'package:kotapro/engine/compositor.dart';
import 'package:kotapro/engine/layer_styles.dart';
import 'package:kotapro/models/document.dart';
import 'package:kotapro/models/layer.dart';
import 'package:kotapro/models/layer_style.dart';

void main() {
  test('layer stack supports add, duplicate, reorder, merge, flatten', () {
    final doc = KotaDocument(width: 32, height: 32);
    expect(doc.layers, hasLength(2));
    doc.layers.add(KotaLayer(name: 'Ink', width: 32, height: 32));
    expect(doc.layers, hasLength(3));
    doc.layers.insert(1, doc.layers.last.duplicate());
    expect(doc.layers[1].name, contains('copy'));
    final moved = doc.layers.removeAt(0);
    doc.layers.add(moved);
    expect(doc.layers.last.name, 'Background');
    Compositor.mergeDown(doc, 1);
    expect(doc.layers.length, 3);
    Compositor.flatten(doc);
    expect(doc.layers, hasLength(1));
  });

  test('reorderable layer styles apply in user stack order', () {
    final layer = KotaLayer(name: 'Styled', width: 24, height: 24);
    // Opaque square in the center.
    for (var y = 8; y < 16; y++) {
      for (var x = 8; x < 16; x++) {
        final i = (y * 24 + x) * 4;
        layer.pixels[i] = 255;
        layer.pixels[i + 1] = 255;
        layer.pixels[i + 2] = 255;
        layer.pixels[i + 3] = 255;
      }
    }
    final overlay = LayerStyle(kind: LayerStyleKind.colorOverlay, enabled: true, color: 0xFFFF0000, opacity: 1);
    final stroke = LayerStyle(kind: LayerStyleKind.stroke, enabled: true, color: 0xFF00FF00, opacity: 1, size: 2);
    layer.styles = <LayerStyle>[overlay, stroke];
    expect(LayerStyleRenderer.enabledOrder(layer.styles), <LayerStyleKind>[
      LayerStyleKind.colorOverlay,
      LayerStyleKind.stroke,
    ]);
    final first = LayerStyleRenderer.apply(
      pixels: layer.pixels,
      width: 24,
      height: 24,
      styles: layer.styles,
    );

    layer.styles = <LayerStyle>[stroke, overlay];
    expect(LayerStyleRenderer.enabledOrder(layer.styles), <LayerStyleKind>[
      LayerStyleKind.stroke,
      LayerStyleKind.colorOverlay,
    ]);
    final second = LayerStyleRenderer.apply(
      pixels: layer.pixels,
      width: 24,
      height: 24,
      styles: layer.styles,
    );
    expect(first, isNot(equals(second)));
  });
}
