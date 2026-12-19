import 'package:material_ui/material_ui.dart';

import '../../core/prefs/app_prefs.dart';
import '../../models/tools.dart';
import '../../state/editor_controller.dart';
import '../dialogs/color_picker_dialog.dart';
import 'ps_chrome.dart';

class ToolGroup {
  const ToolGroup({
    required this.id,
    required this.tooltip,
    required this.tools,
  });

  final String id;
  final String tooltip;
  final List<(KotaTool, IconData, String, String)> tools;
}

class ToolRail extends StatelessWidget {
  const ToolRail({super.key, required this.controller, required this.simple});

  final EditorController controller;
  final bool simple;

  static const _simpleTools = <(KotaTool, IconData, String)>[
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

  static const groups = <ToolGroup>[
    ToolGroup(id: 'move', tooltip: 'Move', tools: [
      (KotaTool.move, Icons.open_with, 'Move', 'V'),
    ]),
    ToolGroup(id: 'select', tooltip: 'Rectangular Marquee', tools: [
      (KotaTool.selectRect, Icons.crop_square, 'Rectangular Marquee', 'M'),
      (KotaTool.selectEllipse, Icons.circle_outlined, 'Elliptical Marquee', 'M'),
      (KotaTool.selectLasso, Icons.gesture, 'Lasso', 'L'),
      (KotaTool.magicWand, Icons.auto_fix_high, 'Magic Wand', 'W'),
      (KotaTool.crop, Icons.crop, 'Crop', 'C'),
    ]),
    ToolGroup(id: 'brush', tooltip: 'Brush', tools: [
      (KotaTool.brush, Icons.brush, 'Brush', 'B'),
      (KotaTool.pencil, Icons.edit, 'Pencil', 'B'),
      (KotaTool.airbrush, Icons.blur_circular, 'Airbrush', 'B'),
      (KotaTool.retouch, Icons.face_retouching_natural, 'Retouch', 'J'),
    ]),
    ToolGroup(id: 'eraser', tooltip: 'Eraser', tools: [
      (KotaTool.eraser, Icons.auto_fix_off, 'Eraser', 'E'),
    ]),
    ToolGroup(id: 'smudge', tooltip: 'Smudge', tools: [
      (KotaTool.smudge, Icons.blur_on, 'Smudge', 'R'),
      (KotaTool.blur, Icons.blur_circular, 'Blur', 'R'),
      (KotaTool.sharpen, Icons.change_history, 'Sharpen', 'R'),
    ]),
    ToolGroup(id: 'dodge', tooltip: 'Dodge', tools: [
      (KotaTool.dodge, Icons.wb_sunny_outlined, 'Dodge', 'O'),
      (KotaTool.burn, Icons.brightness_2_outlined, 'Burn', 'O'),
      (KotaTool.sponge, Icons.opacity, 'Sponge', 'O'),
    ]),
    ToolGroup(id: 'fill', tooltip: 'Fill', tools: [
      (KotaTool.fill, Icons.format_color_fill, 'Paint Bucket', 'G'),
      (KotaTool.gradient, Icons.gradient, 'Gradient', 'G'),
    ]),
    ToolGroup(id: 'pick', tooltip: 'Eyedropper', tools: [
      (KotaTool.eyedropper, Icons.colorize, 'Eyedropper', 'I'),
    ]),
    ToolGroup(id: 'shape', tooltip: 'Shape', tools: [
      (KotaTool.smartShape, Icons.category, 'Shape', 'U'),
      (KotaTool.vector, Icons.polyline, 'Vector', 'U'),
      (KotaTool.liquify, Icons.waves, 'Liquify', 'U'),
    ]),
    ToolGroup(id: 'type', tooltip: 'Type', tools: [
      (KotaTool.text, Icons.title, 'Horizontal Type', 'T'),
    ]),
    ToolGroup(id: 'hand', tooltip: 'Hand', tools: [
      (KotaTool.hand, Icons.pan_tool_alt, 'Hand', 'H'),
    ]),
    ToolGroup(id: 'zoom', tooltip: 'Zoom', tools: [
      (KotaTool.zoom, Icons.search, 'Zoom', 'Z'),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    if (simple) {
      return _simpleRail(context);
    }
    return _studioRail(context);
  }

  Widget _simpleRail(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SizedBox(
        width: 72,
        child: ListView(
          children: [
            for (final item in _simpleTools)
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
            IconButton(
              tooltip: 'Pixel Grid',
              onPressed: controller.togglePixelGrid,
              icon: Icon(controller.document.showPixelGrid ? Icons.grid_4x4 : Icons.grid_3x3),
            ),
          ],
        ),
      ),
    );
  }

  Widget _studioRail(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final two = controller.railTwoColumn;
    return Material(
      color: PsChrome.bar(dark),
      child: SizedBox(
        width: two ? 72 : 40,
        child: Column(
          children: [
            SizedBox(
              height: 18,
              child: IconButton(
                tooltip: two ? 'Single column tools' : 'Two column tools',
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  controller.railTwoColumn = !controller.railTwoColumn;
                  controller.touch();
                },
                icon: Icon(two ? Icons.chevron_left : Icons.chevron_right, size: 14),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                itemCount: groups.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: two ? 2 : 1,
                  mainAxisExtent: 28,
                  crossAxisSpacing: 2,
                  mainAxisSpacing: 1,
                ),
                itemBuilder: (context, index) => _StudioToolButton(
                  controller: controller,
                  group: groups[index],
                ),
              ),
            ),
            ListenableBuilder(
              listenable: controller.colorListenable,
              builder: (context, _) => _SwatchStack(controller: controller),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}

class _StudioToolButton extends StatefulWidget {
  const _StudioToolButton({required this.controller, required this.group});

  final EditorController controller;
  final ToolGroup group;

  @override
  State<_StudioToolButton> createState() => _StudioToolButtonState();
}

class _StudioToolButtonState extends State<_StudioToolButton> {
  DateTime? _lastTap;

  EditorController get controller => widget.controller;
  ToolGroup get group => widget.group;

  (KotaTool, IconData, String, String) get _active {
    return group.tools.firstWhere(
      (t) => t.$1 == controller.tool,
      orElse: () => group.tools.first,
    );
  }

  bool get _selected => group.tools.any((t) => t.$1 == controller.tool);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final item = _active;
    return Tooltip(
      message: item.$3,
      child: GestureDetector(
        onSecondaryTapDown: (details) => _flyout(context, details.globalPosition),
        onLongPressStart: (details) => _flyout(context, details.globalPosition),
        onTap: () {
          final now = DateTime.now();
          final doubled = _lastTap != null && now.difference(_lastTap!) < const Duration(milliseconds: 350);
          _lastTap = now;
          controller.setTool(item.$1);
          if (doubled && item.$1 == KotaTool.hand) controller.fitOnScreen();
          if (doubled && item.$1 == KotaTool.zoom) controller.actualPixels();
        },
        child: Material(
          color: _selected ? PsChrome.raised(dark) : Colors.transparent,
          child: InkWell(
            key: ValueKey('tool-${group.id}'),
            onTap: () {
              final now = DateTime.now();
              final doubled = _lastTap != null && now.difference(_lastTap!) < const Duration(milliseconds: 350);
              _lastTap = now;
              controller.setTool(item.$1);
              if (doubled && item.$1 == KotaTool.hand) controller.fitOnScreen();
              if (doubled && item.$1 == KotaTool.zoom) controller.actualPixels();
            },
            child: SizedBox(
              height: 28,
              child: Stack(
                children: [
                  Center(child: Icon(item.$2, size: 16, color: PsChrome.ink(dark))),
                  if (group.tools.length > 1)
                    Positioned(
                      right: 2,
                      bottom: 2,
                      child: CustomPaint(size: const Size(5, 5), painter: _CornerTriangle(PsChrome.ink(dark))),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _flyout(BuildContext context, Offset global) async {
    if (group.tools.length == 1) {
      controller.setTool(group.tools.first.$1);
      return;
    }
    final selected = await showMenu<KotaTool>(
      context: context,
      position: RelativeRect.fromLTRB(global.dx, global.dy, global.dx, global.dy),
      items: [
        for (final tool in group.tools)
          PopupMenuItem(
            value: tool.$1,
            height: 32,
            child: Row(
              children: [
                Icon(tool.$2, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(tool.$3, style: const TextStyle(fontSize: 12))),
                Text(tool.$4, style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
      ],
    );
    if (selected != null) controller.setTool(selected);
  }
}

class _CornerTriangle extends CustomPainter {
  _CornerTriangle(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _CornerTriangle oldDelegate) => oldDelegate.color != color;
}

class _SwatchStack extends StatelessWidget {
  const _SwatchStack({required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      width: 40,
      child: Stack(
        children: [
          Positioned(
            left: 14,
            top: 18,
            child: _swatch(context, controller.backgroundColor, background: true),
          ),
          Positioned(
            left: 4,
            top: 6,
            child: _swatch(context, controller.color, background: false),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Tooltip(
              message: 'Swap colors (X)',
              child: InkWell(
                key: const ValueKey('swap-colors'),
                onTap: controller.swapColors,
                child: const Padding(
                  padding: EdgeInsets.all(3),
                  child: Icon(Icons.swap_horiz, size: 11),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            bottom: 0,
            child: Tooltip(
              message: 'Default colors (D)',
              child: InkWell(
                key: const ValueKey('reset-bw'),
                onTap: controller.resetDefaultColors,
                child: const Padding(
                  padding: EdgeInsets.all(3),
                  child: Text('■□', style: TextStyle(fontSize: 9)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPicker(BuildContext context, {required bool background}) async {
    final next = await showColorPickerDialog(
      context,
      initial: background ? controller.backgroundColor : controller.color,
      background: background ? controller.color : controller.backgroundColor,
      title: background ? 'Background Color' : 'Foreground Color',
    );
    if (next == null) return;
    if (background) {
      controller.setBackground(next);
    } else {
      controller.setForeground(next);
    }
  }

  Widget _swatch(BuildContext context, int color, {required bool background}) {
    return Tooltip(
      message: background ? 'Background' : 'Foreground',
      child: GestureDetector(
        key: ValueKey(background ? 'bg-swatch' : 'fg-swatch'),
        onTap: () => _openPicker(context, background: background),
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: Color(color),
            border: Border.all(color: Colors.white70),
          ),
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
