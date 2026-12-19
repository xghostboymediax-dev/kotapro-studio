import 'package:flutter_test/flutter_test.dart';
import 'package:kotapro/core/kp_limits.dart';
import 'package:kotapro/engine/undo_stack.dart';

void main() {
  test('Studio and Lite tracks expose the requested caps', () {
    expect(TrackLimits.studio.maxCanvasPixels, 8000000);
    expect(TrackLimits.studio.undoSteps, 50);
    expect(TrackLimits.studio.photoImportMaxEdge, 4096);
    expect(TrackLimits.studio.defaultSimpleMode, isFalse);
    expect(TrackLimits.studio.enableFull3d, isTrue);

    expect(TrackLimits.liteTrack.maxCanvasPixels, 2400000);
    expect(TrackLimits.liteTrack.undoSteps, 15);
    expect(TrackLimits.liteTrack.photoImportMaxEdge, 1536);
    expect(TrackLimits.liteTrack.flushLayerCaches, isTrue);
    expect(TrackLimits.liteTrack.defaultSimpleMode, isTrue);
    expect(TrackLimits.liteTrack.productName, 'KotaPro Lite');
  });

  test('canvas clamp respects Lite 2.4 MP cap', () {
    expect(TrackLimits.liteTrack.fitsCanvas(1920, 1080), isTrue);
    expect(TrackLimits.liteTrack.fitsCanvas(4000, 4000), isFalse);
    final clamped = TrackLimits.liteTrack.clampCanvas(4000, 4000);
    expect(clamped.width * clamped.height, lessThanOrEqualTo(2400000));
  });

  test('undo stack honors the active track limit', () {
    final studio = UndoStack(limit: TrackLimits.studio.undoSteps);
    final lite = UndoStack(limit: TrackLimits.liteTrack.undoSteps);
    expect(studio.limit, 50);
    expect(lite.limit, 15);
  });

  test('desktop memory-saver reuses Lite caps', () {
    final saver = TrackLimits.studio.withMemorySaver(true);
    expect(saver.maxCanvasPixels, 2400000);
    expect(saver.undoSteps, 15);
    expect(saver.productName, 'KotaPro Studio');
  });
}
