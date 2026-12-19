import 'package:flutter_test/flutter_test.dart';
import 'package:kotapro/brushes/brush_library.dart';

void main() {
  test('library contains 15 categories × 20 presets = 300 brushes', () {
    expect(BrushLibrary.categories, hasLength(15));
    expect(BrushLibrary.presets, hasLength(300));
    for (final category in BrushLibrary.categories) {
      final inCategory = BrushLibrary.presets.where((p) => p.category == category);
      expect(inCategory, hasLength(20), reason: category);
    }
    final ids = BrushLibrary.presets.map((p) => p.id).toSet();
    expect(ids, hasLength(300));
  });

  test('search and category filters work', () {
    final smoke = BrushLibrary.search('', category: 'Smoke & Atmosphere');
    expect(smoke, hasLength(20));
    final pencil = BrushLibrary.search('pencil');
    expect(pencil, isNotEmpty);
    expect(pencil.every((p) => p.name.toLowerCase().contains('pencil') || p.category.toLowerCase().contains('pencil')), isTrue);
  });
}
