import 'package:material_ui/material_ui.dart';

import '../../core/aspect_ratio.dart';
import '../../core/pixel_scale.dart';
import '../../core/ppi.dart';
import '../../engine/filters.dart';
import '../../io/image_codec.dart';
import '../../models/tools.dart';
import '../../state/editor_controller.dart';
import '../widgets/size_lock_controls.dart';

class NewDocumentResult {
  const NewDocumentResult({
    required this.width,
    required this.height,
    required this.dpi,
    required this.background,
    required this.name,
    this.pixelScale = 1,
  });

  final int width;
  final int height;
  final int dpi;
  final int background;
  final String name;
  final int pixelScale;
}

Widget _ppiChips(int ppi, ValueChanged<int> onPick) {
  return Wrap(
    spacing: 6,
    children: [
      for (final preset in PpiMath.presets)
        ChoiceChip(
          label: Text('$preset PPI'),
          selected: ppi == preset,
          onSelected: (_) => onPick(preset),
        ),
    ],
  );
}

Widget _unitDropdown(MeasureUnit unit, ValueChanged<MeasureUnit> onChanged) {
  return DropdownButton<MeasureUnit>(
    value: unit,
    isDense: true,
    items: [
      for (final item in MeasureUnit.values)
        DropdownMenuItem(value: item, child: Text(item.shortLabel)),
    ],
    onChanged: (next) {
      if (next != null) onChanged(next);
    },
  );
}

