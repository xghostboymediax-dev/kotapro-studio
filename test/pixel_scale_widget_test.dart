import 'package:flutter_test/flutter_test.dart';
import 'package:kotapro/core/prefs/app_prefs.dart';
import 'package:kotapro/io/file_gateway.dart';
import 'package:kotapro/models/document.dart';
import 'package:kotapro/state/editor_controller.dart';
import 'package:kotapro/ui/dialogs/editor_dialogs.dart';
import 'package:kotapro/ui/widgets/ps_status_bar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<EditorController> pumpDialog(
    WidgetTester tester,
    Future<void> Function(BuildContext context, EditorController c) open,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final controller = EditorController(
      prefs: AppPrefs.memory()..defaultMode = WorkspaceMode.studio,
      files: MemoryFileGateway(),
      document: KotaDocument(width: 1920, height: 1080, ppi: 72),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => open(context, controller),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return controller;
  }

  testWidgets('New Document shows pixel-scale squares, lock, and ratio presets', (tester) async {
    final controller = await pumpDialog(tester, (context, c) async {
      await showNewDocumentDialog(context, c);
    });
    expect(find.text('New Document'), findsOneWidget);
    expect(find.byKey(const Key('square-preset-16')), findsOneWidget);
    expect(find.byKey(const Key('square-preset-32')), findsOneWidget);
    expect(find.byKey(const Key('square-preset-2048')), findsOneWidget);
    expect(find.byKey(const Key('pixel-scale-16')), findsOneWidget);
    expect(find.byKey(const Key('pixel-scale-32')), findsOneWidget);
    expect(find.text('Lock Aspect Ratio'), findsOneWidget);
    expect(find.text('X × X'), findsOneWidget);
    expect(find.text('Swap W ↔ H'), findsOneWidget);
    expect(find.text('1:1'), findsWidgets);
    expect(find.text('9:16'), findsOneWidget);
    expect(find.text('16:9'), findsOneWidget);
    expect(find.text('4:5'), findsOneWidget);
    expect(find.text('4:3'), findsOneWidget);
    expect(find.text('3:2'), findsOneWidget);
    expect(find.text('21:9'), findsOneWidget);
    expect(find.text('Custom X:Y'), findsOneWidget);
    expect(find.text('72 PPI'), findsOneWidget);

    await tester.tap(find.byKey(const Key('aspect-9:16')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Locked 9:16'), findsOneWidget);

    await tester.tap(find.byKey(const Key('swap-orientation')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Locked 16:9'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    controller.dispose();
  });

  testWidgets('Image Size, Canvas Size, and Crop expose lock and presets', (tester) async {
    for (final opener in <Future<void> Function(BuildContext, EditorController)>[
      (context, c) => showImageSizeDialog(context, c),
      (context, c) => showCanvasSizeDialog(context, c),
      (context, c) => showCropDialog(context, c),
    ]) {
      final controller = await pumpDialog(tester, opener);
      expect(find.text('Lock Aspect Ratio'), findsOneWidget);
      expect(find.text('1:1'), findsWidgets);
      expect(find.text('9:16'), findsOneWidget);
      expect(find.text('16:9'), findsOneWidget);
      expect(find.text('21:9'), findsOneWidget);
      expect(find.text('Swap W ↔ H'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      controller.dispose();
    }
  });

  testWidgets('status bar shows dimensions, aspect, PPI, and pixel scale', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final controller = EditorController(
      prefs: AppPrefs.memory(),
      files: MemoryFileGateway(),
      document: KotaDocument(width: 1920, height: 1080, ppi: 300, pixelScale: 4, showPixelGrid: true),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PsStatusBar(controller: controller)),
      ),
    );
    expect(find.textContaining('1920×1080 px'), findsOneWidget);
    expect(find.textContaining('16:9'), findsOneWidget);
    expect(find.textContaining('4×4'), findsWidgets);
    expect(find.textContaining('300 PPI'), findsOneWidget);
    expect(find.byKey(const Key('status-pixel-grid')), findsOneWidget);
    expect(find.byKey(const Key('status-snap-pixel')), findsOneWidget);
    controller.dispose();
  });
}
