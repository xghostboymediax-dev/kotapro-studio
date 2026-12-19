import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../brushes/brush_library.dart';
import '../../models/tools.dart';
import '../../state/editor_controller.dart';
import '../dialogs/editor_dialogs.dart';
import '../dialogs/filters_dialog.dart';
import '../dialogs/layer_style_dialog.dart';
import '../dialogs/retouch_studio_dialog.dart';
import 'compact_controls.dart';
import 'ps_cascade_menu.dart';


Future<void> showCanvasContextMenu({
  required BuildContext context,
  required EditorController controller,
  required Offset globalPosition,
}) async {
  if (isPaintTool(controller.tool) && controller.selection == null) {
    await showBrushContextPopup(context: context, controller: controller, globalPosition: globalPosition);
    return;
  }
  final choice = await showPsCascadeMenu(
    context: context,
    globalPosition: globalPosition,
    entries: canvasMenuEntries(controller, selectionMode: isSelectTool(controller.tool) || controller.selection != null),
  );
  if (!context.mounted || choice == null) return;
  await runStudioMenuAction(context, controller, choice);
}

List<PsCascadeEntry> canvasMenuEntries(EditorController c, {required bool selectionMode}) {
  return <PsCascadeEntry>[
    if (selectionMode) ...[
      const PsCascadeEntry.item(id: 'deselect', label: 'Deselect', icon: Icons.deselect, shortcut: 'Ctrl+D'),
      const PsCascadeEntry.item(id: 'inverse', label: 'Select Inverse', icon: Icons.flip, shortcut: 'Shift+Ctrl+I'),
      const PsCascadeEntry.item(id: 'all', label: 'Select All', icon: Icons.select_all, shortcut: 'Ctrl+A'),
      const PsCascadeEntry.item(id: 'viaCopy', label: 'Layer via Copy', icon: Icons.copy_all, shortcut: 'Ctrl+J'),
      const PsCascadeEntry.divider(),
    ] else ...[
      const PsCascadeEntry.item(id: 'transform', label: 'Free Transform', icon: Icons.transform, shortcut: 'Ctrl+T'),
      const PsCascadeEntry.item(id: 'fit', label: 'Fit on Screen', icon: Icons.fit_screen, shortcut: 'Ctrl+0'),
      const PsCascadeEntry.item(id: 'filters', label: 'Filters & Effects…', icon: Icons.filter),
      const PsCascadeEntry.divider(),
    ],
    ...studioPowerEntries(c),
  ];
}

