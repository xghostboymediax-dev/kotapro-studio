import 'package:material_ui/material_ui.dart';

import '../../core/prefs/app_prefs.dart';
import '../../core/theme/kota_theme.dart';
import '../../engine/filters.dart';
import '../../io/image_codec.dart';
import '../../models/layer_style.dart';
import '../../models/tools.dart';
import '../../state/editor_controller.dart';
import '../dialogs/editor_dialogs.dart';
import '../dialogs/filters_dialog.dart';
import '../dialogs/layer_style_dialog.dart';
import '../panels/preferences_panel.dart';
import 'tool_rail.dart';

class PsMenuBar extends StatelessWidget {
  const PsMenuBar({
    super.key,
    required this.controller,
    required this.onToggleTimeline,
  });

  final EditorController controller;
  final VoidCallback onToggleTimeline;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bar = dark ? const Color(0xFF2B2B2E) : const Color(0xFFE8E4DA);
    final box = dark ? const Color(0xFF35353A) : const Color(0xFFF4F1EA);
    final hover = dark ? const Color(0xFF45454C) : const Color(0xFFD9D3C6);
    final ink = dark ? const Color(0xFFF2F0EA) : const Color(0xFF1C1C1E);
    final border = dark ? const Color(0xFF4A4A50) : const Color(0xFFC8C2B4);

