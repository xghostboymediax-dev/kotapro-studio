import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kotapro/app.dart';
import 'package:kotapro/core/prefs/app_prefs.dart';
import 'package:kotapro/engine/filters.dart';
import 'package:kotapro/engine/layer_styles.dart';
import 'package:kotapro/io/file_gateway.dart';
import 'package:kotapro/io/kdp_codec.dart';
import 'package:kotapro/models/blend_mode.dart';
import 'package:kotapro/models/document.dart';
import 'package:kotapro/models/layer.dart';
import 'package:kotapro/models/layer_style.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('texture overlay stays inside layer alpha and changes pixels', () {
    final layer = KotaLayer(name: 'Paint', width: 24, height: 24);
    for (var y = 6; y < 18; y++) {
      for (var x = 6; x < 18; x++) {
        final i = (y * 24 + x) * 4;
        layer.pixels[i] = 200;
        layer.pixels[i + 1] = 80;
        layer.pixels[i + 2] = 40;
        layer.pixels[i + 3] = 255;
      }
    }
    final texture = LayerStyle(
      kind: LayerStyleKind.texture,
      enabled: true,
      opacity: 0.8,
      blendMode: KotaBlendMode.overlay,
      textureId: TextureLibraryId.canvasWeave,
    );
    final out = LayerStyleRenderer.apply(
      pixels: layer.pixels,
      width: 24,
      height: 24,
      styles: <LayerStyle>[texture],
    );
    expect(out[3], 0);
    final center = (12 * 24 + 12) * 4;
    expect(out[center + 3], 255);
    expect(out.sublist(center, center + 3), isNot(equals(layer.pixels.sublist(center, center + 3))));
  });

  test('.kdp round-trip preserves Texture style metadata', () {
    final doc = KotaDocument(width: 8, height: 8, name: 'Tex');
    doc.layers[1].styles = <LayerStyle>[
      LayerStyle(
        kind: LayerStyleKind.texture,
        enabled: true,
        opacity: 0.4,
        textureId: TextureLibraryId.marble,
        textureScale: 1.5,
        invertTexture: true,
        blendMode: KotaBlendMode.softLight,
      ),
    ];
    final restored = KdpCodec.decode(KdpCodec.encode(doc));
    expect(restored.layers[1].styles, isNotEmpty);
    final style = restored.layers[1].styles.firstWhere((s) => s.kind == LayerStyleKind.texture);
    expect(style.enabled, isTrue);
    expect(style.textureId, TextureLibraryId.marble);
    expect(style.textureScale, closeTo(1.5, 0.001));
    expect(style.invertTexture, isTrue);
    expect(style.blendMode, KotaBlendMode.softLight);
    expect(style.opacity, closeTo(0.4, 0.001));
  });

  test('clarify, liquid blur, field blur, noise, and despeckle change pixels', () {
    Uint8List sample() {
      final pixels = Uint8List(16 * 16 * 4);
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 16; x++) {
          final i = (y * 16 + x) * 4;
          pixels[i] = x * 12;
          pixels[i + 1] = y * 12;
          pixels[i + 2] = 90;
          pixels[i + 3] = 255;
        }
      }
      return pixels;
    }

    final clarify = sample();
    final beforeClarify = Uint8List.fromList(clarify);
    Filters.clarify(clarify, 16, 16, strength: 7);
    expect(clarify, isNot(equals(beforeClarify)));

    final liquid = sample();
    final beforeLiquid = Uint8List.fromList(liquid);
    Filters.liquidBlur(liquid, 16, 16, flow: 0.7, intensity: 6);
    expect(liquid, isNot(equals(beforeLiquid)));

    final field = sample();
    final beforeField = Uint8List.fromList(field);
    Filters.fieldBlur(field, 16, 16, focusX: 8, focusY: 8, strength: 6);
    expect(field, isNot(equals(beforeField)));

    final noise = sample();
    final beforeNoise = Uint8List.fromList(noise);
    Filters.noise(noise, 16, 16, amount: 0.2, kind: NoiseKind.gaussian, monochromatic: false);
    expect(noise, isNot(equals(beforeNoise)));

    final despeckle = sample();
    const outlier = (8 * 16 + 8) * 4;
    despeckle[outlier] = 255;
    Filters.despeckle(despeckle, 16, 16, strength: 2, threshold: 8);
    expect(despeckle[outlier], isNot(255));
  });

  testWidgets('boxed menu bar opens nested Filter and Layer flyouts', (tester) async {
    final prefs = AppPrefs.memory()..defaultMode = WorkspaceMode.studio;
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(KotaApp(prefs: prefs, files: MemoryFileGateway()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New canvas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studio'));
    await tester.pumpAndSettle();

    expect(find.text('File'), findsWidgets);
    expect(find.text('Filter'), findsWidgets);
    expect(find.text('Layer'), findsWidgets);
    expect(find.text('Transform'), findsWidgets);
    expect(find.text('Preferences'), findsWidgets);

    await tester.tap(find.text('Filter').first);
    await tester.pumpAndSettle();
    expect(find.text('Blur'), findsWidgets);
    await tester.tap(find.text('Blur').first);
    await tester.pumpAndSettle();
    expect(find.text('Gaussian Blur…'), findsOneWidget);
    expect(find.text('Liquid Blur…'), findsOneWidget);
    expect(find.text('Field Blur…'), findsOneWidget);

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Layer').first);
    await tester.pumpAndSettle();
    expect(find.text('Layer Style (Effects)'), findsOneWidget);
    await tester.tap(find.text('Layer Style (Effects)'));
    await tester.pumpAndSettle();
    expect(find.text('Texture…'), findsOneWidget);
    expect(find.text('Drop Shadow…'), findsOneWidget);
  });

  testWidgets('studio dock and tools stay compact at desktop height', (tester) async {
    final prefs = AppPrefs.memory()..defaultMode = WorkspaceMode.studio;
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(KotaApp(prefs: prefs, files: MemoryFileGateway()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New canvas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studio'));
    await tester.pumpAndSettle();
    expect(find.text('Layers'), findsWidgets);
    expect(find.text('Brushes'), findsWidgets);
    expect(find.text('Styles'), findsWidgets);
    expect(find.text('Brush'), findsWidgets);
    expect(find.text('Lasso'), findsWidgets);
    expect(find.text('Retouch'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('double-clicking a layer opens the Layer Style dialog', (tester) async {
    final prefs = AppPrefs.memory()..defaultMode = WorkspaceMode.studio;
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(KotaApp(prefs: prefs, files: MemoryFileGateway()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New canvas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studio'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Layer 1'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Layer 1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Layer Style'), findsWidgets);
    expect(find.text('Texture'), findsWidgets);
    expect(find.text('OK'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });
}
