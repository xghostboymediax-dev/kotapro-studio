import 'package:material_ui/material_ui.dart';

import '../../engine/filters.dart';
import '../../io/image_codec.dart';
import '../../state/editor_controller.dart';

class NewDocumentResult {
  const NewDocumentResult({
    required this.width,
    required this.height,
    required this.dpi,
    required this.background,
    required this.name,
  });

  final int width;
  final int height;
  final int dpi;
  final int background;
  final String name;
}

Future<NewDocumentResult?> showNewDocumentDialog(BuildContext context, EditorController c) {
  return showDialog<NewDocumentResult>(
    context: context,
    builder: (context) => _NewDocumentDialog(controller: c),
  );
}

class _NewDocumentDialog extends StatefulWidget {
  const _NewDocumentDialog({required this.controller});
  final EditorController controller;

  @override
  State<_NewDocumentDialog> createState() => _NewDocumentDialogState();
}

class _NewDocumentDialogState extends State<_NewDocumentDialog> {
  late final TextEditingController name;
  late final TextEditingController width;
  late final TextEditingController height;
  late final TextEditingController dpi;
  int background = 0xFFF7F5EF;

  static const presets = <(String, int, int)>[
    ('HD 1920×1080', 1920, 1080),
    ('Square 2048', 2048, 2048),
    ('A4 300dpi', 2480, 3508),
    ('Comic 1600×2400', 1600, 2400),
    ('Lite 1280×800', 1280, 800),
  ];

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: 'Untitled');
    width = TextEditingController(text: '${widget.controller.document.width}');
    height = TextEditingController(text: '${widget.controller.document.height}');
    dpi = TextEditingController(text: '${widget.controller.document.dpi}');
  }

  @override
  void dispose() {
    name.dispose();
    width.dispose();
    height.dispose();
    dpi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Document'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: presets
                    .map(
                      (p) => ActionChip(
                        label: Text(p.$1),
                        onPressed: () {
                          width.text = '${p.$2}';
                          height.text = '${p.$3}';
                          setState(() {});
                        },
                      ),
                    )
                    .toList(),
              ),
              TextField(controller: width, decoration: const InputDecoration(labelText: 'Width'), keyboardType: TextInputType.number),
              TextField(controller: height, decoration: const InputDecoration(labelText: 'Height'), keyboardType: TextInputType.number),
              TextField(controller: dpi, decoration: const InputDecoration(labelText: 'DPI'), keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              const Text('Background'),
              Wrap(
                spacing: 8,
                children: [
                  _swatch(0xFFF7F5EF, 'Paper'),
                  _swatch(0xFFFFFFFF, 'White'),
                  _swatch(0xFF171719, 'Black'),
                  _swatch(0x00000000, 'Transparent'),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            Navigator.pop(
              context,
              NewDocumentResult(
                width: int.tryParse(width.text) ?? 1920,
                height: int.tryParse(height.text) ?? 1080,
                dpi: int.tryParse(dpi.text) ?? 72,
                background: background,
                name: name.text.trim().isEmpty ? 'Untitled' : name.text.trim(),
              ),
            );
          },
          child: const Text('Create'),
        ),
      ],
    );
  }

  Widget _swatch(int color, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: background == color,
      onSelected: (_) => setState(() => background = color),
    );
  }
}

Future<void> showCanvasSizeDialog(BuildContext context, EditorController c) async {
  final w = TextEditingController(text: '${c.document.width}');
  final h = TextEditingController(text: '${c.document.height}');
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Canvas Size'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Current ${c.document.width}×${c.document.height}'),
          TextField(controller: w, decoration: const InputDecoration(labelText: 'Width'), keyboardType: TextInputType.number),
          TextField(controller: h, decoration: const InputDecoration(labelText: 'Height'), keyboardType: TextInputType.number),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
      ],
    ),
  );
  if (ok == true) {
    c.resizeCanvas(int.tryParse(w.text) ?? c.document.width, int.tryParse(h.text) ?? c.document.height);
  }
}

Future<void> showImageSizeDialog(BuildContext context, EditorController c) async {
  final w = TextEditingController(text: '${c.document.width}');
  final h = TextEditingController(text: '${c.document.height}');
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Image Size'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Resample ${c.document.width}×${c.document.height}  ·  ${c.document.dpi} dpi'),
          TextField(controller: w, decoration: const InputDecoration(labelText: 'Width'), keyboardType: TextInputType.number),
          TextField(controller: h, decoration: const InputDecoration(labelText: 'Height'), keyboardType: TextInputType.number),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
      ],
    ),
  );
  if (ok == true) {
    c.resizeImage(int.tryParse(w.text) ?? c.document.width, int.tryParse(h.text) ?? c.document.height);
  }
}