List<PsCascadeEntry> studioPowerEntries(EditorController c) {
  return <PsCascadeEntry>[
    const PsCascadeEntry.submenu(
      label: 'Transform',
      icon: Icons.transform,
      children: [
        PsCascadeEntry.item(id: 'transform', label: 'Free Transform', icon: Icons.transform, shortcut: 'Ctrl+T'),
        PsCascadeEntry.item(id: 'flipH', label: 'Flip Horizontal', icon: Icons.flip),
        PsCascadeEntry.item(id: 'flipV', label: 'Flip Vertical', icon: Icons.flip_camera_android),
        PsCascadeEntry.item(id: 'rotCW', label: 'Rotate 90° CW', icon: Icons.rotate_right),
        PsCascadeEntry.item(id: 'rotCCW', label: 'Rotate 90° CCW', icon: Icons.rotate_left),
        PsCascadeEntry.item(id: 'rot180', label: 'Rotate 180°', icon: Icons.rotate_90_degrees_cw),
        PsCascadeEntry.item(id: 'scaleFit', label: 'Scale/Fit to Canvas', icon: Icons.fit_screen),
      ],
    ),
    const PsCascadeEntry.submenu(
      label: 'Quick Adjustments',
      icon: Icons.tune,
      children: [
        PsCascadeEntry.item(id: 'levels', label: 'Levels…', icon: Icons.tonality),
        PsCascadeEntry.item(id: 'curves', label: 'Curves…', icon: Icons.show_chart),
        PsCascadeEntry.item(id: 'hueSat', label: 'Hue/Saturation…', icon: Icons.palette),
        PsCascadeEntry.item(id: 'brightContrast', label: 'Brightness/Contrast…', icon: Icons.brightness_6),
        PsCascadeEntry.item(id: 'colorBalance', label: 'Color Balance…', icon: Icons.color_lens),
        PsCascadeEntry.item(id: 'autoTone', label: 'Auto Tone', icon: Icons.auto_fix_high),
        PsCascadeEntry.item(id: 'autoContrast', label: 'Auto Contrast', icon: Icons.contrast),
        PsCascadeEntry.item(id: 'invert', label: 'Invert', icon: Icons.invert_colors),
        PsCascadeEntry.item(id: 'desaturate', label: 'Desaturate / Black & White', icon: Icons.filter_b_and_w),
      ],
    ),
    PsCascadeEntry.submenu(
      label: 'Selection & Masking',
      icon: Icons.select_all,
      children: [
        const PsCascadeEntry.item(id: 'all', label: 'Select All', icon: Icons.select_all, shortcut: 'Ctrl+A'),
        const PsCascadeEntry.item(id: 'deselect', label: 'Deselect', icon: Icons.deselect, shortcut: 'Ctrl+D'),
        const PsCascadeEntry.item(id: 'inverse', label: 'Select Inverse', icon: Icons.flip, shortcut: 'Shift+Ctrl+I'),
        const PsCascadeEntry.item(id: 'feather', label: 'Feather…', icon: Icons.blur_on),
        const PsCascadeEntry.item(id: 'expand', label: 'Expand…', icon: Icons.open_in_full),
        const PsCascadeEntry.item(id: 'contract', label: 'Contract…', icon: Icons.close_fullscreen),
        const PsCascadeEntry.item(id: 'viaCopy', label: 'Layer via Copy', icon: Icons.copy_all, shortcut: 'Ctrl+J'),
        const PsCascadeEntry.item(id: 'viaCut', label: 'Layer via Cut', icon: Icons.content_cut, shortcut: 'Shift+Ctrl+J'),
        PsCascadeEntry.item(
          id: 'toggleMask',
          label: c.document.activeLayer.mask == null ? 'Add Layer Mask' : 'Toggle Layer Mask',
          icon: Icons.gradient,
        ),
        PsCascadeEntry.item(
          id: c.document.activeLayer.clippingMask ? 'releaseClip' : 'clip',
          label: c.document.activeLayer.clippingMask ? 'Release Clipping Mask' : 'Create Clipping Mask',
          icon: Icons.content_cut,
        ),
      ],
    ),
    PsCascadeEntry.submenu(
      label: 'Layer Style (fx)',
      icon: Icons.auto_awesome,
      children: [
        const PsCascadeEntry.item(id: 'style', label: 'Layer Style (fx)…', icon: Icons.auto_awesome),
        const PsCascadeEntry.item(id: 'copyStyle', label: 'Copy Layer Style', icon: Icons.copy_all),
        PsCascadeEntry.item(id: 'pasteStyle', label: 'Paste Layer Style', icon: Icons.paste, enabled: c.hasCopiedLayerStyle),
        PsCascadeEntry.item(id: 'clearStyle', label: 'Clear Layer Style', icon: Icons.layers_clear, enabled: c.activeLayerHasEnabledStyles),
        const PsCascadeEntry.item(id: 'fill', label: 'Fill…', icon: Icons.format_color_fill),
        const PsCascadeEntry.item(id: 'stroke', label: 'Stroke…', icon: Icons.border_outer),
        const PsCascadeEntry.item(id: 'merge', label: 'Merge Down', icon: Icons.merge, shortcut: 'Ctrl+E'),
        const PsCascadeEntry.item(id: 'mergeVis', label: 'Merge Visible', icon: Icons.layers),
        const PsCascadeEntry.item(id: 'flatten', label: 'Flatten Image', icon: Icons.layers_outlined),
      ],
    ),
    const PsCascadeEntry.submenu(
      label: 'Arrange',
      icon: Icons.flip_to_front,
      children: [
        PsCascadeEntry.item(id: 'front', label: 'Bring to Front', icon: Icons.vertical_align_top, shortcut: 'Shift+Ctrl+]'),
        PsCascadeEntry.item(id: 'forward', label: 'Bring Forward', icon: Icons.arrow_upward, shortcut: 'Ctrl+]'),
        PsCascadeEntry.item(id: 'backward', label: 'Send Backward', icon: Icons.arrow_downward, shortcut: 'Ctrl+['),
        PsCascadeEntry.item(id: 'back', label: 'Send to Back', icon: Icons.vertical_align_bottom, shortcut: 'Shift+Ctrl+['),
      ],
    ),
    const PsCascadeEntry.submenu(
      label: 'Align to Canvas',
      icon: Icons.align_horizontal_center,
      children: [
        PsCascadeEntry.item(id: 'alignLeft', label: 'Align Left', icon: Icons.align_horizontal_left),
        PsCascadeEntry.item(id: 'alignHCenter', label: 'Align Horizontal Center', icon: Icons.align_horizontal_center),
        PsCascadeEntry.item(id: 'alignRight', label: 'Align Right', icon: Icons.align_horizontal_right),
        PsCascadeEntry.item(id: 'alignTop', label: 'Align Top', icon: Icons.align_vertical_top),
        PsCascadeEntry.item(id: 'alignVCenter', label: 'Align Vertical Center', icon: Icons.align_vertical_center),
        PsCascadeEntry.item(id: 'alignBottom', label: 'Align Bottom', icon: Icons.align_vertical_bottom),
        PsCascadeEntry.item(id: 'alignCenter', label: 'Center on Page', icon: Icons.filter_center_focus),
      ],
    ),
    const PsCascadeEntry.submenu(
      label: 'Fitting',
      icon: Icons.aspect_ratio,
      children: [
        PsCascadeEntry.item(id: 'fillFrame', label: 'Fill Frame Proportionally', icon: Icons.crop_free),
        PsCascadeEntry.item(id: 'fitProp', label: 'Fit Content Proportionally', icon: Icons.fit_screen),
        PsCascadeEntry.item(id: 'fitFrame', label: 'Fit Content to Frame', icon: Icons.fullscreen),
        PsCascadeEntry.item(id: 'centerContent', label: 'Center Content', icon: Icons.center_focus_strong),
      ],
    ),
    PsCascadeEntry.submenu(
      label: 'Layout & Guides',
      icon: Icons.grid_on,
      children: [
        PsCascadeEntry.item(id: 'grid', label: c.showGrid ? 'Hide Grid' : 'Toggle Grid', icon: Icons.grid_on),
        PsCascadeEntry.item(id: 'pixelGrid', label: c.document.showPixelGrid ? 'Hide Pixel Grid' : 'Pixel Grid', icon: Icons.grid_4x4),
        PsCascadeEntry.item(id: 'snapPixel', label: c.document.snapToPixel ? 'Snap to Pixel: On' : 'Snap to Pixel', icon: Icons.grid_3x3),
        PsCascadeEntry.item(id: 'guides', label: c.showGuides ? 'Hide Guides / Rulers' : 'Toggle Guides / Rulers', icon: Icons.straighten),
        PsCascadeEntry.item(id: 'bleed', label: c.showPrintBleed ? 'Hide Print Bleed & Trim' : 'Toggle Print Bleed & Trim Preview', icon: Icons.crop),
        PsCascadeEntry.item(id: 'lock', label: c.document.activeLayer.locked ? 'Unlock Layer Position' : 'Lock Layer Position', icon: Icons.lock),
        const PsCascadeEntry.item(id: 'rasterize', label: 'Convert Type to Outlines / Rasterize Layer', icon: Icons.grid_on),
        const PsCascadeEntry.item(id: 'exportPrint', label: 'Export Print-Ready (300 DPI)…', icon: Icons.print),
      ],
    ),
    const PsCascadeEntry.submenu(
      label: 'Facetune Retouch Plugin',
      icon: Icons.face_retouching_natural,
      children: [
        PsCascadeEntry.item(id: 'retouchStudio', label: 'Open Retouch Studio…', icon: Icons.face_retouching_natural),
        PsCascadeEntry.item(id: 'smoothSkin', label: 'Smooth Skin', icon: Icons.blur_on),
        PsCascadeEntry.item(id: 'healBrush', label: 'Blemish / Heal Brush', icon: Icons.healing),
        PsCascadeEntry.item(id: 'whiten', label: 'Whiten & Brighten', icon: Icons.wb_sunny),
        PsCascadeEntry.item(id: 'reshape', label: 'Reshape / Liquify Face & Body', icon: Icons.waves),
        PsCascadeEntry.item(id: 'detailPop', label: 'Detail Pop & Clarify', icon: Icons.auto_fix_high),
        PsCascadeEntry.item(id: 'matte', label: 'Matte / De-Shine', icon: Icons.tonality),
        PsCascadeEntry.item(id: 'glow', label: 'Glamour Glow / Relight', icon: Icons.flare),
      ],
    ),
    const PsCascadeEntry.divider(),
    const PsCascadeEntry.item(id: 'copy', label: 'Copy', icon: Icons.copy, shortcut: 'Ctrl+C'),
    const PsCascadeEntry.item(id: 'cut', label: 'Cut', icon: Icons.content_cut, shortcut: 'Ctrl+X'),
    PsCascadeEntry.item(id: 'paste', label: 'Paste', icon: Icons.paste, shortcut: 'Ctrl+V', enabled: c.clipboardPixels != null),
    const PsCascadeEntry.item(id: 'zoomIn', label: 'Zoom In', icon: Icons.zoom_in, shortcut: 'Ctrl++'),
    const PsCascadeEntry.item(id: 'zoomOut', label: 'Zoom Out', icon: Icons.zoom_out, shortcut: 'Ctrl+-'),
    const PsCascadeEntry.item(id: 'actual', label: 'Actual Pixels (100%)', icon: Icons.photo_size_select_actual, shortcut: 'Ctrl+1'),
  ];
}