    ButtonStyle tabStyle() => ButtonStyle(
          visualDensity: VisualDensity.compact,
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8, vertical: 2)),
          minimumSize: const WidgetStatePropertyAll(Size(0, 24)),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: WidgetStatePropertyAll(ink),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused) ||
                states.contains(WidgetState.pressed)) {
              return hover;
            }
            return box;
          }),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(3),
              side: BorderSide(color: border),
            ),
          ),
        );

    Widget tab(String label, List<Widget> children) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
        child: SubmenuButton(
          style: tabStyle(),
          menuChildren: children,
          child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      );
    }

    MenuItemButton item(String label, VoidCallback? onPressed, {String? shortcut}) {
      return MenuItemButton(
        onPressed: onPressed,
        trailingIcon: shortcut == null ? null : Text(shortcut, style: TextStyle(fontSize: 11, color: ink.withValues(alpha: 0.65))),
        child: Text(label),
      );
    }

    SubmenuButton nest(String label, List<Widget> children) {
      return SubmenuButton(
        menuChildren: children,
        child: Text(label),
      );
    }

    return Material(
      color: bar,
      child: SizedBox(
        height: 30,
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF171719),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: const Text('K', style: TextStyle(color: Color(0xFFFF603B), fontSize: 11, fontWeight: FontWeight.w800)),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: MenuBar(
                  style: MenuStyle(
                    backgroundColor: WidgetStatePropertyAll(bar),
                    elevation: const WidgetStatePropertyAll(0),
                    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 2)),
                    shadowColor: const WidgetStatePropertyAll(Colors.transparent),
                  ),
                  children: [
                    tab('File', [
                      item('New File…', () => _newFile(context)),
                      item('Open / Import…', controller.openProject),
                      item('Save', controller.saveProject, shortcut: 'Ctrl+S'),
                      item('Save As .kdp…', controller.saveProjectAs),
                      nest('Export As', [
                        item('PNG…', () => controller.exportRaster(RasterExportFormat.png)),
                        item('JPEG…', () => controller.exportRaster(RasterExportFormat.jpg)),
                        item('WebP…', () => controller.exportRaster(RasterExportFormat.webp)),
                        item('PSD…', controller.exportPsd),
                        item('GIF…', () => controller.exportRaster(RasterExportFormat.gif)),
                        item('TIFF…', () => controller.exportRaster(RasterExportFormat.tiff)),
                        item('Export As…', () => showExportDialog(context, controller)),
                      ]),
                      item('Document Info…', () => showDocumentInfoDialog(context, controller)),
                      item('Preferences…', () => _prefs(context)),
                    ]),
                    tab('Edit', [
                      item('Undo', controller.undoOnce, shortcut: 'Ctrl+Z'),
                      item('Redo', controller.redoOnce, shortcut: 'Ctrl+Shift+Z'),
                      item('Cut', controller.cutLayer, shortcut: 'Ctrl+X'),
                      item('Copy', controller.copyLayer, shortcut: 'Ctrl+C'),
                      item('Paste', controller.pasteLayer, shortcut: 'Ctrl+V'),
                      item('Clear Layer', controller.clearLayer),
                      item('Fill Layer…', () => showFillDialog(context, controller)),
                      item('Stroke Selection/Layer…', () => showStrokeDialog(context, controller)),
                      item('Free Transform', () => showTransformDialog(context, controller, title: 'Free Transform', scale: true, rotate: true, skew: true), shortcut: 'Ctrl+T'),
                      nest('Transform', [
                        item('Scale…', () => showTransformDialog(context, controller, title: 'Scale', scale: true)),
                        item('Rotate…', () => showTransformDialog(context, controller, title: 'Rotate', rotate: true)),
                        item('Skew…', () => showTransformDialog(context, controller, title: 'Skew', skew: true)),
                        item('Flip Horizontal', () => controller.transformActiveLayer(flipH: true)),
                        item('Flip Vertical', () => controller.transformActiveLayer(flipV: true)),
                        item('Rotate 90° CW', () => controller.transformActiveLayer(rotationDeg: 90)),
                        item('Rotate 90° CCW', () => controller.transformActiveLayer(rotationDeg: -90)),
                        item('Rotate 180°', () => controller.transformActiveLayer(rotationDeg: 180)),
                        item('Reset Transform', controller.resetTransform),
                      ]),
                      item('Preferences…', () => _prefs(context)),
                    ]),
                    tab('Image', [
                      item('Canvas Size…', () => showCanvasSizeDialog(context, controller)),
                      item('Image Size…', () => showImageSizeDialog(context, controller)),
                      item('Crop…', () => showCropDialog(context, controller)),
                      nest('Adjustments', [
                        item('Curves…', () => showAdjustmentDialog(context, controller, AdjustmentKind.curves)),
                        item('Levels…', () => showAdjustmentDialog(context, controller, AdjustmentKind.levels)),
                        item('Hue/Saturation…', () => showAdjustmentDialog(context, controller, AdjustmentKind.hueSat)),
                        item('Color Balance…', () => showAdjustmentDialog(context, controller, AdjustmentKind.colorBalance)),
                        item('Gradient Map…', () => showAdjustmentDialog(context, controller, AdjustmentKind.gradientMap)),
                        item('Clarify (Corel Photo X2)…', () => showAdjustmentDialog(context, controller, AdjustmentKind.clarify)),
                        item('Auto Tone', () => showAdjustmentDialog(context, controller, AdjustmentKind.autoTone)),
                      ]),
                      nest('Image Rotation', [
                        item('90° CW', () => controller.rotateCanvas(1)),
                        item('90° CCW', () => controller.rotateCanvas(3)),
                        item('180°', () => controller.rotateCanvas(2)),
                        item('Flip Horizontal', () => controller.flipCanvas(horizontal: true)),
                        item('Flip Vertical', () => controller.flipCanvas(horizontal: false)),
                      ]),
                    ]),
                    tab('Layer', [
                      nest('New', [
                        item('Layer…', controller.addLayer, shortcut: 'Ctrl+Shift+N'),
                        item('Text Layer…', () => controller.addTextLayer()),
                        item('Group…', controller.addGroup),
                      ]),
                      nest('Layer Style (Effects)', [
                        item('Blending Options…', () => showLayerStyleDialog(context, controller)),
                        item('Drop Shadow…', () => showLayerStyleDialog(context, controller, focus: LayerStyleKind.dropShadow)),
                        item('Inner Shadow…', () => showLayerStyleDialog(context, controller, focus: LayerStyleKind.innerShadow)),
                        item('Outer Glow…', () => showLayerStyleDialog(context, controller, focus: LayerStyleKind.outerGlow)),
                        item('Inner Glow…', () => showLayerStyleDialog(context, controller, focus: LayerStyleKind.innerGlow)),
                        item('Bevel & Emboss…', () => showLayerStyleDialog(context, controller, focus: LayerStyleKind.bevelEmboss)),
                        item('Texture…', () => showLayerStyleDialog(context, controller, focus: LayerStyleKind.texture)),
                        item('Gradient Overlay…', () => showLayerStyleDialog(context, controller, focus: LayerStyleKind.gradientOverlay)),
                        item('Color Overlay…', () => showLayerStyleDialog(context, controller, focus: LayerStyleKind.colorOverlay)),
                        item('Pattern Overlay…', () => showLayerStyleDialog(context, controller, focus: LayerStyleKind.patternOverlay)),
                        item('Stroke…', () => showLayerStyleDialog(context, controller, focus: LayerStyleKind.stroke)),
                      ]),
                      item('Duplicate Layer', controller.duplicateLayer),
                      item('Delete Layer', controller.deleteLayer),
                      item('Rename Layer…', () => showRenameLayerDialog(context, controller)),
                      item('Rasterize Layer / Text', controller.rasterizeLayer),
                      item('Create Clipping Mask', () => controller.setClippingMask(true)),
                      item('Release Clipping Mask', controller.releaseClippingMask),
                      item('Add Layer Mask', controller.addLayerMask),
                      item('Merge Down', controller.mergeDown),
                      item('Merge Visible', controller.mergeVisible),
                      item('Flatten Image', controller.flatten),
                    ]),
                    tab('Type', [
                      item('Horizontal Type', () => controller.setTool(KotaTool.text)),
                      item('Add Text Layer…', () => controller.addTextLayer()),
                      item('Rasterize Type', controller.rasterizeLayer),
                    ]),
                    tab('Select', [
                      item('Select All', controller.selectAll, shortcut: 'Ctrl+A'),
                      item('Deselect', controller.deselect, shortcut: 'Ctrl+D'),
                      item('Inverse Selection', controller.invertSelection),
                      item('Feather…', () => showFeatherDialog(context, controller)),
                    ]),
                    tab('Filter', [
                      nest('Blur', [
                        item('Blur', () => showFiltersDialog(context, controller, initial: FilterTab.blur)),
                        item('Gaussian Blur…', () => showFiltersDialog(context, controller, initial: FilterTab.gaussian)),
                        item('Liquid Blur…', () => showFiltersDialog(context, controller, initial: FilterTab.liquid)),
                        item('Field Blur…', () => showFiltersDialog(context, controller, initial: FilterTab.field)),
                        item('Motion Blur…', () => _quickBlur(context, BlurKind.motion)),
                        item('Radial Blur…', () => _quickBlur(context, BlurKind.radial)),
                        item('Surface Blur…', () => _quickBlur(context, BlurKind.surface)),
                      ]),
                      nest('Noise', [
                        item('Add Noise…', () => showFiltersDialog(context, controller, initial: FilterTab.noise)),
                        item('Despeckle…', () => showFiltersDialog(context, controller, initial: FilterTab.despeckle)),
                        item('Reduce Noise…', () => showFiltersDialog(context, controller, initial: FilterTab.noise)),
                      ]),
                      nest('Sharpen & Enhance', [
                        item('Clarify (Corel Photo X2)…', () => showFiltersDialog(context, controller, initial: FilterTab.clarify)),
                        item('Unsharp Mask…', () => _unsharp(context)),
                      ]),
                      item('Liquify…', () => showFiltersDialog(context, controller, initial: FilterTab.liquify)),
                      item('Face & Body Retouch…', () {
                        controller.setTool(KotaTool.retouch);
                        controller.setWorkspace(WorkspaceMode.photo);
                      }),
                      item('Filter Bank…', () => showFiltersDialog(context, controller)),
                    ]),
                    tab('3D', [
                      item('Show 3D Reference', () {
                        controller.show3d = !controller.show3d;
                        controller.touch();
                      }),
                      item('Toggle Perspective Rulers', () {
                        controller.showPerspective = !controller.showPerspective;
                        controller.touch();
                      }),
                    ]),
                    tab('View', [
                      item('Zoom In', controller.zoomIn, shortcut: 'Ctrl++'),
                      item('Zoom Out', controller.zoomOut, shortcut: 'Ctrl+-'),
                      item('Fit on Screen', controller.fitOnScreen),
                      item('Actual Pixels (100%)', controller.actualPixels),
                      item(controller.showGrid ? 'Hide Grid' : 'Toggle Grid', () {
                        controller.showGrid = !controller.showGrid;
                        controller.touch();
                      }),
                      item(controller.document.showPixelGrid ? 'Hide Pixel Grid' : 'Pixel Grid', controller.togglePixelGrid),
                      item(controller.document.snapToPixel ? 'Snap to Pixel: On' : 'Snap to Pixel', controller.toggleSnapToPixel),
                      nest('Pixel Scale', [
                        for (final cell in const <int>[1, 2, 4, 8, 16, 32, 64])
                          item('$cell×$cell', () => controller.setPixelScale(cell)),
                      ]),
                      item(controller.showRulers ? 'Hide Rulers' : 'Rulers', controller.toggleRulers, shortcut: 'Ctrl+R'),
                      item('Toggle Perspective Rulers', () {
                        controller.showPerspective = !controller.showPerspective;
                        controller.touch();
                      }),
                      item('Toggle Reference Window', () {
                        controller.showReference = !controller.showReference;
                        controller.touch();
                      }),
                      nest('Workspace Mode', [
                        item('Simple Mode', () => controller.setWorkspace(WorkspaceMode.simple)),
                        item('Studio Mode', () => controller.setWorkspace(WorkspaceMode.studio)),
                        item('Photo Mode', () => controller.setWorkspace(WorkspaceMode.photo)),
                      ]),
                    ]),
                    tab('Window', [
                      item('Layers', () {
                        controller.showLayersPanel = !controller.showLayersPanel;
                        controller.touch();
                      }),
                      item('Brushes', () {
                        controller.showBrushesPanel = !controller.showBrushesPanel;
                        controller.touch();
                      }),
                      item('Color', () {
                        controller.showColorPanel = !controller.showColorPanel;
                        controller.touch();
                      }),
                      item('Adjustments', () {
                        controller.showAdjustmentsPanel = !controller.showAdjustmentsPanel;
                        controller.touch();
                      }),
                      item('Animation Timeline', onToggleTimeline),
                      item('3D Reference', () {
                        controller.show3d = !controller.show3d;
                        controller.touch();
                      }),
                      item('Assets', () {
                        controller.showAssetsPanel = !controller.showAssetsPanel;
                        controller.touch();
                      }),
                      item('Reset Workspace', controller.resetWorkspace),
                    ]),
                    tab('Help', [
                      item('KotaPro Studio Help', () => _help(context)),
                      item('Keyboard Shortcuts', () => _help(context)),
                      item('Preferences…', () => _prefs(context)),
                      item('Theme: Dark Mode', () {
                        controller.prefs.theme = KotaThemeKind.dark;
                        controller.prefs.persist();
                      }),
                      item('Theme: Classic Light', () {
                        controller.prefs.theme = KotaThemeKind.light;
                        controller.prefs.persist();
                      }),
                      item('Reset Defaults', controller.prefs.resetDefaults),
                    ]),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ModeSwitcher(controller: controller),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _newFile(BuildContext context) async {
    final result = await showNewDocumentDialog(context, controller);
    if (result == null) return;
    controller.openNewDocumentTab(
      width: result.width,
      height: result.height,
      dpi: result.dpi,
      ppi: result.dpi,
      background: result.background,
      name: result.name,
      pixelScale: result.pixelScale,
    );
  }

  void _help(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('KotaPro Studio'),
        content: const Text(
          'Studio Mode follows a Photoshop-style workspace: menus, tool options, document tabs, a slim tool rail, and a stacked right dock. Double-click a layer thumbnail for Layer Style, double-click the layer name to rename, double-click Hand to fit, and double-click Zoom for 100%.',
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  void _prefs(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => PreferencesPanel(
        prefs: controller.prefs,
        onClose: () => Navigator.pop(context),
      ),
    );
  }

  Future<void> _quickBlur(BuildContext context, BlurKind kind) async {
    controller.beginFilterPreview();
    var amount = 6.0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(kind.name),
          content: Slider(
            value: amount,
            min: 1,
            max: 24,
            onChanged: (v) {
              setState(() => amount = v);
              controller.previewFilter((pixels) {
                Filters.blur(pixels, controller.document.width, controller.document.height, kind, amount: amount);
              });
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
          ],
        ),
      ),
    );
    if (ok == true) {
      controller.previewFilter((pixels) {
        Filters.blur(pixels, controller.document.width, controller.document.height, kind, amount: amount);
      });
      controller.commitFilterPreview();
    } else {
      controller.cancelFilterPreview();
    }
  }

  Future<void> _unsharp(BuildContext context) async {
    controller.beginFilterPreview();
    var amount = 0.8;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Unsharp Mask'),
          content: Slider(
            value: amount,
            min: 0.1,
            max: 2,
            onChanged: (v) {
              setState(() => amount = v);
              controller.previewFilter((pixels) {
                Filters.unsharpMask(
                  pixels,
                  controller.document.width,
                  controller.document.height,
                  amount: amount,
                );
              });
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
          ],
        ),
      ),
    );
    if (ok == true) {
      controller.commitFilterPreview();
    } else {
      controller.cancelFilterPreview();
    }
  }
}
