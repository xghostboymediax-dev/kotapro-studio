enum StampKind { round, square, bristle, spray, grain, stamp }

class BrushPreset {
  const BrushPreset({
    required this.id,
    required this.name,
    required this.category,
    required this.size,
    required this.opacity,
    required this.flow,
    required this.hardness,
    required this.spacing,
    required this.scatter,
    required this.sizeJitter,
    required this.angleJitter,
    required this.roundness,
    required this.grain,
    required this.wetEdges,
    required this.pressureSize,
    required this.pressureOpacity,
    required this.tilt,
    required this.stabilizer,
    required this.stampKind,
    required this.seed,
  });

  final String id;
  final String name;
  final String category;
  final double size;
  final double opacity;
  final double flow;
  final double hardness;
  final double spacing;
  final double scatter;
  final double sizeJitter;
  final double angleJitter;
  final double roundness;
  final double grain;
  final bool wetEdges;
  final bool pressureSize;
  final bool pressureOpacity;
  final double tilt;
  final double stabilizer;
  final StampKind stampKind;
  final int seed;

  BrushSettings toSettings() => BrushSettings(
        size: size,
        opacity: opacity,
        flow: flow,
        hardness: hardness,
        spacing: spacing,
        scatter: scatter,
        sizeJitter: sizeJitter,
        angleJitter: angleJitter,
        roundness: roundness,
        grain: grain,
        wetEdges: wetEdges,
        pressureSize: pressureSize,
        pressureOpacity: pressureOpacity,
        tilt: tilt,
        stabilizer: stabilizer,
        stampKind: stampKind,
        seed: seed,
        texture: null,
      );
}

class BrushSettings {
  BrushSettings({
    required this.size,
    required this.opacity,
    required this.flow,
    required this.hardness,
    required this.spacing,
    required this.scatter,
    required this.sizeJitter,
    required this.angleJitter,
    required this.roundness,
    required this.grain,
    required this.wetEdges,
    required this.pressureSize,
    required this.pressureOpacity,
    required this.tilt,
    required this.stabilizer,
    required this.stampKind,
    required this.seed,
    this.texture,
    this.textureWidth = 0,
    this.textureHeight = 0,
  });

  double size;
  double opacity;
  double flow;
  double hardness;
  double spacing;
  double scatter;
  double sizeJitter;
  double angleJitter;
  double roundness;
  double grain;
  bool wetEdges;
  bool pressureSize;
  bool pressureOpacity;
  double tilt;
  double stabilizer;
  StampKind stampKind;
  int seed;
  List<int>? texture;
  int textureWidth;
  int textureHeight;

  BrushSettings copy() => BrushSettings(
        size: size,
        opacity: opacity,
        flow: flow,
        hardness: hardness,
        spacing: spacing,
        scatter: scatter,
        sizeJitter: sizeJitter,
        angleJitter: angleJitter,
        roundness: roundness,
        grain: grain,
        wetEdges: wetEdges,
        pressureSize: pressureSize,
        pressureOpacity: pressureOpacity,
        tilt: tilt,
        stabilizer: stabilizer,
        stampKind: stampKind,
        seed: seed,
        texture: texture == null ? null : List<int>.from(texture!),
        textureWidth: textureWidth,
        textureHeight: textureHeight,
      );
}

class StrokePoint {
  const StrokePoint(this.x, this.y, {this.pressure = 1, this.tilt = 0});

  final double x;
  final double y;
  final double pressure;
  final double tilt;
}