Future<void> runStudioMenuAction(BuildContext context, EditorController c, String choice) async {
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
      await showExpandContractDialog(context, c, expand: true);
      break;
    case 'contract':
      await showExpandContractDialog(context, c, expand: false);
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
    case 'scaleFit':
      c.scaleFitToCanvas();
      break;
    case 'levels':
      await showAdjustmentDialog(context, c, AdjustmentKind.levels);
      break;
    case 'curves':
      await showAdjustmentDialog(context, c, AdjustmentKind.curves);
      break;
    case 'hueSat':
      await showAdjustmentDialog(context, c, AdjustmentKind.hueSat);
      break;
    case 'brightContrast':
      await showAdjustmentDialog(context, c, AdjustmentKind.brightnessContrast);
      break;
    case 'colorBalance':
      await showAdjustmentDialog(context, c, AdjustmentKind.colorBalance);
      break;
    case 'autoTone':
      await showAdjustmentDialog(context, c, AdjustmentKind.autoTone);
      break;
    case 'autoContrast':
      c.applyAutoContrast();
      break;
    case 'invert':
      c.applyInvert();
      break;
    case 'desaturate':
      c.applyDesaturate();
      break;
    case 'toggleMask':
      c.toggleLayerMask();
      break;
    case 'clip':
      c.setClippingMask(true);
      break;
    case 'releaseClip':
      c.releaseClippingMask();
      break;
    case 'copyStyle':
      c.copyLayerStyle();
      break;
    case 'pasteStyle':
      c.pasteLayerStyle();
      break;
    case 'clearStyle':
      c.clearLayerStyle();
      break;
    case 'mergeVis':
      c.mergeVisible();
      break;
    case 'front':
      c.bringToFront();
      break;
    case 'forward':
      c.bringForward();
      break;
    case 'backward':
      c.sendBackward();
      break;
    case 'back':
      c.sendToBack();
      break;
    case 'alignLeft':
      c.alignActiveLayer('left');
      break;
    case 'alignHCenter':
      c.alignActiveLayer('hcenter');
      break;
    case 'alignRight':
      c.alignActiveLayer('right');
      break;
    case 'alignTop':
      c.alignActiveLayer('top');
      break;
    case 'alignVCenter':
      c.alignActiveLayer('vcenter');
      break;
    case 'alignBottom':
      c.alignActiveLayer('bottom');
      break;
    case 'alignCenter':
      c.alignActiveLayer('center');
      break;
    case 'fillFrame':
      c.fitActiveLayer(fillFrame: true, proportional: true);
      break;
    case 'fitProp':
      c.fitActiveLayer(fillFrame: false, proportional: true);
      break;
    case 'fitFrame':
      c.fitActiveLayer(fillFrame: true, proportional: false);
      break;
    case 'centerContent':
      c.alignActiveLayer('center');
      break;
    case 'grid':
      c.showGrid = !c.showGrid;
      c.touch();
      break;
    case 'pixelGrid':
      c.togglePixelGrid();
      break;
    case 'snapPixel':
      c.toggleSnapToPixel();
      break;
    case 'guides':
      c.showGuides = !c.showGuides;
      c.showPerspective = c.showGuides;
      c.touch();
      break;
    case 'bleed':
      c.showPrintBleed = !c.showPrintBleed;
      c.touch();
      break;
    case 'lock':
      c.document.activeLayer.locked = !c.document.activeLayer.locked;
      c.touch();
      break;
    case 'rasterize':
      c.rasterizeLayer();
      break;
    case 'exportPrint':
      await c.exportPrintReady();
      break;
    case 'retouchStudio':
      await showRetouchStudioDialog(context, c);
      break;
    case 'smoothSkin':
      c.applySmoothSkin();
      break;
    case 'healBrush':
      c.openRetouchMode(RetouchKind.heal);
      break;
    case 'whiten':
      c.applyWhitenBrighten();
      break;
    case 'reshape':
      c.openLiquifyReshape();
      break;
    case 'detailPop':
      c.applyDetailPop();
      break;
    case 'matte':
      c.applyMatteDeShine();
      break;
    case 'glow':
      c.applyGlamourGlow();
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
                  CompactIconAction(
                    tooltip: 'Facetune Retouch Plugin',
                    icon: Icons.face_retouching_natural,
                    onPressed: () {
                      widget.onClose();
                      unawaited(showRetouchStudioDialog(context, c));
                    },
                  ),
                  CompactIconAction(
                    tooltip: 'Studio actions',
                    icon: Icons.more_horiz,
                    onPressed: () {
                      widget.onClose();
                      unawaited(() async {
                        final choice = await showPsCascadeMenu(
                          context: context,
                          globalPosition: Offset.zero,
                          entries: studioPowerEntries(c),
                        );
                        if (context.mounted && choice != null) {
                          await runStudioMenuAction(context, c, choice);
                        }
                      }());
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
  final choice = await showPsCascadeMenu(
    context: context,
    globalPosition: globalPosition,
    entries: [
      const PsCascadeEntry.item(id: 'style', label: 'Blending Options / Layer Style…', icon: Icons.auto_awesome),
      const PsCascadeEntry.item(id: 'rename', label: 'Rename Layer…', icon: Icons.drive_file_rename_outline),
      const PsCascadeEntry.item(id: 'dup', label: 'Duplicate Layer', icon: Icons.copy, shortcut: 'Ctrl+J'),
      PsCascadeEntry.item(
        id: 'delete',
        label: 'Delete Layer',
        icon: Icons.delete_outline,
        enabled: controller.document.layers.length > 1,
      ),
      const PsCascadeEntry.item(id: 'newAbove', label: 'New Layer Above', icon: Icons.add, shortcut: 'Ctrl+Shift+N'),
      const PsCascadeEntry.divider(),
      const PsCascadeEntry.item(id: 'copyStyle', label: 'Copy Layer Style', icon: Icons.copy_all),
      PsCascadeEntry.item(id: 'pasteStyle', label: 'Paste Layer Style', icon: Icons.paste, enabled: controller.hasCopiedLayerStyle),
      PsCascadeEntry.item(id: 'clearStyle', label: 'Clear Layer Style', icon: Icons.layers_clear, enabled: controller.activeLayerHasEnabledStyles),
      const PsCascadeEntry.divider(),
      PsCascadeEntry.item(
        id: 'vis',
        label: layer.visible ? 'Hide Layer' : 'Show Layer',
        icon: layer.visible ? Icons.visibility_off : Icons.visibility,
      ),
      const PsCascadeEntry.divider(),
      ...studioPowerEntries(controller),
    ],
  );
  if (!context.mounted || choice == null) return;
  switch (choice) {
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
    case 'vis':
      layer.visible = !layer.visible;
      controller.touch();
      unawaited(controller.refreshDisplay());
      break;
    default:
      await runStudioMenuAction(context, controller, choice);
      break;
  }
}

bool isSecondaryPointer(PointerDownEvent event) =>
    event.buttons == kSecondaryMouseButton || event.buttons == kSecondaryButton;
