import 'dart:typed_data';

import '../core/pixel_scale.dart';
import '../core/ppi.dart';
import 'layer.dart';
import 'photo_settings.dart';

class AnimFrame {
  AnimFrame({
    required this.id,
    required this.hold,
    required this.layers,
  });

  final String id;
  int hold;
  List<KotaLayer> layers;

  AnimFrame duplicate(String id) => AnimFrame(
        id: id,
        hold: hold,
        layers: layers.map((l) => l.duplicate(name: l.name)).toList(),
      );
}

class KotaDocument {
  KotaDocument({
    required this.width,
    required this.height,
    List<KotaLayer>? layers,
    List<AnimFrame>? frames,
    this.fps = 12,
    this.currentFrame = 0,
    PhotoSettings? photo,
    this.name = 'Untitled',
    int dpi = 72,
    int? ppi,
    int pixelScale = 1,
    this.showPixelGrid = false,
    this.snapToPixel = false,
    this.backgroundColor = 0xFFF7F5EF,
  })  : ppi = PpiMath.clampPpi(ppi ?? dpi),
        pixelScale = PixelScaleMath.clampScale(pixelScale),
        layers = layers ??
            <KotaLayer>[
              KotaLayer(name: 'Background', width: width, height: height)
                ..pixels = _filled(width, height, backgroundColor),
              KotaLayer(name: 'Layer 1', width: width, height: height),
            ],
        frames = frames ?? <AnimFrame>[],
        photo = photo ?? PhotoSettings();

  int width;
  int height;
  List<KotaLayer> layers;
  List<AnimFrame> frames;
  int fps;
  int currentFrame;
  PhotoSettings photo;
  String name;
  int ppi;
  int pixelScale;
  bool showPixelGrid;
  bool snapToPixel;
  int backgroundColor;

  int get dpi => ppi;
  set dpi(int value) => ppi = PpiMath.clampPpi(value);
  Uint8List? embeddedPhoto;

  int get activeLayerIndex {
    if (layers.isEmpty) {
      return 0;
    }
    return _active.clamp(0, layers.length - 1);
  }

  set activeLayerIndex(int value) {
    _active = value.clamp(0, layers.isEmpty ? 0 : layers.length - 1);
  }

  int _active = 1;

  KotaLayer get activeLayer => layers[activeLayerIndex];

  static Uint8List _filled(int w, int h, int argb) {
    final pixels = Uint8List(w * h * 4);
    final a = (argb >> 24) & 0xFF;
    final r = (argb >> 16) & 0xFF;
    final g = (argb >> 8) & 0xFF;
    final b = argb & 0xFF;
    for (var i = 0; i < pixels.length; i += 4) {
      pixels[i] = r;
      pixels[i + 1] = g;
      pixels[i + 2] = b;
      pixels[i + 3] = a;
    }
    return pixels;
  }

  KotaDocument copyMeta() {
    return KotaDocument(
      width: width,
      height: height,
      layers: layers.map((l) => l.duplicate(name: l.name)).toList(),
      frames: frames.map((f) => f.duplicate(f.id)).toList(),
      fps: fps,
      currentFrame: currentFrame,
      photo: photo.copy(),
      name: name,
      ppi: ppi,
      pixelScale: pixelScale,
      showPixelGrid: showPixelGrid,
      snapToPixel: snapToPixel,
      backgroundColor: backgroundColor,
    )..embeddedPhoto =
        embeddedPhoto == null ? null : Uint8List.fromList(embeddedPhoto!);
  }
}
