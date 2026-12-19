import 'package:material_ui/material_ui.dart';

import '../../models/tools.dart';
import '../../state/editor_controller.dart';
import '../dialogs/color_picker_dialog.dart';
import 'ps_chrome.dart';

class PsOptionsBar extends StatelessWidget {
  const PsOptionsBar({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: PsChrome.panel(dark),
      child: Container(
        height: 32,
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: PsChrome.border(dark)))),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            Icon(_iconFor(controller.tool), size: 16, color: PsChrome.ink(dark)),
            const SizedBox(width: 6),
            Text(_labelFor(controller.tool), style: TextStyle(fontSize: 11, color: PsChrome.ink(dark), fontWeight: FontWeight.w600)),
            const SizedBox(width: 10),
            Expanded(child: _controls(context, dark)),
          ],
        ),
      ),
    );
  }

  Widget _controls(BuildContext context, bool dark) {
    final c = controller;
    switch (c.tool) {
      case KotaTool.move:
        return Row(
          children: [
            _check('Auto-Select', c.autoSelectLayer, (v) {
              c.autoSelectLayer = v;
              c.touch();
            }),
            _check('Show Transform Controls', c.showTransformControls, (v) {
              c.showTransformControls = v;
              c.touch();
            }),
            _icon(Icons.align_horizontal_left, 'Align left', () => c.alignActiveLayer('left')),
            _icon(Icons.align_horizontal_center, 'Align center', () => c.alignActiveLayer('hcenter')),
            _icon(Icons.align_horizontal_right, 'Align right', () => c.alignActiveLayer('right')),
            _icon(Icons.align_vertical_top, 'Align top', () => c.alignActiveLayer('top')),
            _icon(Icons.align_vertical_center, 'Align middle', () => c.alignActiveLayer('vcenter')),
            _icon(Icons.align_vertical_bottom, 'Align bottom', () => c.alignActiveLayer('bottom')),
          ],
        );
      case KotaTool.brush:
      case KotaTool.pencil:
      case KotaTool.airbrush:
      case KotaTool.eraser:
      case KotaTool.smudge:
      case KotaTool.blur:
      case KotaTool.sharpen:
      case KotaTool.dodge:
      case KotaTool.burn:
      case KotaTool.sponge:
      case KotaTool.retouch:
      case KotaTool.liquify:
        return ListView(
          scrollDirection: Axis.horizontal,
          children: [
            _chip('${c.brush.size.round()} px'),
            _miniSlider('Size', c.brush.size, 1, 128, (v) {
              c.brush.size = v;
              c.touch();
            }),
            _miniSlider('Hardness', c.brush.hardness, 0, 1, (v) {
              c.brush.hardness = v;
              c.touch();
            }),
            _miniSlider('Opacity', c.brush.opacity, 0, 1, (v) {
              c.brush.opacity = v;
              c.touch();
            }),
            _miniSlider('Flow', c.brush.flow, 0, 1, (v) {
              c.brush.flow = v;
              c.touch();
            }),
            _miniSlider('Smoothing', c.brush.stabilizer, 0, 1, (v) {
              c.brush.stabilizer = v;
              c.touch();
            }),
          ],
        );
      case KotaTool.selectRect:
      case KotaTool.selectEllipse:
      case KotaTool.selectLasso:
      case KotaTool.magicWand:
        return Row(
          children: [
            _chip('New'),
            const SizedBox(width: 8),
            SizedBox(
              width: 160,
              child: _miniSlider('Feather', c.selectionFeather, 0, 64, (v) {
                c.selectionFeather = v;
                c.touch();
              }),
            ),
            if (c.tool == KotaTool.magicWand)
              SizedBox(
                width: 160,
                child: _miniSlider('Tolerance', c.fillTolerance, 0, 128, (v) {
                  c.fillTolerance = v;
                  c.touch();
                }),
              ),
          ],
        );
      case KotaTool.text:
        return Row(
          children: [
            SizedBox(
              width: 88,
              child: Text('${c.textSize.round()} pt', style: const TextStyle(fontSize: 11)),
            ),
            SizedBox(
              width: 140,
              child: _miniSlider('Size', c.textSize, 8, 144, (v) {
                c.textSize = v;
                c.touch();
              }),
            ),
            _icon(Icons.format_align_left, 'Align left', () {
              c.textAlign = 'left';
              c.touch();
            }),
            _icon(Icons.format_align_center, 'Align center', () {
              c.textAlign = 'center';
              c.touch();
            }),
            _icon(Icons.format_align_right, 'Align right', () {
              c.textAlign = 'right';
              c.touch();
            }),
            GestureDetector(
              onTap: () async {
                final next = await showColorPickerDialog(context, initial: c.color, title: 'Text Color');
                if (next != null) c.setForeground(next);
              },
              child: Container(width: 18, height: 18, color: Color(c.color)),
            ),
          ],
        );
      case KotaTool.smartShape:
      case KotaTool.vector:
        return Row(
          children: [
            const Text('Fill', style: TextStyle(fontSize: 11)),
            const SizedBox(width: 6),
            Container(width: 18, height: 18, color: Color(c.color)),
            const SizedBox(width: 10),
            const Text('Stroke', style: TextStyle(fontSize: 11)),
            const SizedBox(width: 6),
            Container(width: 18, height: 18, decoration: BoxDecoration(border: Border.all(color: Color(c.backgroundColor)), color: Color(c.backgroundColor))),
            const SizedBox(width: 10),
            SizedBox(
              width: 140,
              child: _miniSlider('Weight', c.brush.size / 4, 1, 32, (v) {
                c.brush.size = v * 4;
                c.touch();
              }),
            ),
          ],
        );
      case KotaTool.gradient:
        return Row(
          children: [
            Container(width: 18, height: 18, color: Color(c.color)),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.arrow_forward, size: 12)),
            Container(width: 18, height: 18, color: Color(c.backgroundColor)),
            const SizedBox(width: 10),
            _chip(c.gradientKind.name),
          ],
        );
      case KotaTool.crop:
        return Row(
          children: [
            TextButton(
              onPressed: c.applyCrop,
              child: const Text('Apply Crop', style: TextStyle(fontSize: 11)),
            ),
            TextButton(
              onPressed: c.cancelCrop,
              child: const Text('Cancel', style: TextStyle(fontSize: 11)),
            ),
            Text(
              c.cropLock.locked ? 'Locked ${c.cropLock.label}' : 'Free',
              style: const TextStyle(fontSize: 11),
            ),
          ],
        );
      case KotaTool.hand:
        return Row(
          children: [
            TextButton(onPressed: c.fitOnScreen, child: const Text('Fit Screen', style: TextStyle(fontSize: 11))),
            TextButton(onPressed: c.actualPixels, child: const Text('100%', style: TextStyle(fontSize: 11))),
          ],
        );
      case KotaTool.zoom:
        return Row(
          children: [
            _icon(Icons.zoom_in, 'Zoom in', c.zoomIn),
            _icon(Icons.zoom_out, 'Zoom out', c.zoomOut),
            TextButton(onPressed: c.actualPixels, child: const Text('100%', style: TextStyle(fontSize: 11))),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _check(String label, bool value, ValueChanged<bool> onChanged) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 22,
          height: 22,
          child: Checkbox(
            value: value,
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (v) => onChanged(v ?? false),
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 11)),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _miniSlider(String label, double value, double min, double max, ValueChanged<double> onChanged) {
    return SizedBox(
      width: 148,
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontSize: 10)),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 2,
                overlayShape: SliderComponentShape.noOverlay,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              ),
              child: Slider(value: value.clamp(min, max), min: min, max: max, onChanged: onChanged),
            ),
          ),
        ],
      ),
    );
  }

  Widget _icon(IconData icon, String tooltip, VoidCallback onPressed) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 24, height: 24),
      onPressed: onPressed,
      icon: Icon(icon, size: 14),
    );
  }

  Widget _chip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(border: Border.all(color: const Color(0xFF1E1E1E)), borderRadius: BorderRadius.circular(3)),
      child: Text(label, style: const TextStyle(fontSize: 11)),
    );
  }

  IconData _iconFor(KotaTool tool) {
    switch (tool) {
      case KotaTool.move:
        return Icons.open_with;
      case KotaTool.brush:
        return Icons.brush;
      case KotaTool.pencil:
        return Icons.edit;
      case KotaTool.airbrush:
        return Icons.blur_circular;
      case KotaTool.eraser:
        return Icons.auto_fix_off;
      case KotaTool.text:
        return Icons.title;
      case KotaTool.hand:
        return Icons.pan_tool_alt;
      case KotaTool.zoom:
        return Icons.search;
      case KotaTool.selectRect:
      case KotaTool.selectEllipse:
      case KotaTool.selectLasso:
      case KotaTool.magicWand:
        return Icons.crop_square;
      case KotaTool.crop:
        return Icons.crop;
      default:
        return Icons.tune;
    }
  }

  String _labelFor(KotaTool tool) {
    switch (tool) {
      case KotaTool.brush:
        return 'Brush';
      case KotaTool.pencil:
        return 'Pencil';
      case KotaTool.airbrush:
        return 'Airbrush';
      case KotaTool.eraser:
        return 'Eraser';
      case KotaTool.move:
        return 'Move';
      case KotaTool.crop:
        return 'Crop';
      case KotaTool.selectRect:
        return 'Marquee';
      case KotaTool.selectEllipse:
        return 'Elliptical Marquee';
      case KotaTool.selectLasso:
        return 'Lasso';
      case KotaTool.magicWand:
        return 'Magic Wand';
      case KotaTool.text:
        return 'Type';
      case KotaTool.smartShape:
      case KotaTool.vector:
        return 'Shape';
      case KotaTool.hand:
        return 'Hand';
      case KotaTool.zoom:
        return 'Zoom';
      case KotaTool.gradient:
        return 'Gradient';
      case KotaTool.retouch:
        return 'Retouch';
      default:
        return tool.name;
    }
  }
}
