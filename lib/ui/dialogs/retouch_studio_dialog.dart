import 'package:material_ui/material_ui.dart';

import '../../engine/retouch.dart';
import '../../models/tools.dart';
import '../../state/editor_controller.dart';
import '../widgets/compact_controls.dart';

enum RetouchStudioMode { smooth, whiten, detail, matte, glow }

extension RetouchStudioModeLabel on RetouchStudioMode {
  String get label {
    switch (this) {
      case RetouchStudioMode.smooth:
        return 'Smooth Skin';
      case RetouchStudioMode.whiten:
        return 'Whiten & Brighten';
      case RetouchStudioMode.detail:
        return 'Detail Pop & Clarify';
      case RetouchStudioMode.matte:
        return 'Matte / De-Shine';
      case RetouchStudioMode.glow:
        return 'Glamour Glow / Relight';
    }
  }
}

Future<void> showRetouchStudioDialog(
  BuildContext context,
  EditorController controller, {
  RetouchStudioMode initial = RetouchStudioMode.smooth,
}) async {
  controller.beginFilterPreview();
  final applied = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => RetouchStudioDialog(controller: controller, initial: initial),
  );
  if (applied == true) {
    controller.commitFilterPreview();
  } else {
    controller.cancelFilterPreview();
  }
}

class RetouchStudioDialog extends StatefulWidget {
  const RetouchStudioDialog({super.key, required this.controller, required this.initial});

  final EditorController controller;
  final RetouchStudioMode initial;

  @override
  State<RetouchStudioDialog> createState() => _RetouchStudioDialogState();
}

class _RetouchStudioDialogState extends State<RetouchStudioDialog> {
  late RetouchStudioMode mode;
  double strength = 0.45;

  EditorController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    mode = widget.initial;
    WidgetsBinding.instance.addPostFrameCallback((_) => _preview());
  }

  void _preview() {
    c.previewFilter((pixels) {
      switch (mode) {
        case RetouchStudioMode.smooth:
          Retouch.smoothSkin(pixels, c.document.width, c.document.height, strength: strength);
          break;
        case RetouchStudioMode.whiten:
          Retouch.whitenBrighten(pixels, amount: strength);
          break;
        case RetouchStudioMode.detail:
          Retouch.detailPop(pixels, c.document.width, c.document.height, strength: 1 + strength * 9);
          break;
        case RetouchStudioMode.matte:
          Retouch.matteDeShine(pixels, amount: strength);
          break;
        case RetouchStudioMode.glow:
          Retouch.glamourGlow(pixels, c.document.width, c.document.height, amount: strength);
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Retouch Studio (Facetune)'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final item in RetouchStudioMode.values)
                  CompactToggleChip(
                    label: item.label,
                    selected: mode == item,
                    onSelected: (_) {
                      setState(() => mode = item);
                      _preview();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            CompactSliderRow(
              label: 'Strength',
              value: strength,
              min: 0.05,
              max: 1,
              onChanged: (v) {
                setState(() => strength = v);
                _preview();
              },
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context, false);
                    c.openRetouchMode(RetouchKind.heal);
                  },
                  child: const Text('Blemish / Heal Brush'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context, false);
                    c.openLiquifyReshape();
                  },
                  child: const Text('Reshape / Liquify'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
      ],
    );
  }
}
