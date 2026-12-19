import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../brushes/brush_library.dart';
import '../../models/layer.dart';
import '../../models/tools.dart';
import '../../state/editor_controller.dart';
import '../dialogs/editor_dialogs.dart';
import '../dialogs/filters_dialog.dart';
import '../dialogs/layer_style_dialog.dart';
import 'compact_controls.dart';

class PsMenuAction {
  const PsMenuAction({
    required this.id,
    required this.label,
    required this.icon,
    this.shortcut,
    this.enabled = true,
  });

  final String id;
  final String label;
  final IconData icon;
  final String? shortcut;
  final bool enabled;
}

RelativeRect psMenuPosition(BuildContext context, Offset global, {double width = 280, double height = 420}) {
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
  final size = overlay.size;
  final left = global.dx.clamp(8.0, (size.width - width - 8).clamp(8.0, size.width));
  final top = global.dy.clamp(8.0, (size.height - height - 8).clamp(8.0, size.height));
  return RelativeRect.fromLTRB(left, top, size.width - left - width, size.height - top);
}

PopupMenuItem<String> psMenuItem(PsMenuAction action) {
  return PopupMenuItem<String>(
    value: action.id,
    enabled: action.enabled,
    height: 32,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: Row(
      children: [
        Icon(action.icon, size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(action.label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
        if (action.shortcut != null)
          Text(action.shortcut!, style: const TextStyle(fontSize: 11, color: Color(0xFF9A968C))),
      ],
    ),
  );
}

Future<String?> showPsMenu({
  required BuildContext context,
  required Offset globalPosition,
  required List<PopupMenuEntry<String>> items,
}) {
  return showMenu<String>(
    context: context,
    position: psMenuPosition(context, globalPosition),
    constraints: const BoxConstraints(minWidth: 240, maxWidth: 300, maxHeight: 520),
    items: items,
  );
}

bool isPaintTool(KotaTool tool) {
  switch (tool) {
    case KotaTool.brush:
    case KotaTool.eraser:
    case KotaTool.smudge:
    case KotaTool.retouch:
    case KotaTool.liquify:
      return true;
    default:
      return false;
  }
}

bool isSelectTool(KotaTool tool) => tool == KotaTool.selectRect || tool == KotaTool.selectLasso;

Future<void> showCanvasContextMenu({
  required BuildContext context,
  required EditorController controller,
  required Offset globalPosition,
}) async {
  if (isPaintTool(controller.tool) && controller.selection == null) {
    await showBrushContextPopup(context: context, controller: controller, globalPosition: globalPosition);
    return;
  }
  if (isSelectTool(controller.tool) || controller.selection != null) {
    await _showSelectionMenu(context, controller, globalPosition);
    return;
  }
  await _showGeneralMenu(context, controller, globalPosition);
}

Future<void> _showSelectionMenu(BuildContext context, EditorController c, Offset global) async {
  final choice = await showPsMenu(
    context: context,
    globalPosition: global,
    items: [
      psMenuItem(const PsMenuAction(id: 'deselect', label: 'Deselect', icon: Icons.deselect, shortcut: 'Ctrl+D')),
      psMenuItem(const PsMenuAction(id: 'inverse', label: 'Select Inverse', icon: Icons.flip, shortcut: 'Shift+Ctrl+I')),
      psMenuItem(const PsMenuAction(id: 'all', label: 'Select All', icon: Icons.select_all, shortcut: 'Ctrl+A')),
      const PopupMenuDivider(),
      psMenuItem(const PsMenuAction(id: 'feather', label: 'Feather…', icon: Icons.blur_on)),
      psMenuItem(const PsMenuAction(id: 'expand', label: 'Expand Selection', icon: Icons.open_in_full)),
      psMenuItem(const PsMenuAction(id: 'contract', label: 'Contract Selection', icon: Icons.close_fullscreen)),
      const PopupMenuDivider(),
      psMenuItem(const PsMenuAction(id: 'viaCopy', label: 'Layer via Copy', icon: Icons.copy_all, shortcut: 'Ctrl+J')),
      psMenuItem(const PsMenuAction(id: 'viaCut', label: 'Layer via Cut', icon: Icons.content_cut, shortcut: 'Shift+Ctrl+J')),
      const PopupMenuDivider(),
      psMenuItem(const PsMenuAction(id: 'transform', label: 'Free Transform', icon: Icons.transform, shortcut: 'Ctrl+T')),
      psMenuItem(const PsMenuAction(id: 'fill', label: 'Fill…', icon: Icons.format_color_fill)),
      psMenuItem(const PsMenuAction(id: 'stroke', label: 'Stroke…', icon: Icons.border_outer)),
      psMenuItem(const PsMenuAction(id: 'clear', label: 'Clear / Delete Selection', icon: Icons.delete_outline)),
      const PopupMenuDivider(),
      psMenuItem(const PsMenuAction(id: 'flipH', label: 'Flip Horizontal', icon: Icons.flip)),
      psMenuItem(const PsMenuAction(id: 'flipV', label: 'Flip Vertical', icon: Icons.flip_camera_android)),
      psMenuItem(const PsMenuAction(id: 'rotCW', label: 'Rotate 90° CW', icon: Icons.rotate_right)),
      psMenuItem(const PsMenuAction(id: 'rotCCW', label: 'Rotate 90° CCW', icon: Icons.rotate_left)),
      const PopupMenuDivider(),
      psMenuItem(const PsMenuAction(id: 'copy', label: 'Copy', icon: Icons.copy, shortcut: 'Ctrl+C')),
      psMenuItem(const PsMenuAction(id: 'copyMerged', label: 'Copy Merged', icon: Icons.copy_all, shortcut: 'Shift+Ctrl+C')),
      psMenuItem(const PsMenuAction(id: 'cut', label: 'Cut', icon: Icons.content_cut, shortcut: 'Ctrl+X')),
      psMenuItem(PsMenuAction(id: 'paste', label: 'Paste', icon: Icons.paste, shortcut: 'Ctrl+V', enabled: c.clipboardPixels != null)),
    ],
  );
  if (!context.mounted || choice == null) return;
  await _runCanvasAction(context, c, choice);
}

Future<void> _showGeneralMenu(BuildContext context, EditorController c, Offset global) async {
  final choice = await showPsMenu(
    context: context,
    globalPosition: global,
    items: [
      psMenuItem(const PsMenuAction(id: 'transform', label: 'Free Transform', icon: Icons.transform, shortcut: 'Ctrl+T')),
      psMenuItem(const PsMenuAction(id: 'flipH', label: 'Flip Horizontal', icon: Icons.flip)),
      psMenuItem(const PsMenuAction(id: 'flipV', label: 'Flip Vertical', icon: Icons.flip_camera_android)),
      psMenuItem(const PsMenuAction(id: 'rotCW', label: 'Rotate 90° CW', icon: Icons.rotate_right)),
      psMenuItem(const PsMenuAction(id: 'rotCCW', label: 'Rotate 90° CCW', icon: Icons.rotate_left)),
      psMenuItem(const PsMenuAction(id: 'rot180', label: 'Rotate 180°', icon: Icons.rotate_90_degrees_cw)),
      const PopupMenuDivider(),
      psMenuItem(const PsMenuAction(id: 'style', label: 'Blending Options / Layer Style…', icon: Icons.auto_awesome)),
      psMenuItem(const PsMenuAction(id: 'dup', label: 'Duplicate Layer', icon: Icons.copy, shortcut: 'Ctrl+J')),
      psMenuItem(const PsMenuAction(id: 'new', label: 'New Layer', icon: Icons.add, shortcut: 'Ctrl+Shift+N')),
      psMenuItem(const PsMenuAction(id: 'merge', label: 'Merge Down', icon: Icons.merge, shortcut: 'Ctrl+E')),
      psMenuItem(const PsMenuAction(id: 'flatten', label: 'Flatten Image', icon: Icons.layers)),
      const PopupMenuDivider(),
      psMenuItem(const PsMenuAction(id: 'copy', label: 'Copy', icon: Icons.copy, shortcut: 'Ctrl+C')),
      psMenuItem(const PsMenuAction(id: 'cut', label: 'Cut', icon: Icons.content_cut, shortcut: 'Ctrl+X')),
      psMenuItem(PsMenuAction(id: 'paste', label: 'Paste', icon: Icons.paste, shortcut: 'Ctrl+V', enabled: c.clipboardPixels != null)),
      psMenuItem(const PsMenuAction(id: 'fill', label: 'Fill…', icon: Icons.format_color_fill)),
      psMenuItem(const PsMenuAction(id: 'all', label: 'Select All', icon: Icons.select_all, shortcut: 'Ctrl+A')),
      psMenuItem(const PsMenuAction(id: 'deselect', label: 'Deselect', icon: Icons.deselect, shortcut: 'Ctrl+D')),
      const PopupMenuDivider(),
      psMenuItem(const PsMenuAction(id: 'zoomIn', label: 'Zoom In', icon: Icons.zoom_in, shortcut: 'Ctrl++')),
      psMenuItem(const PsMenuAction(id: 'zoomOut', label: 'Zoom Out', icon: Icons.zoom_out, shortcut: 'Ctrl+-')),
      psMenuItem(const PsMenuAction(id: 'fit', label: 'Fit on Screen', icon: Icons.fit_screen, shortcut: 'Ctrl+0')),
      psMenuItem(const PsMenuAction(id: 'actual', label: 'Actual Pixels (100%)', icon: Icons.photo_size_select_actual, shortcut: 'Ctrl+1')),
      const PopupMenuDivider(),
      psMenuItem(const PsMenuAction(id: 'filters', label: 'Filters & Effects…', icon: Icons.filter)),
      psMenuItem(const PsMenuAction(id: 'gauss', label: 'Gaussian Blur…', icon: Icons.blur_on)),
      psMenuItem(const PsMenuAction(id: 'liquify', label: 'Liquify…', icon: Icons.waves)),
      psMenuItem(const PsMenuAction(id: 'clarify', label: 'Clarify…', icon: Icons.auto_fix_high)),
    ],
  );
  if (!context.mounted || choice == null) return;
  await _runCanvasAction(context, c, choice);
}

Future<void> _runCanvasAction(BuildContext context, EditorController c, String choice) async {
  switch (choice) {
    case 'deselect':
      c.deselect();
      break;
    case 'inverse':
      c.invertSelection();
      break;
    case 'all':
      c.selectAll();
      break;
    case 'feather':
      await showFeatherDialog(context, c);
      break;
    case 'expand':
      c.expandSelection();
      break;
    case 'contract':
      c.contractSelection();
      break;
    case 'viaCopy':
      c.layerViaCopy();
      break;
    case 'viaCut':
      c.layerViaCut();
      break;
    case 'transform':
      await showTransformDialog(context, c, title: 'Free Transform', scale: true, rotate: true, skew: true);
      break;
    case 'fill':
      await showFillDialog(context, c);
      break;
    case 'stroke':
      await showStrokeDialog(context, c);
      break;
    case 'clear':
      c.clearLayer();
      break;
    case 'flipH':
      c.transformActiveLayer(flipH: true);
      break;
    case 'flipV':
      c.transformActiveLayer(flipV: true);
      break;
    case 'rotCW':
      c.transformActiveLayer(rotationDeg: 90);
      break;
    case 'rotCCW':
      c.transformActiveLayer(rotationDeg: -90);
      break;
    case 'rot180':
      c.transformActiveLayer(rotationDeg: 180);
      break;
    case 'copy':
      c.copyLayer();
      break;
    case 'copyMerged':
      c.copyMerged();
      break;
    case 'cut':
      c.cutLayer();
      break;
    case 'paste':
      c.pasteLayer();
      break;
    case 'style':
      await showLayerStyleDialog(context, c);
      break;
    case 'dup':
      c.duplicateLayer();
      break;
    case 'new':
      c.addLayerAbove();
      break;
    case 'merge':
      c.mergeDown();
      break;
    case 'flatten':
      c.flatten();
      break;
    case 'zoomIn':
      c.zoomIn();
      break;
    case 'zoomOut':
      c.zoomOut();
      break;
    case 'fit':
      c.fitOnScreen();
      break;
    case 'actual':
      c.actualPixels();
      break;
    case 'filters':
      await showFiltersDialog(context, c);
      break;
    case 'gauss':
      await showFiltersDialog(context, c, initial: FilterTab.gaussian);
      break;
    case 'liquify':
      await showFiltersDialog(context, c, initial: FilterTab.liquify);
      break;
    case 'clarify':
      await showFiltersDialog(context, c, initial: FilterTab.clarify);
      break;
  }
}

Future<void> showBrushContextPopup({
  required BuildContext context,
  required EditorController controller,
  required Offset globalPosition,
}) async {
  final overlay = Overlay.of(context);
  final box = overlay.context.findRenderObject() as RenderBox;
  const width = 280.0;
  const height = 340.0;
  final left = globalPosition.dx.clamp(8.0, (box.size.width - width - 8).clamp(8.0, box.size.width));
  final top = globalPosition.dy.clamp(8.0, (box.size.height - height - 8).clamp(8.0, box.size.height));
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) {
      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => entry.remove(),
              onSecondaryTap: () => entry.remove(),
            ),
          ),
          Positioned(
            left: left,
            top: top,
            child: _BrushPopupCard(
              controller: controller,
              onClose: () => entry.remove(),
              onLayerStyle: () async {
                entry.remove();
                if (context.mounted) {
                  await showLayerStyleDialog(context, controller);
                }
              },
            ),
          ),
        ],
      );
    },
  );
  overlay.insert(entry);
}

