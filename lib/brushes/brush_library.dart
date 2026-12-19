import '../models/brush_preset.dart';

class BrushLibrary {
  BrushLibrary._();

  static const List<String> categories = <String>[
    'Smoke & Atmosphere',
    'Grunge & Texture',
    'Soft & Airbrush',
    'Pencil & Pen',
    'Painting & Traditional Media',
    'Soft Shading',
    'Hair & Fur',
    'Environment & Nature',
    'Comic & Manga Illustration',
    'Lighting & Special FX',
    'Blending & Editing',
    'Patterns & Stamps',
    'Specialized Anatomy',
    'Experimental & Abstract',
    'Decorative & Specialty',
  ];

  static const List<List<String>> _names = <List<String>>[
    <String>[
      'Cirrus Veil', 'Ground Fog', 'Steam Ribbon', 'Dust Devil', 'Breath Mist',
      'Storm Shelf', 'Incense Curl', 'Haze Bank', 'Ash Drift', 'Cloud Wisp',
      'Smolder', 'Vapor Trail', 'Night Mist', 'Powder Smoke', 'Chimney Soft',
      'Dry Ice', 'Atmosphere Wide', 'Thin Stratus', 'Rolling Cumulus', 'Ghost Plume',
    ],
    <String>[
      'Concrete Tooth', 'Rust Flake', 'Paper Tooth', 'Charcoal Rub', 'Scratched Film',
      'Canvas Weave', 'Grit Spray', 'Drywall', 'Asphalt', 'Peeling Paint',
      'Newsprint', 'Sandpaper', 'Oxidized', 'Speckled Clay', 'Worn Leather',
      'Chipped Edge', 'Dust Grain', 'Rough Wash', 'Broken Chalk', 'Industrial Noise',
    ],
    <String>[
      'Soft Round', 'Studio Air', 'Velvet Mist', 'Wide Airbrush', 'Feather Tip',
      'Bloom Soft', 'Pastel Puff', 'Gentle Fan', 'Cloud Stamp Soft', 'Silk Wash',
      'Diffusion', 'Halo Soft', 'Powder Blush', 'Air Needle', 'Cotton Round',
      'Low Flow Air', 'Soft Oval', 'Mist Jet', 'Blur Tip', 'Atmosphere Soft',
    ],
    <String>[
      'HB Pencil', '2B Sketch', '4B Shade', 'Mechanical', 'Ink Pen',
      'Technical 0.3', 'Brush Pen', 'Felt Tip', 'Ballpoint', 'Charcoal Pencil',
      'Contour Pen', 'Hatching', 'Crosshatch', 'Calligraphy', 'Fine Liner',
      'Rough Pencil', 'Blue Pencil', 'Layout Pencil', 'Manga Pen', 'Dry Pen',
    ],
    <String>[
      'Oil Round', 'Oil Flat', 'Acrylic Filbert', 'Watercolor Round', 'Gouache Flat',
      'Tempera', 'Palette Knife', 'Sable Soft', 'Hog Bristle', 'Impasto',
      'Wet Wash', 'Dry Brush Oil', 'Glaze', 'Scumble', 'Fan blender Paint',
      'Ink Wash', 'Casein', 'Encaustic Dab', 'Sponge Paint', 'Traditional Round',
    ],
    <String>[
      'Soft Shade', 'Form Shadow', 'Core Shadow', 'Bounce Light', 'Occlusion Soft',
      'Tone Builder', 'Smooth Shade', 'Velvet Shade', 'Round Shade', 'Oval Shade',
      'Crease Soft', 'Plane Soft', 'Air Shade', 'Gentle Burnish', 'Midtone Soft',
      'Deep Soft', 'Rim Soft', 'Cast Soft', 'Blend Shade', 'Portrait Soft',
    ],
    <String>[
      'Fine Hair', 'Thick Lock', 'Flyaway', 'Fur Short', 'Fur Long',
      'Whisker', 'Braid Strand', 'Curl', 'Wet Hair', 'Animal Undercoat',
      'Mane', 'Brow Hair', 'Lash', 'Stubble', 'Feather Barb',
      'Tuft', 'Clump', 'Strand Fan', 'Soft Fur', 'Guard Hair',
    ],
    <String>[
      'Grass Blade', 'Leaf Cluster', 'Bark', 'Moss', 'Pebble',
      'Water Ripple', 'Pine Needle', 'Cloud Terrain', 'Rock Grain', 'Sand',
      'Flower Dab', 'Vine', 'Fern', 'Snow Speck', 'Rain Streak',
      'Foliage Soft', 'Dirt', 'Canopy', 'Reed', 'Terrain Stamp',
    ],
    <String>[
      'Manga Ink', 'Screentone 60', 'Screentone 30', 'Speed Line', 'Focus Line',
      'Beta Flash', 'G Pen', 'Maru Pen', 'Brush Ink Comic', 'Hatch Comic',
      'White Ink', 'Tone Eraser Prep', 'Panel Edge', 'Action Burst', 'Dot Tone',
      'Cross Tone', 'Soft Comic Shade', 'Rough Comic', 'Clean Ink', 'Noir Ink',
    ],
    <String>[
      'Glow Soft', 'Lens Flare Dab', 'Spark', 'Ember', 'Magic Dust',
      'Neon Core', 'Light Leak', 'God Ray Soft', 'Star Burst', 'Energy Arc',
      'Fire Tongue', 'Ice Glint', 'Bloom FX', 'Particle', 'Plasma',
      'Holy Rim', 'Electric', 'Candle Glow', 'Specular Dot', 'Aura',
    ],
    <String>[
      'Soft Blender', 'Hard Blender', 'Smudge Soft', 'Smudge Rough', 'Wet Mix',
      'Dry Mix', 'Pull Blend', 'Dulling', 'Smooth Edit', 'Texture Keep',
      'Edge Soften', 'Edge Keep', 'Diffuse Blend', 'Finger Blend', 'Oil Blend',
      'Water Blend', 'Noise Blend', 'Flatten', 'Kneaded', 'Polish',
    ],
    <String>[
      'Dot Grid', 'Halftone', 'Honeycomb', 'Scales', 'Brick',
      'Weave Stamp', 'Star Stamp', 'Heart Stamp', 'Leaf Stamp', 'Circle Stamp',
      'Triangle Stamp', 'Dash Pattern', 'Wave Pattern', 'Check', 'Noise Pattern',
      'Confetti', 'Chain', 'Lace', 'Geo Stamp', 'Ornament Stamp',
    ],
    <String>[
      'Skin Pore', 'Skin Soft', 'Lip Texture', 'Iris Detail', 'Brow Stroke',
      'Lash Line', 'Nostril Soft', 'Ear Shade', 'Knuckle', 'Vein Soft',
      'Muscle Plane', 'Bone Plane', 'Hairline', 'Nail Gloss', 'Teeth Soft',
      'Palm Line', 'Tendon', 'Cheek Flush', 'Sculpt Soft', 'Anatomy Hatch',
    ],
    <String>[
      'Glitch', 'Fractal Dab', 'Chaos Spray', 'Ribbon Abstract', 'Shard',
      'Liquid Metal', 'Echo', 'Warp Stamp', 'Noise Bloom', 'Pixel Scatter',
      'Ink Explosion', 'Static', 'Moire', 'Crystal', 'Smoke Abstract',
      'Thread', 'Blob', 'Slash Abstract', 'Orbit', 'Signal',
    ],
    <String>[
      'Gold Leaf', 'Glitter', 'Sequin', 'Embroidery', 'Stitch',
      'Ribbon Decor', 'Pearl', 'Foil', 'Lace Decor', 'Gem Spark',
      'Calligraphy Decor', 'Wax Seal', 'Filigree', 'Confetti Decor', 'Neon Sign',
      'Chalk Decor', 'Stamp Ink', 'Velvet Decor', 'Mosaic', 'Ornate Edge',
    ],
  ];