String _measureSummary(int widthPx, int heightPx, int ppi, {int layers = 1}) {
  return 'Pixel Dimensions: $widthPx × $heightPx px\n'
      'Print Size: ${PpiMath.formatPhysical(widthPx, heightPx, ppi)} @ $ppi PPI\n'
      'Uncompressed: ${PpiMath.formatBytes(PpiMath.uncompressedBytes(widthPx, heightPx, layers: layers))}';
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

class _NewDocumentDialogState extends State<_NewDocumentDialog> with SizeLockDialogMixin {
  late final TextEditingController name;
  late final TextEditingController width;
  late final TextEditingController height;
  late final TextEditingController ppiField;
  int background = 0xFFF7F5EF;
  MeasureUnit unit = MeasureUnit.px;
  int ppi = PpiMath.defaultPpi;
  int pixelScale = PixelScaleMath.defaultScale;

  static const presets = <(String, int, int, int)>[
    ('HD 1920×1080', 1920, 1080, 72),
    ('Square 2048', 2048, 2048, 72),
    ('A4 300 PPI', 2480, 3508, 300),
    ('Comic 1600×2400', 1600, 2400, 72),
    ('Lite 1280×800', 1280, 800, 72),
    ('Story 1080×1920', 1080, 1920, 72),
    ('Square 1080', 1080, 1080, 72),
    ('Photo 3000×2000', 3000, 2000, 300),
  ];

  int get widthPx => PpiMath.toPixels(double.tryParse(width.text) ?? 0, unit, ppi);
  int get heightPx => PpiMath.toPixels(double.tryParse(height.text) ?? 0, unit, ppi);

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: 'Untitled');
    ppi = widget.controller.document.ppi;
    width = TextEditingController(text: '${widget.controller.document.width}');
    height = TextEditingController(text: '${widget.controller.document.height}');
    ppiField = TextEditingController(text: '$ppi');
  }

  @override
  void dispose() {
    name.dispose();
    width.dispose();
    height.dispose();
    ppiField.dispose();
    super.dispose();
  }

  void _setUnit(MeasureUnit next) {
    final w = widthPx;
    final h = heightPx;
    unit = next;
    width.text = PpiMath.fromPixels(w, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    height.text = PpiMath.fromPixels(h, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    setState(() {});
  }

  void _setPpi(int next) {
    ppi = PpiMath.clampPpi(next);
    ppiField.text = '$ppi';
    setState(() {});
  }

  void _writePixels(int w, int h) {
    width.text = PpiMath.fromPixels(w, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    height.text = PpiMath.fromPixels(h, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
  }

  void _onWidth(String _) {
    if (aspectLocked) {
      final fitted = AspectRatioMath.applyWidth(width: widthPx, lock: aspectLock);
      height.text = PpiMath.fromPixels(fitted.height, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    }
    setState(() {});
  }

  void _onHeight(String _) {
    if (aspectLocked) {
      final fitted = AspectRatioMath.applyHeight(height: heightPx, lock: aspectLock);
      width.text = PpiMath.fromPixels(fitted.width, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Document'),
      content: SizedBox(
        width: 520,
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
                children: [
                  ...presets.map(
                    (p) => ActionChip(
                      label: Text(p.$1),
                      onPressed: () {
                        unit = MeasureUnit.px;
                        width.text = '${p.$2}';
                        height.text = '${p.$3}';
                        _setPpi(p.$4);
                      },
                    ),
                  ),
                  for (final side in PixelScaleMath.squareCanvasPresets)
                    ActionChip(
                      key: Key('square-preset-$side'),
                      label: Text('$side×$side'),
                      onPressed: () {
                        unit = MeasureUnit.px;
                        pixelScale = 1;
                        width.text = '$side';
                        height.text = '$side';
                        setState(() {});
                      },
                    ),
                ],
              ),
              Row(
                children: [
                  Expanded(child: TextField(controller: width, decoration: const InputDecoration(labelText: 'Width'), keyboardType: TextInputType.number, onChanged: _onWidth)),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: height, decoration: const InputDecoration(labelText: 'Height'), keyboardType: TextInputType.number, onChanged: _onHeight)),
                  const SizedBox(width: 8),
                  _unitDropdown(unit, _setUnit),
                ],
              ),
              const SizedBox(height: 8),
              SizeLockControls(
                locked: aspectLocked,
                squareLock: squareLock,
                lock: aspectLock,
                customWidth: customRatioW,
                customHeight: customRatioH,
                readout: aspectLocked ? 'Locked ${aspectLock.label} · ${aspectReadout(widthPx, heightPx)}' : 'Free · ${aspectReadout(widthPx, heightPx)}',
                onLocked: (value) => setState(() {
                  if (value) {
                    lockCurrent(widthPx, heightPx);
                  } else {
                    unlockAspect();
                  }
                }),
                onSquareLock: (value) => setState(() {
                  applySquareLock(value, widthPx: widthPx, heightPx: heightPx, write: _writePixels);
                }),
                onSwap: () => setState(() {
                  final swapped = swapSize(widthPx, heightPx);
                  _writePixels(swapped.width, swapped.height);
                }),
                onPreset: (preset) => setState(() {
                  applyPreset(preset, widthPx: widthPx, heightPx: heightPx, write: _writePixels);
                }),
                onCustom: (w, h) => setState(() {
                  customRatioW = w;
                  customRatioH = h;
                  applyPreset(AspectRatioMath.presets.last, widthPx: widthPx, heightPx: heightPx, write: _writePixels);
                }),
                showPixelScale: true,
                pixelScale: pixelScale,
                onPixelScale: (value) => setState(() => pixelScale = value),
              ),
              TextField(
                controller: ppiField,
                decoration: const InputDecoration(labelText: 'Resolution (Pixels/Inch)'),
                keyboardType: TextInputType.number,
                onChanged: (v) => _setPpi(int.tryParse(v) ?? ppi),
              ),
              const SizedBox(height: 6),
              _ppiChips(ppi, _setPpi),
              const SizedBox(height: 8),
              Text(
                '${_measureSummary(widthPx, heightPx, ppi)}\nAspect: ${AspectRatioMath.format(widthPx, heightPx)} · Pixel Scale ${PixelScaleMath.label(pixelScale)}',
                style: const TextStyle(fontSize: 12),
              ),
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
                width: widthPx,
                height: heightPx,
                dpi: ppi,
                background: background,
                name: name.text.trim().isEmpty ? 'Untitled' : name.text.trim(),
                pixelScale: pixelScale,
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
  final result = await showDialog<({int width, int height})>(
    context: context,
    builder: (context) => _CanvasSizeDialog(controller: c),
  );
  if (result != null) {
    c.resizeCanvas(result.width, result.height);
  }
}

class _CanvasSizeDialog extends StatefulWidget {
  const _CanvasSizeDialog({required this.controller});
  final EditorController controller;

  @override
  State<_CanvasSizeDialog> createState() => _CanvasSizeDialogState();
}

class _CanvasSizeDialogState extends State<_CanvasSizeDialog> with SizeLockDialogMixin {
  late final TextEditingController width;
  late final TextEditingController height;
  MeasureUnit unit = MeasureUnit.px;

  int get ppi => widget.controller.document.ppi;
  int get widthPx => PpiMath.toPixels(double.tryParse(width.text) ?? 0, unit, ppi);
  int get heightPx => PpiMath.toPixels(double.tryParse(height.text) ?? 0, unit, ppi);

  @override
  void initState() {
    super.initState();
    width = TextEditingController(text: '${widget.controller.document.width}');
    height = TextEditingController(text: '${widget.controller.document.height}');
  }

  @override
  void dispose() {
    width.dispose();
    height.dispose();
    super.dispose();
  }

  void _setUnit(MeasureUnit next) {
    final w = widthPx;
    final h = heightPx;
    unit = next;
    width.text = PpiMath.fromPixels(w, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    height.text = PpiMath.fromPixels(h, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    setState(() {});
  }

  void _writePixels(int w, int h) {
    width.text = PpiMath.fromPixels(w, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    height.text = PpiMath.fromPixels(h, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
  }

  void _onWidth(String _) {
    if (aspectLocked) {
      final fitted = AspectRatioMath.applyWidth(width: widthPx, lock: aspectLock);
      height.text = PpiMath.fromPixels(fitted.height, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    }
    setState(() {});
  }

  void _onHeight(String _) {
    if (aspectLocked) {
      final fitted = AspectRatioMath.applyHeight(height: heightPx, lock: aspectLock);
      width.text = PpiMath.fromPixels(fitted.width, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Canvas Size'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Current ${PpiMath.documentSummary(widget.controller.document.width, widget.controller.document.height, ppi)}'),
              Row(
                children: [
                  Expanded(child: TextField(controller: width, decoration: const InputDecoration(labelText: 'Width'), keyboardType: TextInputType.number, onChanged: _onWidth)),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: height, decoration: const InputDecoration(labelText: 'Height'), keyboardType: TextInputType.number, onChanged: _onHeight)),
                  const SizedBox(width: 8),
                  _unitDropdown(unit, _setUnit),
                ],
              ),
              const SizedBox(height: 8),
              SizeLockControls(
                locked: aspectLocked,
                squareLock: squareLock,
                lock: aspectLock,
                customWidth: customRatioW,
                customHeight: customRatioH,
                readout: aspectLocked ? 'Locked ${aspectLock.label} · ${aspectReadout(widthPx, heightPx)}' : 'Free · ${aspectReadout(widthPx, heightPx)}',
                onLocked: (value) => setState(() {
                  if (value) {
                    lockCurrent(widthPx, heightPx);
                  } else {
                    unlockAspect();
                  }
                }),
                onSquareLock: (value) => setState(() {
                  applySquareLock(value, widthPx: widthPx, heightPx: heightPx, write: _writePixels);
                }),
                onSwap: () => setState(() {
                  final swapped = swapSize(widthPx, heightPx);
                  _writePixels(swapped.width, swapped.height);
                }),
                onPreset: (preset) => setState(() {
                  applyPreset(preset, widthPx: widthPx, heightPx: heightPx, write: _writePixels);
                }),
                onCustom: (w, h) => setState(() {
                  customRatioW = w;
                  customRatioH = h;
                  applyPreset(AspectRatioMath.presets.last, widthPx: widthPx, heightPx: heightPx, write: _writePixels);
                }),
              ),
              const SizedBox(height: 8),
              Text(_measureSummary(widthPx, heightPx, ppi, layers: widget.controller.document.layers.length), style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(context, (width: widthPx, height: heightPx)),
          child: const Text('OK'),
        ),
      ],
    );
  }
}

Future<void> showCropDialog(BuildContext context, EditorController c) async {
  c.setTool(KotaTool.crop);
  c.beginCropSession();
  final result = await showDialog<({int left, int top, int width, int height})>(
    context: context,
    builder: (context) => _CropDialog(controller: c),
  );
  if (result != null) {
    c.cropRect = Rect.fromLTWH(
      result.left.toDouble(),
      result.top.toDouble(),
      result.width.toDouble(),
      result.height.toDouble(),
    );
    c.applyCrop();
  }
}

class _CropDialog extends StatefulWidget {
  const _CropDialog({required this.controller});
  final EditorController controller;

  @override
  State<_CropDialog> createState() => _CropDialogState();
}

class _CropDialogState extends State<_CropDialog> with SizeLockDialogMixin {
  late final TextEditingController width;
  late final TextEditingController height;
  MeasureUnit unit = MeasureUnit.px;

  int get ppi => widget.controller.document.ppi;
  int get widthPx => PpiMath.toPixels(double.tryParse(width.text) ?? 0, unit, ppi);
  int get heightPx => PpiMath.toPixels(double.tryParse(height.text) ?? 0, unit, ppi);

  @override
  void initState() {
    super.initState();
    final doc = widget.controller.document;
    final rect = widget.controller.cropRect;
    width = TextEditingController(text: '${(rect?.width ?? doc.width).round()}');
    height = TextEditingController(text: '${(rect?.height ?? doc.height).round()}');
    if (widget.controller.cropLock.locked) {
      aspectLocked = true;
      aspectLock = widget.controller.cropLock;
      squareLock = aspectLock.isSquare;
    }
  }

  @override
  void dispose() {
    width.dispose();
    height.dispose();
    super.dispose();
  }

  void _writePixels(int w, int h) {
    width.text = PpiMath.fromPixels(w, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    height.text = PpiMath.fromPixels(h, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
  }

  void _setUnit(MeasureUnit next) {
    final w = widthPx;
    final h = heightPx;
    unit = next;
    _writePixels(w, h);
    setState(() {});
  }

  void _onWidth(String _) {
    if (aspectLocked) {
      final fitted = AspectRatioMath.applyWidth(width: widthPx, lock: aspectLock);
      height.text = PpiMath.fromPixels(fitted.height, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    }
    setState(() {});
  }

  void _onHeight(String _) {
    if (aspectLocked) {
      final fitted = AspectRatioMath.applyHeight(height: heightPx, lock: aspectLock);
      width.text = PpiMath.fromPixels(fitted.width, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.controller.document;
    return AlertDialog(
      title: const Text('Crop'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Current ${PpiMath.documentSummary(doc.width, doc.height, ppi)}'),
              Row(
                children: [
                  Expanded(child: TextField(controller: width, decoration: const InputDecoration(labelText: 'Width'), keyboardType: TextInputType.number, onChanged: _onWidth)),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: height, decoration: const InputDecoration(labelText: 'Height'), keyboardType: TextInputType.number, onChanged: _onHeight)),
                  const SizedBox(width: 8),
                  _unitDropdown(unit, _setUnit),
                ],
              ),
              const SizedBox(height: 8),
              SizeLockControls(
                locked: aspectLocked,
                squareLock: squareLock,
                lock: aspectLock,
                customWidth: customRatioW,
                customHeight: customRatioH,
                readout: aspectLocked ? 'Locked ${aspectLock.label} · ${aspectReadout(widthPx, heightPx)}' : 'Free · ${aspectReadout(widthPx, heightPx)}',
                onLocked: (value) => setState(() {
                  if (value) {
                    lockCurrent(widthPx, heightPx);
                  } else {
                    unlockAspect();
                  }
                }),
                onSquareLock: (value) => setState(() {
                  applySquareLock(value, widthPx: widthPx, heightPx: heightPx, write: _writePixels);
                }),
                onSwap: () => setState(() {
                  final swapped = swapSize(widthPx, heightPx);
                  _writePixels(swapped.width, swapped.height);
                }),
                onPreset: (preset) => setState(() {
                  applyPreset(preset, widthPx: widthPx, heightPx: heightPx, write: _writePixels);
                  widget.controller.setCropLock(aspectLock);
                }),
                onCustom: (w, h) => setState(() {
                  customRatioW = w;
                  customRatioH = h;
                  applyPreset(AspectRatioMath.presets.last, widthPx: widthPx, heightPx: heightPx, write: _writePixels);
                  widget.controller.setCropLock(aspectLock);
                }),
              ),
              const SizedBox(height: 8),
              Text(
                '${_measureSummary(widthPx, heightPx, ppi, layers: doc.layers.length)}\nCrop keeps PPI $ppi and ${unit.shortLabel} readouts.',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final fitted = AspectRatioMath.fitLocked(
              width: widthPx.clamp(16, doc.width),
              height: heightPx.clamp(16, doc.height),
              lock: aspectLocked ? aspectLock : const AspectRatioLock.free(),
              min: 16,
              max: doc.width > doc.height ? doc.width : doc.height,
            );
            final left = ((doc.width - fitted.width) / 2).round().clamp(0, doc.width - 16);
            final top = ((doc.height - fitted.height) / 2).round().clamp(0, doc.height - 16);
            widget.controller.setCropLock(aspectLocked ? aspectLock : const AspectRatioLock.free());
            Navigator.pop(context, (left: left, top: top, width: fitted.width.clamp(16, doc.width), height: fitted.height.clamp(16, doc.height)));
          },
          child: const Text('Crop'),
        ),
      ],
    );
  }
}

Future<void> showImageSizeDialog(BuildContext context, EditorController c) async {
  final result = await showDialog<({int width, int height, int ppi})>(
    context: context,
    builder: (context) => _ImageSizeDialog(controller: c),
  );
  if (result != null) {
    c.resizeImage(result.width, result.height, ppi: result.ppi);
  }
}

class _ImageSizeDialog extends StatefulWidget {
  const _ImageSizeDialog({required this.controller});
  final EditorController controller;

  @override
  State<_ImageSizeDialog> createState() => _ImageSizeDialogState();
}

class _ImageSizeDialogState extends State<_ImageSizeDialog> with SizeLockDialogMixin {
  late final TextEditingController width;
  late final TextEditingController height;
  late final TextEditingController ppiField;
  MeasureUnit unit = MeasureUnit.px;
  bool resample = true;
  late int ppi;

  int get widthPx => PpiMath.toPixels(double.tryParse(width.text) ?? 0, unit, ppi);
  int get heightPx => PpiMath.toPixels(double.tryParse(height.text) ?? 0, unit, ppi);

  @override
  void initState() {
    super.initState();
    final doc = widget.controller.document;
    ppi = doc.ppi;
    lockCurrent(doc.width, doc.height);
    width = TextEditingController(text: '${doc.width}');
    height = TextEditingController(text: '${doc.height}');
    ppiField = TextEditingController(text: '$ppi');
  }

  @override
  void dispose() {
    width.dispose();
    height.dispose();
    ppiField.dispose();
    super.dispose();
  }

  void _writePixels(int w, int h) {
    width.text = PpiMath.fromPixels(w, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    height.text = PpiMath.fromPixels(h, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
  }

  void _setUnit(MeasureUnit next) {
    final w = widthPx;
    final h = heightPx;
    unit = next;
    _writePixels(w, h);
    setState(() {});
  }

  void _setPpi(int next) {
    final old = ppi;
    ppi = PpiMath.clampPpi(next);
    ppiField.text = '$ppi';
    if (resample) {
      final sized = PpiMath.imageSizePixels(
        width: widget.controller.document.width,
        height: widget.controller.document.height,
        oldPpi: widget.controller.document.ppi,
        newPpi: ppi,
        resample: true,
      );
      _writePixels(sized.width, sized.height);
    } else {
      _writePixels(widget.controller.document.width, widget.controller.document.height);
    }
    if (old != ppi) {
      setState(() {});
    } else {
      setState(() {});
    }
  }

  void _onWidth(String _) {
    if (aspectLocked) {
      final fitted = AspectRatioMath.applyWidth(width: widthPx, lock: aspectLock);
      height.text = PpiMath.fromPixels(fitted.height, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    }
    setState(() {});
  }

  void _onHeight(String _) {
    if (aspectLocked) {
      final fitted = AspectRatioMath.applyHeight(height: heightPx, lock: aspectLock);
      width.text = PpiMath.fromPixels(fitted.width, unit, ppi).toStringAsFixed(unit == MeasureUnit.px ? 0 : 2);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.controller.document;
    return AlertDialog(
      title: const Text('Image Size'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Current ${PpiMath.documentSummary(doc.width, doc.height, doc.ppi)}'),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: width,
                      enabled: resample,
                      decoration: const InputDecoration(labelText: 'Width'),
                      keyboardType: TextInputType.number,
                      onChanged: _onWidth,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: height,
                      enabled: resample,
                      decoration: const InputDecoration(labelText: 'Height'),
                      keyboardType: TextInputType.number,
                      onChanged: _onHeight,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _unitDropdown(unit, _setUnit),
                ],
              ),
              TextField(
                controller: ppiField,
                decoration: const InputDecoration(labelText: 'Resolution (Pixels/Inch)'),
                keyboardType: TextInputType.number,
                onChanged: (v) => _setPpi(int.tryParse(v) ?? ppi),
              ),
              const SizedBox(height: 6),
              _ppiChips(ppi, _setPpi),
              SizeLockControls(
                locked: aspectLocked,
                squareLock: squareLock,
                lock: aspectLock,
                customWidth: customRatioW,
                customHeight: customRatioH,
                readout: aspectLocked ? 'Locked ${aspectLock.label} · ${aspectReadout(widthPx, heightPx)}' : 'Free · ${aspectReadout(widthPx, heightPx)}',
                onLocked: (value) => setState(() {
                  if (value) {
                    lockCurrent(widthPx, heightPx);
                  } else {
                    unlockAspect();
                  }
                }),
                onSquareLock: (value) => setState(() {
                  applySquareLock(value, widthPx: widthPx, heightPx: heightPx, write: _writePixels);
                }),
                onSwap: () => setState(() {
                  final swapped = swapSize(widthPx, heightPx);
                  _writePixels(swapped.width, swapped.height);
                }),
                onPreset: (preset) => setState(() {
                  applyPreset(preset, widthPx: widthPx, heightPx: heightPx, write: _writePixels);
                }),
                onCustom: (w, h) => setState(() {
                  customRatioW = w;
                  customRatioH = h;
                  applyPreset(AspectRatioMath.presets.last, widthPx: widthPx, heightPx: heightPx, write: _writePixels);
                }),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Resample'),
                value: resample,
                onChanged: (v) {
                  resample = v ?? true;
                  if (!resample) {
                    _writePixels(doc.width, doc.height);
                  }
                  setState(() {});
                },
              ),
              Text(
                _measureSummary(
                  resample ? widthPx : doc.width,
                  resample ? heightPx : doc.height,
                  ppi,
                  layers: doc.layers.length,
                ),
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            (
              width: resample ? widthPx : doc.width,
              height: resample ? heightPx : doc.height,
              ppi: ppi,
            ),
          ),
          child: const Text('OK'),
        ),
      ],
    );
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
          Text('Resolution: ${doc.ppi} PPI'),
          Text('Print size: ${PpiMath.formatPhysical(doc.width, doc.height, doc.ppi)}'),
          Text('Aspect: ${AspectRatioMath.format(doc.width, doc.height)}'),
          Text('Pixel Scale: ${PixelScaleMath.label(doc.pixelScale)}'),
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
  var lockAspect = true;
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
                _slider('Scale X', scaleX, 0.1, 3, (v) => setState(() {
                      scaleX = v;
                      if (lockAspect) scaleY = v;
                    })),
                _slider('Scale Y', scaleY, 0.1, 3, (v) => setState(() {
                      scaleY = v;
                      if (lockAspect) scaleX = v;
                    })),
                CheckboxListTile(
                  key: const Key('transform-lock-aspect'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Lock Aspect Ratio'),
                  value: lockAspect,
                  onChanged: (v) => setState(() => lockAspect = v ?? true),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Aspect ${AspectRatioMath.format((c.document.width * scaleX).round(), (c.document.height * scaleY).round())}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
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
