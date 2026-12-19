import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../models/blend_mode.dart';
import '../../state/editor_controller.dart';
import '../widgets/compact_controls.dart';
import '../widgets/ps_context_menu.dart';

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
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
          child: Wrap(
            spacing: 0,
            children: [
              CompactIconAction(tooltip: 'Add layer', icon: Icons.add, onPressed: controller.addLayer),
              CompactIconAction(tooltip: 'Duplicate', icon: Icons.copy, onPressed: controller.duplicateLayer),
              CompactIconAction(tooltip: 'Merge down', icon: Icons.merge, onPressed: controller.mergeDown),
              CompactIconAction(tooltip: 'Flatten', icon: Icons.layers, onPressed: controller.flatten),
              CompactIconAction(tooltip: 'Delete', icon: Icons.delete_outline, onPressed: controller.deleteLayer),
              CompactIconAction(tooltip: 'Layer Style', icon: Icons.auto_awesome, label: 'fx', onPressed: onOpenStyles),
            ],
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            buildDefaultDragHandles: false,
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
                onSecondaryTapDown: (details) {
                  unawaited(showLayerContextMenu(
                    context: context,
                    controller: controller,
                    globalPosition: details.globalPosition,
                    layerIndex: layerIndex,
                  ));
                },
                child: Material(
                  color: selected
                      ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.16)
                      : Colors.transparent,
                  child: SizedBox(
                    height: 32,
                    child: Row(
                      children: [
                        ReorderableDragStartListener(
                          index: index,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(Icons.drag_indicator, size: 14),
                          ),
                        ),
                        CompactIconAction(
                          tooltip: layer.visible ? 'Hide layer' : 'Show layer',
                          icon: layer.visible ? Icons.visibility : Icons.visibility_off,
                          onPressed: () {
                            layer.visible = !layer.visible;
                            controller.refreshDisplay(chrome: false);
                          },
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              controller.document.activeLayerIndex = layerIndex;
                              controller.touch();
                            },
                            child: Text(layer.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                        CompactIconAction(
                          tooltip: 'Layer Style',
                          icon: Icons.auto_awesome,
                          onPressed: () {
                            controller.document.activeLayerIndex = layerIndex;
                            controller.touch();
                            onOpenStyles?.call();
                          },
                        ),
                        CompactIconAction(
                          tooltip: layer.locked ? 'Unlock' : 'Lock',
                          icon: layer.locked ? Icons.lock : Icons.lock_open,
                          onPressed: () {
                            layer.locked = !layer.locked;
                            controller.touch();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (layers.isNotEmpty)
          CompactSection(
            title: 'Layer options',
            child: Column(
              children: [
                DropdownButton<KotaBlendMode>(
                  isExpanded: true,
                  isDense: true,
                  value: controller.document.activeLayer.blendMode,
                  items: KotaBlendMode.values
                      .map((m) => DropdownMenuItem(value: m, child: Text(m.label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))))
                      .toList(),
                  onChanged: (mode) {
                    if (mode == null) return;
                    controller.document.activeLayer.blendMode = mode;
                    controller.refreshDisplay(chrome: false);
                  },
                ),
                CompactSliderRow(
                  label: 'Opacity',
                  value: controller.document.activeLayer.opacity,
                  min: 0,
                  max: 1,
                  onChanged: (v) {
                    controller.document.activeLayer.opacity = v;
                    controller.refreshDisplay(chrome: false);
                  },
                ),
                Row(
                  children: [
                    Expanded(
                      child: CompactToggleChip(
                        label: 'Clip',
                        tooltip: 'Clipping mask',
                        selected: controller.document.activeLayer.clippingMask,
                        onSelected: (v) {
                          controller.document.activeLayer.clippingMask = v;
                          controller.refreshDisplay(chrome: false);
                        },
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: CompactToggleChip(
                        label: 'Mask',
                        tooltip: 'Layer mask',
                        selected: controller.document.activeLayer.mask != null,
                        onSelected: (v) {
                          if (v) {
                            controller.document.activeLayer.enableMask();
                          } else {
                            controller.document.activeLayer.mask = null;
                          }
                          controller.refreshDisplay(chrome: false);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
