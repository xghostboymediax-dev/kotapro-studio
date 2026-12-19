import 'package:material_ui/material_ui.dart';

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
            Text(
              'Doc: ${PpiMath.documentSummary(controller.document.width, controller.document.height, controller.document.ppi)} • RGB/8',
              style: TextStyle(fontSize: 11, color: PsChrome.muted(dark)),
            ),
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
