import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kotapro/core/prefs/app_prefs.dart';
import 'package:kotapro/engine/layer_cache.dart';
import 'package:kotapro/engine/undo_stack.dart';
import 'package:kotapro/io/file_gateway.dart';
import 'package:kotapro/models/brush_preset.dart';
import 'package:kotapro/models/document.dart';
import 'package:kotapro/models/tools.dart';
import 'package:kotapro/state/editor_controller.dart';
import 'package:kotapro/ui/widgets/kota_canvas.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('layer cache bakes once per revision and disposes stale images', () async {
    final doc = KotaDocument(width: 32, height: 24);
    final cache = LayerImageCache();
    await cache.ensure(doc);
    expect(cache.bakeCount, doc.layers.length);
    final first = cache.bakeCount;
    await cache.ensure(doc);
    expect(cache.bakeCount, first);
    doc.layers[1].pixels[3] = 255;
    doc.layers[1].markDirty();
    await cache.ensure(doc);
    expect(cache.bakeCount, first + 1);
    expect(cache.thumbFor(doc.layers[1].id), isNotNull);
    cache.invalidateAll();
    expect(cache.imageFor(doc.layers[1].id), isNull);
    cache.dispose();
  });

  test('canvas painters skip repaint when inputs are unchanged', () {
    final composite = CanvasCompositePainter(
      image: null,
      revision: 3,
      scale: 1,
      pan: Offset.zero,
      docW: 32,
      docH: 24,
      showGrid: false,
      showPixelGrid: false,
      pixelScale: 1,
      nearestNeighbor: false,
      showGuides: false,
      showPrintBleed: false,
      showPerspective: false,
      perspectiveVanishing: Offset.zero,
      photoSplit: null,
    );
    expect(composite.shouldRepaint(composite), isFalse);

    final stroke = LiveStrokePainter(
      image: null,
      scale: 1,
      pan: Offset.zero,
      docW: 32,
      docH: 24,
      token: 1,
      nearestNeighbor: false,
    );
    expect(stroke.shouldRepaint(stroke), isFalse);

    final cursor = BrushCursorPainter(
      hover: const Offset(4, 4),
      brushSize: 12,
      tool: KotaTool.brush,
      scale: 1,
      pan: Offset.zero,
      docW: 32,
      docH: 24,
      token: 2,
    );
    expect(cursor.shouldRepaint(cursor), isFalse);
    expect(
      cursor.shouldRepaint(
        BrushCursorPainter(
          hover: const Offset(8, 4),
          brushSize: 12,
          tool: KotaTool.brush,
          scale: 1,
          pan: Offset.zero,
          docW: 32,
          docH: 24,
          token: 3,
        ),
      ),
      isTrue,
    );
  });

  test('hover, color, and live brush moves do not rebuild workspace chrome', () async {
    final controller = EditorController(
      prefs: AppPrefs.memory(),
      files: MemoryFileGateway(),
      document: KotaDocument(width: 48, height: 32),
    );
    await controller.refreshDisplay();
    final chrome = controller.chromeRebuilds;

    controller.setHover(local: const Offset(10, 10), doc: const Offset(4, 4));
    controller.setForeground(0xFFFF0000);
    controller.setZoomPercent(125);
    expect(controller.chromeRebuilds, chrome);

    controller.beginStroke(const StrokePoint(4, 4));
    controller.extendStroke(const StrokePoint(12, 10));
    expect(controller.chromeRebuilds, chrome);
    controller.endStroke();
    await controller.refreshDisplay(chrome: false);
    expect(controller.document.activeLayer.pixels.any((v) => v != 0), isTrue);

    controller.undoOnce();
    await controller.refreshDisplay(chrome: false);
    controller.dispose();
  });

  test('undo stores compressed snapshots and restores pixels', () {
    final doc = KotaDocument(width: 8, height: 8);
    final undo = UndoStack(limit: 8);
    final before = undo.snapshot(doc, doc.activeLayer.id);
    doc.activeLayer.pixels[0] = 12;
    doc.activeLayer.pixels[1] = 34;
    doc.activeLayer.pixels[2] = 56;
    doc.activeLayer.pixels[3] = 255;
    final after = undo.snapshot(doc, doc.activeLayer.id);
    undo.push(layerId: doc.activeLayer.id, beforePng: before, afterPng: after);
    expect(undo.packedBytes, lessThan(before.length + after.length));
    undo.undo(doc);
    expect(doc.activeLayer.pixels[3], 0);
    undo.redo(doc);
    expect(doc.activeLayer.pixels[0], 12);
    expect(doc.activeLayer.pixels[3], 255);
  });

  test('downsample thumbnail stays 32x32', () {
    final src = Uint8List(64 * 48 * 4);
    final thumb = LayerImageCache.downsample(src, 64, 48, 32, 32);
    expect(thumb.length, 32 * 32 * 4);
  });
}
