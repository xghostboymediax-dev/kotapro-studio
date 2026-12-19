import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';
import '../core/kp_limits.dart';
import '../state/editor_controller.dart';
import 'editor_screen.dart';
import 'widgets/file_drop_region.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final limits = controller.limits;
    return Scaffold(
      body: FileDropRegion(
        onDrop: (bytes, name) async {
          await controller.openBytes(bytes, filename: name);
          if (context.mounted) {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => EditorScreen(controller: controller)),
            );
          }
        },
        child: Center(
          child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const KotaMark(size: 84),
                const SizedBox(height: 16),
                Text(limits.productName, style: Theme.of(context).textTheme.headlineMedium),
                Text(
                  kKpLite ? KotaBrand.liteTagline : KotaBrand.studioTagline,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Offline-first  ·  ${limits.maxCanvasPixels ~/ 1000000} MP canvas  ·  ${limits.undoSteps}-step undo',
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: () {
                    controller.newDocument(
                      limits.lite ? 1280 : 1920,
                      limits.lite ? 800 : 1080,
                    );
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => EditorScreen(controller: controller)),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('New canvas'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    await controller.openProject();
                    if (context.mounted) {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => EditorScreen(controller: controller)),
                      );
                    }
                  },
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Open / Import'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    controller.newDocument(limits.lite ? 1280 : 1920, limits.lite ? 800 : 1080);
                    await controller.importFile();
                    if (context.mounted) {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => EditorScreen(controller: controller)),
                      );
                    }
                  },
                  icon: const Icon(Icons.photo),
                  label: const Text('Import onto new canvas'),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class KotaMark extends StatelessWidget {
  const KotaMark({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _KMarkPainter());
  }
}

class _KMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = KotaBrand.carbon;
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)), bg);
    final blade = Paint()
      ..color = KotaBrand.vermilion
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.square;
    final path = Path()
      ..moveTo(size.width * 0.28, size.height * 0.18)
      ..lineTo(size.width * 0.28, size.height * 0.82)
      ..moveTo(size.width * 0.30, size.height * 0.50)
      ..lineTo(size.width * 0.74, size.height * 0.20)
      ..moveTo(size.width * 0.30, size.height * 0.50)
      ..lineTo(size.width * 0.76, size.height * 0.82);
    canvas.drawPath(path, blade);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
