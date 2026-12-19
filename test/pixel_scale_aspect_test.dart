import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kotapro/core/aspect_ratio.dart';
import 'package:kotapro/core/pixel_scale.dart';
import 'package:kotapro/core/ppi.dart';
import 'package:kotapro/core/prefs/app_prefs.dart';
import 'package:kotapro/engine/document_ops.dart';
import 'package:kotapro/io/kdp_codec.dart';
import 'package:kotapro/io/psd_codec.dart';
import 'package:kotapro/models/brush_preset.dart';
import 'package:kotapro/models/document.dart';
import 'package:kotapro/models/tools.dart';
import 'package:kotapro/state/editor_controller.dart';
import 'package:kotapro/io/file_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pixel scale snaps to 1×1 pixels and X×X cells', () {
    expect(PixelScaleMath.snapCoord(3.4, 1, 32), 3);
    expect(PixelScaleMath.snapCoord(3.6, 1, 32), 4);
    expect(PixelScaleMath.snapCoord(5.1, 4, 32), 4);
    expect(PixelScaleMath.snapCoord(6.2, 4, 32), 8);
    expect(PixelScaleMath.snapCoord(31.2, 8, 32), 31);
    final snapped = PixelScaleMath.snapPoint(x: 10.4, y: 13.8, scale: 8, width: 64, height: 64);
    expect(snapped.x, 8);
    expect(snapped.y, 16);
    expect(PixelScaleMath.label(4), '4×4');
    expect(PixelScaleMath.clampScale(0), 1);
    expect(PixelScaleMath.clampScale(999), 256);
  });

  test('pixel grid overlay auto-shows for scale > 1 and close zoom', () {
    expect(
      PixelScaleMath.overlayVisible(enabled: false, pixelScale: 4, screenPixelsPerDocPixel: 1),
      isFalse,
    );
    expect(
      PixelScaleMath.overlayVisible(enabled: true, pixelScale: 4, screenPixelsPerDocPixel: 1),
      isTrue,
    );
    expect(
      PixelScaleMath.overlayVisible(enabled: true, pixelScale: 1, screenPixelsPerDocPixel: 8),
      isTrue,
    );
    expect(
      PixelScaleMath.overlayVisible(enabled: true, pixelScale: 1, screenPixelsPerDocPixel: 2),
      isFalse,
    );
    expect(PixelScaleMath.nearestNeighbor(pixelScale: 1, snapToPixel: false), isFalse);
    expect(PixelScaleMath.nearestNeighbor(pixelScale: 2, snapToPixel: false), isTrue);
    expect(PixelScaleMath.nearestNeighbor(pixelScale: 1, snapToPixel: true), isTrue);
  });

  test('locked X:X and custom ratio math has no rounding drift on exact multiples', () {
    const square = AspectRatioLock.square();
    expect(square.heightForWidth(64), 64);
    expect(square.widthForHeight(128), 128);

    const wide = AspectRatioLock(16, 9);
    expect(wide.heightForWidth(1920), 1080);
    expect(wide.heightForWidth(1280), 720);
    expect(wide.widthForHeight(1080), 1920);
    expect(wide.swapped.label, '9:16');

    const custom = AspectRatioLock(5, 7);
    expect(custom.heightForWidth(50), 70);
    expect(custom.widthForHeight(70), 50);

    final locked = AspectRatioMath.fitLocked(width: 1600, height: 100, lock: wide);
    expect(locked.width, 1600);
    expect(locked.height, 900);
  });

  test('orientation swap flips 9:16 and 16:9', () {
    expect(AspectRatioMath.swap(1080, 1920), (width: 1920, height: 1080));
    const portrait = AspectRatioLock(9, 16);
    expect(portrait.swapped.width, 16);
    expect(portrait.swapped.height, 9);
    expect(AspectRatioMath.format(1920, 1080), '16:9');
    expect(AspectRatioMath.format(1080, 1920), '9:16');
    expect(AspectRatioMath.format(1000, 1000), '1:1');
    expect(AspectRatioMath.format(1234, 567), '2.18:1');
  });

  test('all aspect-ratio presets lock and simplify correctly', () {
    const sizes = <String, (int, int)>{
      '1:1': (1080, 1080),
      '9:16': (1080, 1920),
      '16:9': (1920, 1080),
      '4:5': (1080, 1350),
      '5:4': (1350, 1080),
      '4:3': (1600, 1200),
      '3:4': (1200, 1600),
      '3:2': (3000, 2000),
      '2:3': (2000, 3000),
      '21:9': (2520, 1080),
    };
    for (final preset in AspectRatioMath.presets) {
      if (preset.isFree || preset.isCustom) {
        continue;
      }
      final size = sizes[preset.id]!;
      expect(AspectRatioMath.format(size.$1, size.$2), preset.label);
      final fitted = AspectRatioMath.fitLocked(
        width: size.$1,
        height: 64,
        lock: preset.lock,
      );
      expect(AspectRatioMath.format(fitted.width, fitted.height), preset.label);
      expect(preset.lock.heightForWidth(preset.width! * 40), preset.height! * 40);
    }
    expect(AspectRatioMath.presets.map((p) => p.id), containsAll(<String>[
      'free',
      '1:1',
      '9:16',
      '16:9',
      '4:5',
      '5:4',
      '4:3',
      '3:4',
      '3:2',
      '2:3',
      '21:9',
      'custom',
    ]));
  });

  test('crop box stays locked to the chosen ratio', () {
    final box = AspectRatioMath.constrainCrop(
      startX: 10,
      startY: 10,
      endX: 170,
      endY: 40,
      canvasWidth: 320,
      canvasHeight: 240,
      lock: const AspectRatioLock(16, 9),
    );
    expect(box.width, 160);
    expect(box.height, 90);
    expect(box.left, 10);
    expect(box.top, 10);
  });

  test('.kdp persists pixel-scale grid settings and stays 8BPS compatible', () {
    final doc = KotaDocument(
      width: 32,
      height: 32,
      name: 'Pixels',
      ppi: 300,
      pixelScale: 8,
      showPixelGrid: true,
      snapToPixel: true,
    );
    final bytes = KdpCodec.encode(doc);
    expect(ascii.decode(bytes.sublist(0, 4)), '8BPS');
    expect(PsdCodec.looksLikePsd(bytes), isTrue);
    final meta = KdpCodec.metadataOf(doc);
    expect(meta['pixelScale'], 8);
    expect(meta['showPixelGrid'], isTrue);
    expect(meta['snapToPixel'], isTrue);
    expect(meta['ppi'], 300);

    final restored = KdpCodec.decode(bytes);
    expect(restored.pixelScale, 8);
    expect(restored.showPixelGrid, isTrue);
    expect(restored.snapToPixel, isTrue);
    expect(restored.ppi, 300);
    expect(restored.width, 32);

    final photoshop = PsdCodec.decode(PsdCodec.encode(doc));
    expect(photoshop.ppi, 300);
    expect(photoshop.width, 32);
  });

  test('controller snap, crop, and PPI units stay intact', () {
    final controller = EditorController(
      prefs: AppPrefs.memory(),
      files: MemoryFileGateway(),
      document: KotaDocument(width: 64, height: 64, ppi: 72),
    );
    controller.setPixelScale(8);
    expect(controller.document.pixelScale, 8);
    expect(controller.document.snapToPixel, isTrue);
    expect(controller.document.showPixelGrid, isTrue);
    controller.setTool(KotaTool.pencil);
    controller.beginStroke(const StrokePoint(10.2, 13.9));
    expect(controller.liveStrokePoints.first.x, 8);
    expect(controller.liveStrokePoints.first.y, 16);
    controller.endStroke();

    controller.setTool(KotaTool.crop);
    controller.setCropLock(const AspectRatioLock(1, 1));
    controller.beginStroke(const StrokePoint(0, 0));
    controller.extendStroke(const StrokePoint(32, 20));
    expect(controller.cropRect!.width, 32);
    expect(controller.cropRect!.height, 32);
    controller.applyCrop();
    expect(controller.document.width, 32);
    expect(controller.document.height, 32);
    expect(controller.document.ppi, 72);
    expect(PpiMath.toPixels(1, MeasureUnit.inch, 72), 72);
    controller.dispose();
  });

  test('document crop copies the selected pixel rectangle', () {
    final doc = KotaDocument(width: 32, height: 24);
    doc.layers[1].pixels[(5 * 32 + 6) * 4] = 200;
    doc.layers[1].pixels[(5 * 32 + 6) * 4 + 3] = 255;
    DocumentOps.crop(doc, 4, 3, 16, 16);
    expect(doc.width, 16);
    expect(doc.height, 16);
    expect(doc.layers[1].pixels[(2 * 16 + 2) * 4], 200);
  });
}
