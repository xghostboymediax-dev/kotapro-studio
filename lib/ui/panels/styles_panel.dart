import 'package:material_ui/material_ui.dart';

import '../../models/layer_style.dart';
import '../../state/editor_controller.dart';
import '../widgets/compact_controls.dart';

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
          padding: const EdgeInsets.fromLTRB(8, 4, 4, 2),
          child: Row(
            children: [
              const Expanded(
                child: Text('Drag to reorder', style: TextStyle(fontSize: 11)),
              ),
              CompactIconAction(
                tooltip: 'Open Layer Style dialog',
                icon: Icons.auto_awesome,
                label: 'fx',
                onPressed: onOpenDialog,
              ),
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
              return SizedBox(
                key: ValueKey(style.id),
                height: 30,
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(Icons.drag_handle, size: 14),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: onOpenDialog,
                        child: Text(style.kind.label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                    Transform.scale(
                      scale: 0.75,
                      child: Switch(
                        value: style.enabled,
                        onChanged: (v) {
                          style.enabled = v;
                          controller.refreshDisplay();
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
