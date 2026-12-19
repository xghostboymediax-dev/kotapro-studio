import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class Reference3D extends StatefulWidget {
  const Reference3D({super.key, this.fullQuality = true});

  final bool fullQuality;

  @override
  State<Reference3D> createState() => _Reference3DState();
}

class _Reference3DState extends State<Reference3D> {
  double yaw = 0.6;
  double pitch = 0.2;
  double light = 0.8;
  String pose = ' contrapposto';
  String primitive = 'mannequin';

  static const poses = <String, Map<String, Offset>>{
    'contrapposto': {
      'head': Offset(0, -78),
      'chest': Offset(0, -48),
      'pelvis': Offset(4, -8),
      'lHand': Offset(-28, -18),
      'rHand': Offset(30, -36),
      'lFoot': Offset(-12, 70),
      'rFoot': Offset(18, 72),
    },
    'hero': {
      'head': Offset(0, -80),
      'chest': Offset(0, -50),
      'pelvis': Offset(0, -10),
      'lHand': Offset(-36, -8),
      'rHand': Offset(36, -8),
      'lFoot': Offset(-16, 74),
      'rFoot': Offset(16, 74),
    },
    'run': {
      'head': Offset(6, -76),
      'chest': Offset(4, -46),
      'pelvis': Offset(0, -8),
      'lHand': Offset(-22, -40),
      'rHand': Offset(28, -10),
      'lFoot': Offset(-24, 68),
      'rFoot': Offset(26, 58),
    },
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: GestureDetector(
            onPanUpdate: (d) {
              setState(() {
                yaw += d.delta.dx * 0.01;
                pitch = (pitch + d.delta.dy * 0.01).clamp(-1.2, 1.2);
              });
            },
            child: CustomPaint(
              painter: _MannequinPainter(
                yaw: yaw,
                pitch: pitch,
                light: light,
                joints: poses[pose.trim()] ?? poses['hero']!,
                primitive: primitive,
                fullQuality: widget.fullQuality,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        Wrap(
          spacing: 6,
          children: [
            for (final p in poses.keys)
              ChoiceChip(
                label: Text(p),
                selected: pose.trim() == p,
                onSelected: (_) => setState(() => pose = p),
              ),
            for (final p in const ['mannequin', 'cube', 'sphere', 'cylinder'])
              ChoiceChip(
                label: Text(p),
                selected: primitive == p,
                onSelected: (_) => setState(() => primitive = p),
              ),
          ],
        ),
        Row(
          children: [
            const SizedBox(width: 8),
            const Text('Light'),
            Expanded(
              child: Slider(value: light, onChanged: (v) => setState(() => light = v)),
            ),
          ],
        ),
      ],
    );
  }
}

class _MannequinPainter extends CustomPainter {
  _MannequinPainter({
    required this.yaw,
    required this.pitch,
    required this.light,
    required this.joints,
    required this.primitive,
    required this.fullQuality,
  });

  final double yaw;
  final double pitch;
  final double light;
  final Map<String, Offset> joints;
  final String primitive;
  final bool fullQuality;

  Offset project(Offset p, Size size) {
    final x = p.dx * math.cos(yaw);
    final z = p.dx * math.sin(yaw);
    final y = p.dy * math.cos(pitch) - z * math.sin(pitch);
    final scale = fullQuality ? 1.6 : 1.3;
    return Offset(size.width / 2 + x * scale, size.height / 2 + y * scale);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF171719));
    final shade = Color.lerp(const Color(0xFF8A8A90), const Color(0xFFF7F5EF), light)!;
    final fill = Paint()..color = shade;
    final stroke = Paint()
      ..color = const Color(0xFFFF603B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    if (primitive == 'cube') {
      final c = project(Offset.zero, size);
      canvas.drawRect(Rect.fromCenter(center: c, width: 90, height: 90), fill);
      canvas.drawRect(Rect.fromCenter(center: c, width: 90, height: 90), stroke);
      return;
    }
    if (primitive == 'sphere') {
      canvas.drawCircle(project(Offset.zero, size), 48, fill);
      return;
    }
    if (primitive == 'cylinder') {
      final c = project(Offset.zero, size);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: 50, height: 110), const Radius.circular(24)), fill);
      return;
    }

    Offset j(String name) => project(joints[name] ?? Offset.zero, size);
    void bone(String a, String b) {
      canvas.drawLine(j(a), j(b), stroke..strokeWidth = 6);
    }

    canvas.drawCircle(j('head'), 14, fill);
    bone('head', 'chest');
    bone('chest', 'pelvis');
    bone('chest', 'lHand');
    bone('chest', 'rHand');
    bone('pelvis', 'lFoot');
    bone('pelvis', 'rFoot');
    for (final name in joints.keys) {
      canvas.drawCircle(j(name), 5, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _MannequinPainter oldDelegate) =>
      oldDelegate.yaw != yaw ||
      oldDelegate.pitch != pitch ||
      oldDelegate.light != light ||
      oldDelegate.primitive != primitive ||
      oldDelegate.fullQuality != fullQuality ||
      oldDelegate.joints != joints;
}