Future<void> showDocumentInfoDialog(BuildContext context, EditorController c) {
  final doc = c.document;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Document Info'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Name: ${doc.name}'),
          Text('Size: ${doc.width}×${doc.height} px'),
          Text('DPI: ${doc.dpi}'),
          Text('Layers: ${doc.layers.length}'),
          Text('Active: ${doc.activeLayer.name}'),
        ],
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    ),
  );
}

Future<void> showExportDialog(BuildContext context, EditorController c) async {
  final choice = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Export As'),
      children: [
        SimpleDialogOption(onPressed: () => Navigator.pop(context, 'png'), child: const Text('PNG')),
        SimpleDialogOption(onPressed: () => Navigator.pop(context, 'jpg'), child: const Text('JPEG')),
        SimpleDialogOption(onPressed: () => Navigator.pop(context, 'webp'), child: const Text('WebP')),
        SimpleDialogOption(onPressed: () => Navigator.pop(context, 'psd'), child: const Text('PSD')),
        SimpleDialogOption(onPressed: () => Navigator.pop(context, 'gif'), child: const Text('GIF')),
        SimpleDialogOption(onPressed: () => Navigator.pop(context, 'tiff'), child: const Text('TIFF')),
      ],
    ),
  );
  switch (choice) {
    case 'png':
      await c.exportRaster(RasterExportFormat.png);
      break;
    case 'jpg':
      await c.exportRaster(RasterExportFormat.jpg);
      break;
    case 'webp':
      await c.exportRaster(RasterExportFormat.webp);
      break;
    case 'psd':
      await c.exportPsd();
      break;
    case 'gif':
      await c.exportRaster(RasterExportFormat.gif);
      break;
    case 'tiff':
      await c.exportRaster(RasterExportFormat.tiff);
      break;
  }
}

Future<void> showRenameLayerDialog(BuildContext context, EditorController c) async {
  final name = TextEditingController(text: c.document.activeLayer.name);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Rename Layer'),
      content: TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
      ],
    ),
  );
  if (ok == true) {
    c.renameLayer(name.text.trim().isEmpty ? c.document.activeLayer.name : name.text.trim());
  }
}

Future<void> showFillDialog(BuildContext context, EditorController c) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Fill Layer'),
      content: Text('Fill the active layer with the current foreground color?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Fill')),
      ],
    ),
  );
  if (ok == true) c.fillLayer();
}

Future<void> showStrokeDialog(BuildContext context, EditorController c) async {
  var size = 3.0;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Stroke Selection / Layer'),
        content: Row(
          children: [
            const Text('Size'),
            Expanded(
              child: Slider(value: size, min: 1, max: 24, onChanged: (v) => setState(() => size = v)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Stroke')),
        ],
      ),
    ),
  );
  if (ok == true) c.strokeLayer(size: size.round());
}

Future<void> showFeatherDialog(BuildContext context, EditorController c) async {
  var radius = 4.0;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Feather Selection'),
        content: Slider(value: radius, min: 1, max: 24, onChanged: (v) => setState(() => radius = v)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
        ],
      ),
    ),
  );
  if (ok == true) c.featherSelection(radius: radius.round());
}

Future<void> showTransformDialog(
  BuildContext context,
  EditorController c, {
  required String title,
  bool scale = false,
  bool rotate = false,
  bool skew = false,
}) async {
  var scaleX = 1.0;
  var scaleY = 1.0;
  var rotation = 0.0;
  var skewX = 0.0;
  var skewY = 0.0;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (scale) ...[
                _slider('Scale X', scaleX, 0.1, 3, (v) => setState(() => scaleX = v)),
                _slider('Scale Y', scaleY, 0.1, 3, (v) => setState(() => scaleY = v)),
              ],
              if (rotate) _slider('Rotate', rotation, -180, 180, (v) => setState(() => rotation = v)),
              if (skew) ...[
                _slider('Skew X', skewX, -1, 1, (v) => setState(() => skewX = v)),
                _slider('Skew Y', skewY, -1, 1, (v) => setState(() => skewY = v)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
        ],
      ),
    ),
  );
  if (ok == true) {
    c.transformActiveLayer(scaleX: scaleX, scaleY: scaleY, rotationDeg: rotation, skewX: skewX, skewY: skewY);
  }
}

