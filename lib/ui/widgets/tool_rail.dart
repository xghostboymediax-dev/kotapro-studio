import 'package:material_ui/material_ui.dart';

import '../../core/prefs/app_prefs.dart';
import '../../models/tools.dart';
import '../../state/editor_controller.dart';

class ToolRail extends StatelessWidget {
  const ToolRail({super.key, required this.controller, required this.simple});

  final EditorController controller;
  final bool simple;

  static const _tools = <(KotaTool, IconData, String, String)>[
    (KotaTool.brush, Icons.brush, 'Brush', 'Brush'),
    (KotaTool.eraser, Icons.auto_fix_off, 'Eraser', 'Erase'),
    (KotaTool.smudge, Icons.blur_on, 'Smudge', 'Smudge'),
    (KotaTool.fill, Icons.format_color_fill, 'Fill', 'Fill'),
    (KotaTool.eyedropper, Icons.colorize, 'Eyedropper', 'Pick'),
    (KotaTool.selectRect, Icons.crop_square, 'Rect select', 'Rect'),
    (KotaTool.selectLasso, Icons.gesture, 'Lasso', 'Lasso'),
    (KotaTool.move, Icons.open_with, 'Move', 'Move'),
    (KotaTool.smartShape, Icons.category, 'SmartShape', 'Shape'),
    (KotaTool.vector, Icons.polyline, 'Vector', 'Vector'),
    (KotaTool.text, Icons.title, 'Text', 'Text'),
    (KotaTool.gradient, Icons.gradient, 'Gradient', 'Grad'),
    (KotaTool.liquify, Icons.waves, 'Liquify', 'Liquify'),
    (KotaTool.retouch, Icons.face_retouching_natural, 'Retouch', 'Retouch'),
  ];

  @override
  Widget build(BuildContext context) {
    if (simple) {
      return _simpleRail(context);
    }
    return _studioGrid(context);
  }

  Widget _simpleRail(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SizedBox(
        width: 72,
        child: ListView(
          children: [
            for (final item in _tools)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: IconButton(
                  tooltip: item.$3,
                  iconSize: 28,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(52, 52),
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
          ],
        ),
      ),
    );
  }

  Widget _studioGrid(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final idle = dark ? const Color(0xFF2C2C30) : const Color(0xFFE8E4DA);
    final active = Theme.of(context).colorScheme.primary.withValues(alpha: 0.24);
    final border = dark ? const Color(0xFF45454C) : const Color(0xFFC8C2B4);
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SizedBox(
        width: 92,
        child: Column(
          children: [
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
                itemCount: _tools.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisExtent: 42,
                  crossAxisSpacing: 3,
                  mainAxisSpacing: 3,
                ),
                itemBuilder: (context, index) {
                  final item = _tools[index];
                  final selected = controller.tool == item.$1;
                  return Tooltip(
                    message: item.$3,
                    child: Material(
                      color: selected ? active : idle,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                        side: BorderSide(
                          color: selected ? Theme.of(context).colorScheme.primary : border,
                        ),
                      ),
                      child: InkWell(
                        onTap: () => controller.setTool(item.$1),
                        borderRadius: BorderRadius.circular(4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(item.$2, size: 16),
                            const SizedBox(height: 1),
                            Text(
                              item.$4,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(height: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 2,
                children: [
                  IconButton(
                    tooltip: 'Grid',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                    onPressed: () {
                      controller.showGrid = !controller.showGrid;
                      controller.touch();
                    },
                    icon: Icon(controller.showGrid ? Icons.grid_on : Icons.grid_off, size: 16),
                  ),
                  IconButton(
                    tooltip: 'Perspective ruler',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                    onPressed: () {
                      controller.showPerspective = !controller.showPerspective;
                      controller.touch();
                    },
                    icon: const Icon(Icons.change_history, size: 16),
                  ),
                  PopupMenuButton<SymmetryMode>(
                    tooltip: 'Symmetry',
                    padding: EdgeInsets.zero,
                    onSelected: (m) {
                      controller.symmetry = m;
                      controller.touch();
                    },
                    itemBuilder: (context) => SymmetryMode.values
                        .map((m) => PopupMenuItem(value: m, child: Text(m.name)))
                        .toList(),
                    icon: const Icon(Icons.flip, size: 16),
                  ),
                ],
              ),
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
