import 'package:material_ui/material_ui.dart';

import '../../core/aspect_ratio.dart';
import '../../core/pixel_scale.dart';
import '../../core/ppi.dart';
import '../../state/editor_controller.dart';
import 'ps_chrome.dart';

class PsStatusBar extends StatelessWidget {
  const PsStatusBar({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final zoom = controller.viewScale * 100;
    final zoomLabel = zoom == zoom.roundToDouble() ? '${zoom.round()}%' : '${zoom.toStringAsFixed(2)}%';
    return Material(
      color: PsChrome.bar(dark),
      child: Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: PsChrome.border(dark)))),
        child: Row(
          children: [
            InkWell(
              onTap: () => _editZoom(context),
              child: Text(zoomLabel, style: TextStyle(fontSize: 11, color: PsChrome.ink(dark))),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                'Doc: ${PpiMath.statusSummary(widthPx: controller.document.width, heightPx: controller.document.height, ppi: controller.document.ppi, aspect: AspectRatioMath.format(controller.document.width, controller.document.height), pixelScale: controller.document.pixelScale)} • RGB/8',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: PsChrome.muted(dark)),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              key: const Key('status-pixel-grid'),
              onTap: controller.togglePixelGrid,
              child: Text(
                controller.document.showPixelGrid || controller.document.pixelScale > 1 ? 'Grid On' : 'Grid',
                style: TextStyle(fontSize: 11, color: PsChrome.ink(dark)),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              key: const Key('status-snap-pixel'),
              onTap: controller.toggleSnapToPixel,
              child: Text(
                controller.document.snapToPixel ? 'Snap On' : 'Snap',
                style: TextStyle(fontSize: 11, color: PsChrome.ink(dark)),
              ),
            ),
            if (controller.document.pixelScale > 1) ...[
              const SizedBox(width: 8),
              Text(
                PixelScaleMath.label(controller.document.pixelScale),
                style: TextStyle(fontSize: 11, color: PsChrome.ink(dark)),
              ),
            ],
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${controller.tool.name}  ·  ${controller.status}',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: PsChrome.muted(dark)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editZoom(BuildContext context) async {
    final field = TextEditingController(text: (controller.viewScale * 100).toStringAsFixed(2));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Zoom'),
        content: TextField(
          controller: field,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(suffixText: '%'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
        ],
      ),
    );
    if (ok == true) {
      final value = double.tryParse(field.text.trim());
      if (value != null) controller.setZoomPercent(value);
    }
  }
}
