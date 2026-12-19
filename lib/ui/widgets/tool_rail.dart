import 'package:material_ui/material_ui.dart';

import '../../core/prefs/app_prefs.dart';
import '../../models/tools.dart';
import '../../state/editor_controller.dart';

class ToolRail extends StatelessWidget {
  const ToolRail({super.key, required this.controller, required this.simple});

  final EditorController controller;
  final bool simple;

  static const _tools = <(KotaTool, IconData, String)>[
    (KotaTool.brush, Icons.brush, 'Brush'),
    (KotaTool.eraser, Icons.auto_fix_off, 'Eraser'),
    (KotaTool.smudge, Icons.blur_on, 'Smudge'),
    (KotaTool.fill, Icons.format_color_fill, 'Fill'),
    (KotaTool.eyedropper, Icons.colorize, 'Eyedropper'),
    (KotaTool.selectRect, Icons.crop_square, 'Rect select'),
    (KotaTool.selectLasso, Icons.gesture, 'Lasso'),
    (KotaTool.move, Icons.open_with, 'Move'),
    (KotaTool.smartShape, Icons.category, 'SmartShape'),
    (KotaTool.vector, Icons.polyline, 'Vector'),
    (KotaTool.text, Icons.title, 'Text'),
    (KotaTool.gradient, Icons.gradient, 'Gradient'),
    (KotaTool.liquify, Icons.waves, 'Liquify'),
    (KotaTool.retouch, Icons.face_retouching_natural, 'Retouch'),
  ];

  @override
  Widget build(BuildContext context) {
    final size = simple ? 52.0 : 40.0;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SizedBox(
        width: simple ? 72 : 56,
        child: ListView(
          children: [
            for (final item in _tools)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: IconButton(
                  tooltip: item.$3,
                  iconSize: simple ? 28 : 22,
                  style: IconButton.styleFrom(
                    minimumSize: Size(size, size),
                    backgroundColor: controller.tool == item.$1
                        ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.25)
                        : null,
                  ),
                  onPressed: () => controller.setTool(item.$1),
                  icon: Icon(item.$2),
                ),
              ),
            const Divider(),
            IconButton(
              tooltip: 'Grid',
              onPressed: () {
                controller.showGrid = !controller.showGrid;
                controller.touch();
              },
              icon: Icon(controller.showGrid ? Icons.grid_on : Icons.grid_off),
            ),
            IconButton(
              tooltip: 'Perspective ruler',
              onPressed: () {
                controller.showPerspective = !controller.showPerspective;
                controller.touch();
              },
              icon: const Icon(Icons.change_history),
            ),
            PopupMenuButton<SymmetryMode>(
              tooltip: 'Symmetry',
              onSelected: (m) {
                controller.symmetry = m;
                controller.touch();
              },
              itemBuilder: (context) => SymmetryMode.values
                  .map((m) => PopupMenuItem(value: m, child: Text(m.name)))
                  .toList(),
              icon: const Icon(Icons.flip),
            ),
          ],
        ),
      ),
    );
  }
}

class ModeSwitcher extends StatelessWidget {
  const ModeSwitcher({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SegmentedButton<WorkspaceMode>(
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
        segments: const [
          ButtonSegment(value: WorkspaceMode.simple, label: Text('Simple')),
          ButtonSegment(value: WorkspaceMode.studio, label: Text('Studio')),
          ButtonSegment(value: WorkspaceMode.photo, label: Text('Photo')),
        ],
        selected: {controller.workspace},
        onSelectionChanged: (v) => controller.setWorkspace(v.first),
      ),
    );
  }
}