class _BrushPopupCard extends StatefulWidget {
  const _BrushPopupCard({
    required this.controller,
    required this.onClose,
    required this.onLayerStyle,
  });

  final EditorController controller;
  final VoidCallback onClose;
  final Future<void> Function() onLayerStyle;

  @override
  State<_BrushPopupCard> createState() => _BrushPopupCardState();
}

class _BrushPopupCardState extends State<_BrushPopupCard> {
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final presets = BrushLibrary.presets.take(8).toList();
    return Material(
      elevation: 8,
      color: dark ? const Color(0xFF2B2B2E) : const Color(0xFFF4F1EA),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: dark ? const Color(0xFF4A4A50) : const Color(0xFFC8C2B4)),
      ),
      child: SizedBox(
        width: 280,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Brush', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              CompactSliderRow(
                label: 'Size',
                value: c.brush.size,
                min: 1,
                max: 128,
                onChanged: (v) {
                  setState(() => c.brush.size = v);
                  c.touch();
                },
              ),
              CompactSliderRow(
                label: 'Hardness',
                value: c.brush.hardness,
                min: 0,
                max: 1,
                onChanged: (v) {
                  setState(() => c.brush.hardness = v);
                  c.touch();
                },
              ),
              CompactSliderRow(
                label: 'Opacity',
                value: c.brush.opacity,
                min: 0.05,
                max: 1,
                onChanged: (v) {
                  setState(() => c.brush.opacity = v);
                  c.touch();
                },
              ),
              CompactSliderRow(
                label: 'Flow',
                value: c.brush.flow,
                min: 0.05,
                max: 1,
                onChanged: (v) {
                  setState(() => c.brush.flow = v);
                  c.touch();
                },
              ),
              const SizedBox(height: 4),
              const Text('Presets', style: TextStyle(fontSize: 11)),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final preset in presets)
                    CompactToggleChip(
                      label: preset.name,
                      tooltip: preset.name,
                      selected: c.selectedBrushId == preset.id,
                      onSelected: (_) {
                        c.selectBrush(preset);
                        setState(() {});
                      },
                    ),
                ],
              ),
              const Divider(height: 12),
              Wrap(
                spacing: 2,
                children: [
                  CompactIconAction(
                    tooltip: 'Eyedropper',
                    icon: Icons.colorize,
                    onPressed: () {
                      c.setTool(KotaTool.eyedropper);
                      widget.onClose();
                    },
                  ),
                  CompactIconAction(
                    tooltip: 'Layer Style',
                    icon: Icons.auto_awesome,
                    label: 'fx',
                    onPressed: () {
                      unawaited(widget.onLayerStyle());
                    },
                  ),
                  CompactIconAction(
                    tooltip: 'New Layer',
                    icon: Icons.add,
                    onPressed: () {
                      c.addLayerAbove();
                      widget.onClose();
                    },
                  ),
                  CompactIconAction(
                    tooltip: 'Flip Canvas Horizontal',
                    icon: Icons.flip,
                    onPressed: () {
                      c.flipCanvas(horizontal: true);
                      widget.onClose();
                    },
                  ),
                  CompactIconAction(
                    tooltip: 'Fit on Screen',
                    icon: Icons.fit_screen,
                    onPressed: () {
                      c.fitOnScreen();
                      widget.onClose();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showLayerContextMenu({
  required BuildContext context,
  required EditorController controller,
  required Offset globalPosition,
  required int layerIndex,
}) async {
  controller.selectLayer(layerIndex);
  final layer = controller.document.layers[layerIndex];
  final canRasterize = layer.kind != LayerKind.raster;
  final choice = await showPsMenu(
    context: context,
    globalPosition: globalPosition,
    items: [
      psMenuItem(const PsMenuAction(id: 'style', label: 'Blending Options / Layer Style…', icon: Icons.auto_awesome)),
      psMenuItem(const PsMenuAction(id: 'rename', label: 'Rename Layer…', icon: Icons.drive_file_rename_outline)),
      psMenuItem(const PsMenuAction(id: 'dup', label: 'Duplicate Layer', icon: Icons.copy, shortcut: 'Ctrl+J')),
      psMenuItem(PsMenuAction(
        id: 'delete',
        label: 'Delete Layer',
        icon: Icons.delete_outline,
        enabled: controller.document.layers.length > 1,
      )),
      psMenuItem(const PsMenuAction(id: 'newAbove', label: 'New Layer Above', icon: Icons.add, shortcut: 'Ctrl+Shift+N')),
      const PopupMenuDivider(),
      psMenuItem(PsMenuAction(
        id: layer.clippingMask ? 'releaseClip' : 'clip',
        label: layer.clippingMask ? 'Release Clipping Mask' : 'Create Clipping Mask',
        icon: Icons.content_cut,
      )),
      const PopupMenuDivider(),
      psMenuItem(const PsMenuAction(id: 'copyStyle', label: 'Copy Layer Style', icon: Icons.copy_all)),
      psMenuItem(PsMenuAction(
        id: 'pasteStyle',
        label: 'Paste Layer Style',
        icon: Icons.paste,
        enabled: controller.hasCopiedLayerStyle,
      )),
      psMenuItem(PsMenuAction(
        id: 'clearStyle',
        label: 'Clear Layer Style',
        icon: Icons.layers_clear,
        enabled: controller.activeLayerHasEnabledStyles,
      )),
      const PopupMenuDivider(),
      psMenuItem(PsMenuAction(id: 'rasterize', label: 'Rasterize Layer', icon: Icons.grid_on, enabled: canRasterize)),
      psMenuItem(PsMenuAction(
        id: 'lock',
        label: layer.locked ? 'Unlock Layer' : 'Lock Layer',
        icon: layer.locked ? Icons.lock_open : Icons.lock,
      )),
      psMenuItem(PsMenuAction(
        id: 'vis',
        label: layer.visible ? 'Hide Layer' : 'Show Layer',
        icon: layer.visible ? Icons.visibility_off : Icons.visibility,
      )),
      const PopupMenuDivider(),
      psMenuItem(const PsMenuAction(id: 'merge', label: 'Merge Down', icon: Icons.merge, shortcut: 'Ctrl+E')),
      psMenuItem(const PsMenuAction(id: 'mergeVis', label: 'Merge Visible', icon: Icons.layers)),
      psMenuItem(const PsMenuAction(id: 'flatten', label: 'Flatten Image', icon: Icons.layers_outlined)),
    ],
  );
  if (!context.mounted || choice == null) return;
  switch (choice) {
    case 'style':
      await showLayerStyleDialog(context, controller);
      break;
    case 'rename':
      await showRenameLayerDialog(context, controller);
      break;
    case 'dup':
      controller.duplicateLayer();
      break;
    case 'delete':
      controller.deleteLayer();
      break;
    case 'newAbove':
      controller.addLayerAbove();
      break;
    case 'clip':
      controller.setClippingMask(true);
      break;
    case 'releaseClip':
      controller.releaseClippingMask();
      break;
    case 'copyStyle':
      controller.copyLayerStyle();
      break;
    case 'pasteStyle':
      controller.pasteLayerStyle();
      break;
    case 'clearStyle':
      controller.clearLayerStyle();
      break;
    case 'rasterize':
      controller.rasterizeLayer();
      break;
    case 'lock':
      layer.locked = !layer.locked;
      controller.touch();
      break;
    case 'vis':
      layer.visible = !layer.visible;
      unawaited(controller.refreshDisplay());
      break;
    case 'merge':
      controller.mergeDown();
      break;
    case 'mergeVis':
      controller.mergeVisible();
      break;
    case 'flatten':
      controller.flatten();
      break;
  }
}

bool isSecondaryPointer(PointerDownEvent event) =>
    event.buttons == kSecondaryMouseButton || event.buttons == kSecondaryButton;
