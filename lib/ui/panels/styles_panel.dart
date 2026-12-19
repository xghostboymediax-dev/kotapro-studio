import 'package:material_ui/material_ui.dart';

import '../../models/layer_style.dart';
import '../../state/editor_controller.dart';

class StylesPanel extends StatelessWidget {
  const StylesPanel({super.key, required this.controller, this.onOpenDialog});

  final EditorController controller;
  final VoidCallback? onOpenDialog;

  @override
  Widget build(BuildContext context) {
    final styles = controller.document.activeLayer.styles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Expanded(child: Text('Layer Styles — drag to reorder. Renderer follows this stack.')),
              TextButton(onPressed: onOpenDialog, child: const Text('fx')),
            ],
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            itemCount: styles.length,
            onReorderItem: (from, to) {
              controller.reorderStyle(from, to);
            },
            itemBuilder: (context, index) {
              final style = styles[index];
              return ExpansionTile(
                key: ValueKey(style.id),
                leading: const Icon(Icons.drag_handle),
                title: Text(style.kind.label),
                trailing: Switch(
                  value: style.enabled,
                  onChanged: (v) {
                    style.enabled = v;
                    controller.refreshDisplay();
                  },
                ),
                children: [
                  _slider('Opacity', style.opacity, 0, 1, (v) => style.opacity = v),
                  _slider('Size', style.size, 1, 32, (v) => style.size = v),
                  _slider('Distance', style.distance, 0, 40, (v) => style.distance = v),
                  _slider('Angle', style.angle, 0, 360, (v) => style.angle = v),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _slider(String label, double value, double min, double max, ValueChanged<double> set) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          SizedBox(width: 72, child: Text(label)),
          Expanded(
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: (v) {
                set(v);
                controller.refreshDisplay();
              },
            ),
          ),
        ],
      ),
    );
  }
}