  static final List<BrushPreset> presets = _build();

  static List<BrushPreset> _build() {
    final out = <BrushPreset>[];
    for (var c = 0; c < categories.length; c++) {
      for (var i = 0; i < 20; i++) {
        out.add(_preset(c, i, _names[c][i]));
      }
    }
    return List<BrushPreset>.unmodifiable(out);
  }

  static BrushPreset _preset(int category, int index, String name) {
    final t = index / 19.0;
    final kind = _kindFor(category, index);
    return BrushPreset(
      id: 'brush_${category}_$index',
      name: name,
      category: categories[category],
      size: _sizeFor(category, t),
      opacity: _opacityFor(category, t),
      flow: _flowFor(category, t),
      hardness: _hardnessFor(category, t),
      spacing: _spacingFor(category, t),
      scatter: _scatterFor(category, t),
      sizeJitter: _jitterFor(category, t),
      angleJitter: category == 6 || category == 7 ? 0.6 + t * 0.3 : t * 0.25,
      roundness: category == 3 || category == 8 ? 0.35 + t * 0.4 : 0.75 + t * 0.25,
      grain: _grainFor(category, t),
      wetEdges: category == 4 || category == 10,
      pressureSize: category != 11,
      pressureOpacity: category == 2 || category == 5 || category == 10,
      tilt: category == 3 || category == 6 ? 0.6 : 0.15,
      stabilizer: category == 3 || category == 8 ? 0.45 : 0.2,
      stampKind: kind,
      seed: 1000 + category * 97 + index * 13,
    );
  }

