import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kotapro/engine/brush_engine.dart';
import 'package:kotapro/engine/flood_fill.dart';
import 'package:kotapro/engine/liquify.dart';
import 'package:kotapro/engine/texture_brush.dart';
import 'package:kotapro/models/brush_preset.dart';
import 'package:kotapro/models/tools.dart';

void main() {
  test('brush stroke paints opaque pixels', () {
    final pixels = Uint8List(16 * 16 * 4);
    final settings = BrushSettings(
      size: 6,
      opacity: 1,
      flow: 1,
      hardness: 0.8,
      spacing: 0.2,
      scatter: 0,
      sizeJitter: 0,
      angleJitter: 0,
      roundness: 1,
      grain: 0,
      wetEdges: false,
      pressureSize: false,
      pressureOpacity: false,
      tilt: 0,
      stabilizer: 0,
      stampKind: StampKind.round,
      seed: 1,
    );
    BrushEngine.paintStroke(
      pixels: pixels,
      width: 16,
      height: 16,
      points: const [StrokePoint(4, 4), StrokePoint(12, 12)],
      settings: settings,
      color: 0xFFFF603B,
      erase: false,
    );
    final painted = pixels.where((v) => v != 0).length;
    expect(painted, greaterThan(0));
  });

  test('flood fill recolors a region', () {
    final pixels = Uint8List(8 * 8 * 4);
    for (var i = 0; i < pixels.length; i += 4) {
      pixels[i] = 255;
      pixels[i + 1] = 255;
      pixels[i + 2] = 255;
      pixels[i + 3] = 255;
    }
    FloodFill.fill(pixels: pixels, width: 8, height: 8, x: 2, y: 2, color: 0xFFFF0000);
    expect(pixels[0], 255);
    expect(pixels[1], 0);
    expect(pixels[2], 0);
  });

  test('liquify push changes pixel buffer', () {
    final pixels = Uint8List(20 * 20 * 4);
    for (var y = 0; y < 20; y++) {
      for (var x = 0; x < 20; x++) {
        final i = (y * 20 + x) * 4;
        pixels[i] = x * 10;
        pixels[i + 3] = 255;
      }
    }
    final before = Uint8List.fromList(pixels);
    Liquify.deform(
      pixels: pixels,
      width: 20,
      height: 20,
      cx: 10,
      cy: 10,
      radius: 8,
      strength: 0.8,
      mode: LiquifyMode.push,
      dirX: 4,
      dirY: 0,
    );
    expect(pixels, isNot(equals(before)));
  });

  test('photo-to-texture extracts alpha from luminance', () {
    final pixels = Uint8List(4 * 4 * 4);
    for (var i = 0; i < pixels.length; i += 4) {
      pixels[i] = 10;
      pixels[i + 1] = 10;
      pixels[i + 2] = 10;
      pixels[i + 3] = 255;
    }
    // White background corner.
    pixels[0] = 255;
    pixels[1] = 255;
    pixels[2] = 255;
    final stamp = TextureBrush.extract(pixels: pixels, width: 4, height: 4, threshold: 0.8);
    expect(stamp.pixels[3], 0);
    expect(stamp.pixels[7], greaterThan(0));
  });
}
