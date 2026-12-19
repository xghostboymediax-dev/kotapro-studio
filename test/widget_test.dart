import 'package:flutter_test/flutter_test.dart';
import 'package:kotapro/app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kotapro/core/kp_limits.dart';
import 'package:kotapro/core/prefs/app_prefs.dart';
import 'package:kotapro/io/file_gateway.dart';

void main() {
  testWidgets('home screen renders product chrome and new canvas action', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(KotaApp(prefs: AppPrefs.memory(), files: MemoryFileGateway()));
    await tester.pumpAndSettle();
    expect(find.text(TrackLimits.current.productName), findsWidgets);
    expect(find.text('New canvas'), findsOneWidget);
    await tester.tap(find.text('New canvas'));
    await tester.pumpAndSettle();
    expect(find.text('Simple'), findsWidgets);
    expect(find.text('Studio'), findsWidgets);
    expect(find.text('Photo'), findsWidgets);
  });

  testWidgets('studio mode shows layer and brush panels', (tester) async {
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
    expect(find.text('Layers'), findsWidgets);
    expect(find.text('Libraries'), findsWidgets);
    expect(find.text('Styles'), findsWidgets);
  });

  testWidgets('first launch shows splash then license agreement', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      KotaApp(
        prefs: AppPrefs.memory(),
        files: MemoryFileGateway(),
        showLaunchGate: true,
      ),
    );
    await tester.pump();
    expect(find.text('KOTAPRO STUDIO'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    expect(find.text('License agreement'), findsOneWidget);
    expect(
      find.text('Do not duplicate, copy, share, or redistribute KotaPro or its installer.'),
      findsOneWidget,
    );
    await tester.tap(find.text('I have read and agree to the license agreement.'));
    await tester.pump();
    await tester.tap(find.text('Accept and continue'));
    await tester.pumpAndSettle();
    expect(find.text('New canvas'), findsOneWidget);
  });
}
