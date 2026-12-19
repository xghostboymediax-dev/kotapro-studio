import 'package:material_ui/material_ui.dart';

import '../../models/blend_mode.dart';
import '../../state/editor_controller.dart';

class LayersPanel extends StatelessWidget {
  const LayersPanel({super.key, required this.controller, this.onOpenStyles});

  final EditorController controller;
  final VoidCallback? onOpenStyles;

  @override
  Widget build(BuildContext context) {
    final layers = controller.document.layers;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            spacing: 4,
            children: [
              IconButton(tooltip: 'Add layer', onPressed: controller.addLayer, icon: const Icon(Icons.add)),
              IconButton(tooltip: 'Duplicate', onPressed: controller.duplicateLayer, icon: const Icon(Icons.copy)),
              IconButton(tooltip: 'Merge down', onPressed: controller.mergeDown, icon: const Icon(Icons.merge)),
              IconButton(tooltip: 'Flatten', onPressed: controller.flatten, icon: const Icon(Icons.layers)),
              IconButton(tooltip: 'Delete', onPressed: controller.deleteLayer, icon: const Icon(Icons.delete_outline)),
              IconButton(
                tooltip: 'Layer Style',
                onPressed: onOpenStyles,
                icon: const Icon(Icons.auto_awesome),
              ),
            ],
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            itemCount: layers.length,
            onReorderItem: (from, to) {
              final visualFrom = layers.length - 1 - from;
              final visualTo = layers.length - 1 - to;
              controller.reorderLayer(visualFrom, visualTo);
            },
            itemBuilder: (context, index) {
              final layerIndex = layers.length - 1 - index;
              final layer = layers[layerIndex];
              final selected = layerIndex == controller.document.activeLayerIndex;
              return GestureDetector(
                key: ValueKey(layer.id),
                onDoubleTap: () {
                  controller.document.activeLayerIndex = layerIndex;
                  controller.touch();
                  onOpenStyles?.call();
                },
                child: ListTile(
                  selected: selected,
                  dense: true,
                  leading: IconButton(
                    icon: Icon(layer.visible ? Icons.visibility : Icons.visibility_off, size: 18),
                    onPressed: () {
                      layer.visible = !layer.visible;
                      controller.refreshDisplay();
                    },
                  ),
                  title: Text(layer.name, overflow: TextOverflow.ellipsis),
                  subtitle: Text(layer.blendMode.label, overflow: TextOverflow.ellipsis),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'fx',
                        icon: const Text('fx', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                        onPressed: () {
                          controller.document.activeLayerIndex = layerIndex;
                          controller.touch();
                          onOpenStyles?.call();
                        },
                      ),
                      IconButton(
                        icon: Icon(layer.locked ? Icons.lock : Icons.lock_open, size: 18),
                        onPressed: () {
                          layer.locked = !layer.locked;
                          controller.touch();
                        },
                      ),
                    ],
                  ),
                  onTap: () {
                    controller.document.activeLayerIndex = layerIndex;
                    controller.touch();
                  },
                ),
              );
            },
          ),
        ),
        if (layers.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButton<KotaBlendMode>(
              isExpanded: true,
              value: controller.document.activeLayer.blendMode,
              items: KotaBlendMode.values
                  .map((m) => DropdownMenuItem(value: m, child: Text(m.label, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (mode) {
                if (mode == null) return;
                controller.document.activeLayer.blendMode = mode;
                controller.refreshDisplay();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                const Text('Opacity'),
                Expanded(
                  child: Slider(
                    value: controller.document.activeLayer.opacity,
                    onChanged: (v) {
                      controller.document.activeLayer.opacity = v;
                      controller.refreshDisplay();
                    },
                  ),
                ),
              ],
            ),
          ),
          SwitchListTile(
            dense: true,
            title: const Text('Clipping mask'),
            value: controller.document.activeLayer.clippingMask,
            onChanged: (v) {
              controller.document.activeLayer.clippingMask = v;
              controller.refreshDisplay();
            },
          ),
          SwitchListTile(
            dense: true,
            title: const Text('Layer mask'),
            value: controller.document.activeLayer.mask != null,
            onChanged: (v) {
              if (v) {
                controller.document.activeLayer.enableMask();
              } else {
                controller.document.activeLayer.mask = null;
              }
              controller.refreshDisplay();
            },
          ),
        ],
      ],
    );
  }
}
