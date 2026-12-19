import 'package:flutter_test/flutter_test.dart';
import 'package:kotapro/core/ppi.dart';
import 'package:kotapro/io/kdp_codec.dart';
import 'package:kotapro/io/psd_codec.dart';
import 'package:kotapro/models/document.dart';
import 'package:kotapro/state/editor_controller.dart';
import 'package:kotapro/core/prefs/app_prefs.dart';
import 'package:kotapro/io/file_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PPI unit math round-trips at 72, 300, and 500 PPI', () {
    for (final ppi in <int>[72, 300, 500]) {
      expect(PpiMath.inchesToPixels(1, ppi), ppi);
      expect(PpiMath.pixelsToInches(ppi, ppi), closeTo(1, 0.0001));
      expect(PpiMath.convert(value: 1, from: MeasureUnit.inch, to: MeasureUnit.cm, ppi: ppi), closeTo(2.54, 0.0001));
      expect(PpiMath.convert(value: 1, from: MeasureUnit.inch, to: MeasureUnit.mm, ppi: ppi), closeTo(25.4, 0.0001));
      expect(PpiMath.convert(value: 1, from: MeasureUnit.inch, to: MeasureUnit.pt, ppi: ppi), closeTo(72, 0.0001));
      expect(PpiMath.convert(value: 1, from: MeasureUnit.inch, to: MeasureUnit.pc, ppi: ppi), closeTo(6, 0.0001));
      expect(PpiMath.toPixels(1, MeasureUnit.inch, ppi), ppi);
      expect(PpiMath.toPixels(2.54, MeasureUnit.cm, ppi), ppi);
      expect(PpiMath.toPixels(25.4, MeasureUnit.mm, ppi), ppi);
      expect(PpiMath.toPixels(72, MeasureUnit.pt, ppi), ppi);
      expect(PpiMath.toPixels(6, MeasureUnit.pc, ppi), ppi);
      expect(
        PpiMath.fromPixels(ppi, MeasureUnit.cm, ppi),
        closeTo(2.54, 0.0001),
      );
    }
  });

  test('PPI clamps cleanly from 1 to 500 and defaults to 72', () {
    expect(PpiMath.clampPpi(72), 72);
    expect(PpiMath.clampPpi(0), 1);
    expect(PpiMath.clampPpi(900), 500);
    expect(KotaDocument(width: 8, height: 8).ppi, 72);
    expect(KotaDocument(width: 8, height: 8, ppi: 300).ppi, 300);
    expect(KotaDocument(width: 8, height: 8, dpi: 999).ppi, 500);
  });

  test('Image Size resample on scales pixels; resample off keeps pixels', () {
    final resampled = PpiMath.imageSizePixels(
      width: 720,
      height: 360,
      oldPpi: 72,
      newPpi: 300,
      resample: true,
    );
    expect(resampled.width, 3000);
    expect(resampled.height, 1500);

    final kept = PpiMath.imageSizePixels(
      width: 720,
      height: 360,
      oldPpi: 72,
      newPpi: 300,
      resample: false,
    );
    expect(kept.width, 720);
    expect(kept.height, 360);
    expect(PpiMath.pixelsToInches(720, 300), closeTo(2.4, 0.0001));
  });

  test('.kdp and .psd persist PPI through ResolutionInfo 1005 and Kota metadata', () {
    final doc = KotaDocument(width: 16, height: 12, name: 'Print', ppi: 300);
    final kdp = KdpCodec.decode(KdpCodec.encode(doc));
    expect(kdp.ppi, 300);
    expect(KdpCodec.metadataOf(doc)['ppi'], 300);

    final psd = PsdCodec.decode(PsdCodec.encode(doc));
    expect(psd.ppi, 300);

    final high = KotaDocument(width: 10, height: 10, ppi: 500);
    expect(PsdCodec.decode(PsdCodec.encode(high)).ppi, 500);
    expect(KdpCodec.decode(KdpCodec.encode(high)).ppi, 500);
  });

  test('controller Image Size resample updates pixels or only PPI', () {
    final controller = EditorController(
      prefs: AppPrefs.memory(),
      files: MemoryFileGateway(),
      document: KotaDocument(width: 720, height: 360, ppi: 72),
    );
    controller.setDocumentPpi(300, resample: true);
    expect(controller.document.ppi, 300);
    expect(controller.document.width, 3000);
    expect(controller.document.height, 1500);

    controller.setDocumentPpi(150, resample: false);
    expect(controller.document.ppi, 150);
    expect(controller.document.width, 3000);
    expect(controller.document.height, 1500);
    controller.dispose();
  });
}