  static StampKind _kindFor(int category, int index) {
    if (category == 11 || category == 14) {
      return StampKind.stamp;
    }
    if (category == 0 || category == 2) {
      return StampKind.spray;
    }
    if (category == 1 || category == 7) {
      return StampKind.grain;
    }
    if (category == 4 || category == 6) {
      return StampKind.bristle;
    }
    if (category == 3 && index.isEven) {
      return StampKind.square;
    }
    return StampKind.round;
  }

  static double _sizeFor(int c, double t) {
    const bases = <double>[48, 28, 42, 8, 24, 36, 14, 22, 10, 30, 26, 20, 16, 32, 18];
    return bases[c] * (0.7 + t * 0.8);
  }

  static double _opacityFor(int c, double t) {
    if (c == 0 || c == 2 || c == 5) return 0.35 + t * 0.3;
    if (c == 3 || c == 8) return 0.85 + t * 0.15;
    return 0.55 + t * 0.4;
  }

  static double _flowFor(int c, double t) {
    if (c == 2 || c == 10) return 0.25 + t * 0.35;
    return 0.55 + t * 0.4;
  }

  static double _hardnessFor(int c, double t) {
    if (c == 0 || c == 2 || c == 5) return 0.05 + t * 0.25;
    if (c == 3 || c == 8) return 0.75 + t * 0.25;
    return 0.3 + t * 0.5;
  }

  static double _spacingFor(int c, double t) {
    if (c == 11 || c == 14) return 0.8 + t * 0.6;
    if (c == 6) return 0.08 + t * 0.08;
    return 0.12 + t * 0.2;
  }

  static double _scatterFor(int c, double t) {
    if (c == 0 || c == 1 || c == 13) return 0.25 + t * 0.55;
    if (c == 7 || c == 9) return 0.15 + t * 0.4;
    return t * 0.12;
  }

  static double _jitterFor(int c, double t) {
    if (c == 0 || c == 6 || c == 13) return 0.2 + t * 0.5;
    return t * 0.2;
  }

  static double _grainFor(int c, double t) {
    if (c == 1 || c == 7 || c == 12) return 0.4 + t * 0.5;
    if (c == 4) return 0.2 + t * 0.3;
    return t * 0.15;
  }

  static List<BrushPreset> search(String query, {String? category, Set<String>? favoritesOnly}) {
    final q = query.trim().toLowerCase();
    return presets.where((p) {
      if (category != null && category.isNotEmpty && p.category != category) {
        return false;
      }
      if (favoritesOnly != null && !favoritesOnly.contains(p.id)) {
        return false;
      }
      if (q.isEmpty) {
        return true;
      }
      return p.name.toLowerCase().contains(q) || p.category.toLowerCase().contains(q);
    }).toList();
  }

  static BrushPreset byId(String id) =>
      presets.firstWhere((p) => p.id == id, orElse: () => presets.first);
}