Widget _slider(String label, double value, double min, double max, ValueChanged<double> set) {
  return Row(
    children: [
      SizedBox(width: 72, child: Text(label)),
      Expanded(child: Slider(value: value, min: min, max: max, onChanged: set)),
    ],
  );
}

enum AdjustmentKind { curves, levels, hueSat, colorBalance, gradientMap, clarify, autoTone, brightnessContrast }

Future<void> showAdjustmentDialog(BuildContext context, EditorController c, AdjustmentKind kind) async {
  c.beginFilterPreview();
  var a = 0.0;
  var b = 1.0;
  var g = 1.0;
  final applied = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        void preview() {
          c.previewFilter((pixels) {
            switch (kind) {
              case AdjustmentKind.curves:
                Filters.levels(pixels, black: 0, white: 1, gamma: g);
                break;
              case AdjustmentKind.levels:
                Filters.levels(pixels, black: a, white: b, gamma: g);
                break;
              case AdjustmentKind.hueSat:
                Filters.hueSaturation(pixels, hue: a * 180, saturation: b - 1, lightness: g - 1);
                break;
              case AdjustmentKind.colorBalance:
                Filters.colorBalance(pixels, cyanRed: a, magentaGreen: b - 1, yellowBlue: g - 1);
                break;
              case AdjustmentKind.gradientMap:
                Filters.gradientMap(pixels, c.document.width, c.document.height, c.color, c.colorB);
                break;
              case AdjustmentKind.clarify:
                Filters.clarify(pixels, c.document.width, c.document.height, strength: (g * 10).clamp(1, 10));
                break;
              case AdjustmentKind.autoTone:
                Filters.autoTone(pixels);
                break;
              case AdjustmentKind.brightnessContrast:
                Filters.brightnessContrast(pixels, brightness: a, contrast: b - 1);
                break;
            }
          });
        }

        return AlertDialog(
          title: Text(_adjustmentTitle(kind)),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (kind == AdjustmentKind.levels || kind == AdjustmentKind.hueSat || kind == AdjustmentKind.colorBalance || kind == AdjustmentKind.brightnessContrast)
                  _slider(kind == AdjustmentKind.levels ? 'Black' : (kind == AdjustmentKind.brightnessContrast ? 'Brightness' : 'A'), a, kind == AdjustmentKind.colorBalance || kind == AdjustmentKind.brightnessContrast ? -1 : 0, 1, (v) {
                    setState(() => a = v);
                    preview();
                  }),
                if (kind != AdjustmentKind.autoTone && kind != AdjustmentKind.gradientMap)
                  _slider(kind == AdjustmentKind.levels ? 'White' : 'B', b, 0, kind == AdjustmentKind.hueSat || kind == AdjustmentKind.brightnessContrast ? 2 : 1, (v) {
                    setState(() => b = v);
                    preview();
                  }),
                if (kind != AdjustmentKind.autoTone && kind != AdjustmentKind.gradientMap && kind != AdjustmentKind.brightnessContrast)
                  _slider(kind == AdjustmentKind.clarify ? 'Strength' : 'Gamma', g, kind == AdjustmentKind.curves ? 0.2 : 0, kind == AdjustmentKind.curves ? 3 : 1, (v) {
                    setState(() => g = v);
                    preview();
                  }),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
          ],
        );
      },
    ),
  );
  if (applied == true) {
    c.commitFilterPreview();
  } else {
    c.cancelFilterPreview();
  }
}

String _adjustmentTitle(AdjustmentKind kind) {
  switch (kind) {
    case AdjustmentKind.curves:
      return 'Curves';
    case AdjustmentKind.levels:
      return 'Levels';
    case AdjustmentKind.hueSat:
      return 'Hue/Saturation';
    case AdjustmentKind.colorBalance:
      return 'Color Balance';
    case AdjustmentKind.gradientMap:
      return 'Gradient Map';
    case AdjustmentKind.clarify:
      return 'Clarify (Corel Photo X2)';
    case AdjustmentKind.autoTone:
      return 'Auto Tone';
    case AdjustmentKind.brightnessContrast:
      return 'Brightness/Contrast';
  }
}

Future<void> showExpandContractDialog(BuildContext context, EditorController c, {required bool expand}) async {
  var radius = 2.0;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(expand ? 'Expand Selection' : 'Contract Selection'),
        content: Slider(value: radius, min: 1, max: 24, onChanged: (v) => setState(() => radius = v)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
        ],
      ),
    ),
  );
  if (ok == true) {
    if (expand) {
      c.expandSelection(radius: radius.round());
    } else {
      c.contractSelection(radius: radius.round());
    }
  }
}
