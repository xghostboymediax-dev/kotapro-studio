import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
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
import 'package:kotapro/state/editor_controller.dart';
import 'package:kotapro/ui/widgets/ps_color_picker.dart';
import 'package:kotapro/ui/widgets/kota_canvas.dart';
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
    expect(find.text('Type'), findsWidgets);
    expect(find.text('3D'), findsWidgets);
    expect(find.text('Help'), findsWidgets);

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
    expect(find.text('Libraries'), findsWidgets);
    expect(find.text('Styles'), findsWidgets);
    expect(find.text('Color'), findsWidgets);
    expect(find.text('Swatches'), findsWidgets);
    expect(find.text('Channels'), findsWidgets);
    expect(find.text('Paths'), findsWidgets);
    expect(find.byTooltip('Brush'), findsWidgets);
    expect(find.byTooltip('Rectangular Marquee'), findsWidgets);
    expect(find.byTooltip('Move'), findsWidgets);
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

    final thumb = find.byWidgetPredicate(
      (widget) => widget.key is ValueKey && '${(widget.key as ValueKey).value}'.startsWith('layer-thumb-'),
    );
    await tester.tap(thumb.first);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(thumb.first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Layer Style'), findsWidgets);
    expect(find.text('Texture'), findsWidgets);
    expect(find.text('OK'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });

  test('layer via copy, style clipboard, expand and contract mutate document state', () {
    final prefs = AppPrefs.memory();
    final controller = EditorController(prefs: prefs, files: MemoryFileGateway());
    controller.document.activeLayer.pixels[3] = 255;
    controller.selectAll();
    controller.layerViaCopy();
    expect(controller.document.layers.length, 3);
    controller.copyLayerStyle();
    expect(controller.hasCopiedLayerStyle, isTrue);
    controller.document.activeLayer.styles.first.enabled = true;
    expect(controller.activeLayerHasEnabledStyles, isTrue);
    controller.clearLayerStyle();
    expect(controller.activeLayerHasEnabledStyles, isFalse);
    controller.pasteLayerStyle();
    expect(controller.document.activeLayer.styles.length, controller.copiedLayerStyles!.length);
    controller.contractSelection(radius: 1);
    controller.expandSelection(radius: 1);
    expect(controller.selection, isNotNull);
  });

  testWidgets('canvas right-click shows brush, selection, and general menus', (tester) async {
    final prefs = AppPrefs.memory()..defaultMode = WorkspaceMode.studio;
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(KotaApp(prefs: prefs, files: MemoryFileGateway()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New canvas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studio'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(KotaCanvas), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Brush'), findsWidgets);
    expect(find.text('Hardness'), findsWidgets);
    expect(find.text('Flow'), findsWidgets);
    await tester.tapAt(const Offset(8, 80));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('tool-select')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(KotaCanvas), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Deselect'), findsOneWidget);
    expect(find.text('Select Inverse'), findsOneWidget);
    expect(find.text('Layer via Copy'), findsOneWidget);
    await tester.tapAt(const Offset(8, 80));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('tool-move')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(KotaCanvas), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Free Transform'), findsOneWidget);
    expect(find.text('Fit on Screen'), findsOneWidget);
    expect(find.text('Filters & Effects…'), findsOneWidget);
  });

  testWidgets('layer row right-click exposes style clipboard and layer actions', (tester) async {
    final prefs = AppPrefs.memory()..defaultMode = WorkspaceMode.studio;
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(KotaApp(prefs: prefs, files: MemoryFileGateway()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New canvas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studio'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Layer 1'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Blending Options / Layer Style…'), findsOneWidget);
    expect(find.text('Rename Layer…'), findsOneWidget);
    expect(find.text('Duplicate Layer'), findsOneWidget);
    expect(find.text('Copy Layer Style'), findsOneWidget);
    expect(find.text('Paste Layer Style'), findsOneWidget);
    expect(find.text('Clear Layer Style'), findsOneWidget);

    await tester.tap(find.text('Copy Layer Style'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Layer 1'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paste Layer Style'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Layer 1'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicate Layer'));
    await tester.pumpAndSettle();
    expect(find.text('Layer 1 copy'), findsOneWidget);

    await tester.tap(find.text('Layer 1 copy'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename Layer…'));
    await tester.pumpAndSettle();
    expect(find.text('Rename Layer'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Layer 1 copy'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete Layer'));
    await tester.pumpAndSettle();
    expect(find.text('Layer 1 copy'), findsNothing);
  });

  test('arrange, align, invert, desaturate, and retouch passes change document pixels or order', () {
    final controller = EditorController(prefs: AppPrefs.memory(), files: MemoryFileGateway());
    final layer = controller.document.activeLayer;
    layer.pixels[3] = 255;
    layer.pixels[0] = 40;
    layer.pixels[1] = 80;
    layer.pixels[2] = 120;
    final before = Uint8List.fromList(layer.pixels);
    controller.applyInvert();
    expect(layer.pixels[0], 215);
    controller.applyDesaturate();
    expect(layer.pixels[0], layer.pixels[1]);
    controller.applySmoothSkin(strength: 0.8);
    controller.applyWhitenBrighten();
    controller.applyDetailPop();
    controller.applyMatteDeShine();
    controller.applyGlamourGlow();
    expect(layer.pixels, isNot(equals(before)));

    controller.document.layers[0].pixels[3] = 255;
    controller.selectLayer(0);
    controller.bringToFront();
    expect(controller.document.layers.last.name, 'Background');
    controller.sendToBack();
    expect(controller.document.layers.first.name, 'Background');

    controller.selectLayer(controller.document.layers.length - 1);
    controller.document.activeLayer.pixels.fillRange(0, controller.document.activeLayer.pixels.length, 0);
    final w = controller.document.width;
    final i = (10 * w + 10) * 4;
    controller.document.activeLayer.pixels[i + 3] = 255;
    controller.alignActiveLayer('left');
    expect(controller.document.activeLayer.pixels[10 * w * 4 + 3], 255);
    controller.fitActiveLayer(fillFrame: false, proportional: true);
    controller.showPrintBleed = true;
    controller.showGuides = true;
    expect(controller.showPrintBleed, isTrue);
    expect(controller.showGuides, isTrue);
  });

  testWidgets('right-click menus expose Arrange, Align, Fitting, Guides, and Facetune actions', (tester) async {
    final prefs = AppPrefs.memory()..defaultMode = WorkspaceMode.studio;
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(KotaApp(prefs: prefs, files: MemoryFileGateway()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New canvas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studio'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('tool-move')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(KotaCanvas), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Transform'), findsWidgets);
    expect(find.text('Quick Adjustments'), findsOneWidget);
    expect(find.text('Arrange'), findsOneWidget);
    expect(find.text('Align to Canvas'), findsOneWidget);
    expect(find.text('Fitting'), findsOneWidget);
    expect(find.text('Layout & Guides'), findsOneWidget);
    expect(find.text('Facetune Retouch Plugin'), findsOneWidget);

    await tester.tap(find.text('Arrange'));
    await tester.pumpAndSettle();
    expect(find.text('Bring to Front'), findsOneWidget);
    expect(find.text('Send to Back'), findsOneWidget);
    await tester.tapAt(const Offset(8, 80));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(KotaCanvas), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Align to Canvas'));
    await tester.pumpAndSettle();
    expect(find.text('Center on Page'), findsOneWidget);
    await tester.tapAt(const Offset(8, 80));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(KotaCanvas), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fitting'));
    await tester.pumpAndSettle();
    expect(find.text('Fit Content Proportionally'), findsOneWidget);
    await tester.tapAt(const Offset(8, 80));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(KotaCanvas), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Layout & Guides'));
    await tester.pumpAndSettle();
    expect(find.text('Toggle Print Bleed & Trim Preview'), findsOneWidget);
    await tester.tap(find.text('Toggle Print Bleed & Trim Preview'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Layer 1'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Facetune Retouch Plugin'), findsOneWidget);
    await tester.tap(find.text('Facetune Retouch Plugin'));
    await tester.pumpAndSettle();
    expect(find.text('Open Retouch Studio…'), findsOneWidget);
    expect(find.text('Smooth Skin'), findsOneWidget);
    expect(find.text('Blemish / Heal Brush'), findsOneWidget);
    await tester.tap(find.text('Open Retouch Studio…'));
    await tester.pumpAndSettle();
    expect(find.text('Retouch Studio (Facetune)'), findsOneWidget);
    expect(find.text('Smooth Skin'), findsWidgets);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  test('document tabs add, switch, and close sessions', () {
    final controller = EditorController(prefs: AppPrefs.memory(), files: MemoryFileGateway());
    expect(controller.sessions.length, 1);
    controller.openNewDocumentTab(width: 640, height: 480, name: 'Poster');
    expect(controller.sessions.length, 2);
    expect(controller.document.name, 'Poster');
    controller.switchDocumentTab(0);
    expect(controller.document.name, 'Untitled');
    controller.closeDocumentTab(1);
    expect(controller.sessions.length, 1);
    controller.closeDocumentTab(0);
    expect(controller.sessions.length, 1);
    expect(controller.document.name, 'Untitled-1');
  });

  testWidgets('studio workspace exposes tabs, slim rail, and stacked dock', (tester) async {
    final prefs = AppPrefs.memory()..defaultMode = WorkspaceMode.studio;
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(KotaApp(prefs: prefs, files: MemoryFileGateway()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New canvas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studio'));
    await tester.pumpAndSettle();

    expect(find.textContaining('.kdp @'), findsWidgets);
    expect(find.text('Color'), findsWidgets);
    expect(find.text('Swatches'), findsWidgets);
    expect(find.text('Libraries'), findsWidgets);
    expect(find.text('Adjustments'), findsWidgets);
    expect(find.text('Styles'), findsWidgets);
    expect(find.text('Layers'), findsWidgets);
    expect(find.text('Channels'), findsWidgets);
    expect(find.text('Paths'), findsWidgets);
    expect(find.textContaining('Doc:'), findsOneWidget);
    expect(find.byTooltip('Two column tools'), findsOneWidget);

    await tester.tap(find.byTooltip('Two column tools'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Single column tools'), findsOneWidget);

    await tester.tap(find.byTooltip('Rectangular Marquee'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Elliptical Marquee'), findsOneWidget);
    expect(find.text('Lasso'), findsOneWidget);
    expect(find.text('Magic Wand'), findsOneWidget);
    await tester.tap(find.text('Lasso'));
    await tester.pumpAndSettle();
    expect(find.text('Lasso'), findsWidgets);

    await tester.tap(find.byTooltip('New document tab'));
    await tester.pumpAndSettle();
    expect(find.text('New Document'), findsOneWidget);
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.textContaining('.kdp @'), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('.kdp @'), findsOneWidget);
  });

  testWidgets('double-click layer name renames and Hand/Zoom reset the view', (tester) async {
    final prefs = AppPrefs.memory()..defaultMode = WorkspaceMode.studio;
    tester.view.physicalSize = const Size(1400, 900);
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
    expect(find.byType(TextField), findsWidgets);
    await tester.enterText(find.byType(TextField).last, 'Ink');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Ink'), findsWidgets);

    await tester.tap(find.byTooltip('Zoom'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(KotaCanvas));
    await tester.pumpAndSettle();
    expect(find.textContaining('%'), findsWidgets);

    await tester.tap(find.byTooltip('Zoom'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byTooltip('Zoom'));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsWidgets);

    await tester.tap(find.byTooltip('Hand'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byTooltip('Hand'));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsWidgets);
  });

  test('hex, cmyk, and default color helpers round-trip coded colors', () {
    expect(parseHexColor('#3BA0FF'), 0xFF3BA0FF);
    expect(parseHexColor('f60'), 0xFFFF6600);
    expect(colorToHex(0xFF112233), '#112233');
    final cmyk = rgbToCmyk(0xFFFF0000);
    expect(cmyk.c, 0);
    expect(cmyk.m, 100);
    expect(cmyk.y, 100);
    expect(cmykToRgb(0, 100, 100, 0), 0xFFFF0000);

    final controller = EditorController(prefs: AppPrefs.memory(), files: MemoryFileGateway());
    expect(controller.color, 0xFF000000);
    expect(controller.backgroundColor, 0xFFFFFFFF);
    controller.setForeground(0xFF336699);
    controller.swapColors();
    expect(controller.color, 0xFFFFFFFF);
    expect(controller.backgroundColor, 0xFF336699);
    controller.resetDefaultColors();
    expect(controller.color, 0xFF000000);
    expect(controller.backgroundColor, 0xFFFFFFFF);
    controller.addCustomSwatch(0xFFABCDEF);
    expect(controller.customSwatches, contains(0xFFABCDEF));
  });

  testWidgets('color rail and coded picker stay in sync with shortcuts', (tester) async {
    final prefs = AppPrefs.memory()..defaultMode = WorkspaceMode.studio;
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(KotaApp(prefs: prefs, files: MemoryFileGateway()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New canvas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studio'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('fg-swatch')), findsOneWidget);
    expect(find.byKey(const ValueKey('bg-swatch')), findsOneWidget);
    expect(find.byKey(const ValueKey('hex-field')), findsOneWidget);
    expect(find.text('RGB'), findsWidgets);
    expect(find.text('HSB'), findsOneWidget);
    expect(find.text('CMYK'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('hex-field')), '#336699');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('#336699'), findsWidgets);

    await tester.tap(find.text('Swatches'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('#FF0000'), findsWidgets);
    await tester.tap(find.byTooltip('#FF0000').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('#00FF00').first, buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-swatch')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('swap-colors')));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('fg-swatch')));
    await tester.pumpAndSettle();
    expect(find.text('Foreground Color'), findsOneWidget);
    expect(find.byKey(const ValueKey('hex-field')), findsWidgets);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });
}
