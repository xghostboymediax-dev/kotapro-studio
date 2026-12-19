import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../engine/filters.dart';
import '../../engine/liquify.dart';
import '../../models/tools.dart';
import '../../state/editor_controller.dart';

enum FilterTab {
  blur,
  gaussian,
  liquid,
  field,
  liquify,
  noise,
  despeckle,
  clarify,
}

extension FilterTabLabel on FilterTab {
  String get label {
    switch (this) {
      case FilterTab.blur:
        return 'Blur';
      case FilterTab.gaussian:
        return 'Gaussian Blur';
      case FilterTab.liquid:
        return 'Liquid Blur';
      case FilterTab.field:
        return 'Field Blur';
      case FilterTab.liquify:
        return 'Liquify';
      case FilterTab.noise:
        return 'Noise';
      case FilterTab.despeckle:
        return 'Despeckle';
      case FilterTab.clarify:
        return 'Clarify';
    }
  }
}

Future<void> showFiltersDialog(
  BuildContext context,
  EditorController controller, {
  FilterTab initial = FilterTab.gaussian,
}) async {
  controller.beginFilterPreview();
  final applied = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => FiltersDialog(controller: controller, initial: initial),
  );
  if (applied == true) {
    controller.commitFilterPreview();
  } else {
    controller.cancelFilterPreview();
  }
}

class FiltersDialog extends StatefulWidget {
  const FiltersDialog({super.key, required this.controller, required this.initial});

  final EditorController controller;
  final FilterTab initial;

  @override
  State<FiltersDialog> createState() => _FiltersDialogState();
}

class _FiltersDialogState extends State<FiltersDialog> with SingleTickerProviderStateMixin {
  late TabController tabs;
  double blurAmount = 4;
  double gaussianRadius = 6;
  double liquidFlow = 0.55;
  double liquidIntensity = 8;
  double fieldStrength = 10;
  double fieldDepth = 0.7;
  double focusX = 0.5;
  double focusY = 0.5;
  LiquifyMode liquifyMode = LiquifyMode.push;
  double liquifyRadius = 48;
  double liquifyStrength = 0.45;
  double noiseAmount = 0.12;
  NoiseKind noiseKind = NoiseKind.uniform;
  bool mono = true;
  bool reduceNoise = false;
  double despeckleStrength = 1;
  double despeckleThreshold = 24;
  double clarifyStrength = 5;
  Uint8List? liquifyBase;

  EditorController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    tabs = TabController(length: FilterTab.values.length, vsync: this, initialIndex: widget.initial.index);
    tabs.addListener(_onTab);
    liquifyBase = Uint8List.fromList(c.document.activeLayer.pixels);
    WidgetsBinding.instance.addPostFrameCallback((_) => _preview());
  }

  @override
  void dispose() {
    tabs.removeListener(_onTab);
    tabs.dispose();
    super.dispose();
  }

  void _onTab() {
    if (tabs.indexIsChanging) return;
    _preview();
    setState(() {});
  }

  FilterTab get current => FilterTab.values[tabs.index];

  void _preview() {
    final w = c.document.width;
    final h = c.document.height;
    c.previewFilter((pixels) {
      switch (current) {
        case FilterTab.blur:
          Filters.blur(pixels, w, h, BlurKind.box, amount: blurAmount);
          break;
        case FilterTab.gaussian:
          Filters.blur(pixels, w, h, BlurKind.gaussian, amount: gaussianRadius);
          break;
        case FilterTab.liquid:
          Filters.liquidBlur(pixels, w, h, flow: liquidFlow, intensity: liquidIntensity);
          break;
        case FilterTab.field:
          Filters.fieldBlur(
            pixels,
            w,
            h,
            focusX: focusX * (w - 1),
            focusY: focusY * (h - 1),
            strength: fieldStrength,
            depth: fieldDepth,
          );
          break;
        case FilterTab.liquify:
          Liquify.deform(
            pixels: pixels,
            width: w,
            height: h,
            cx: w / 2,
            cy: h / 2,
            radius: liquifyRadius,
            strength: liquifyStrength,
            mode: liquifyMode,
            dirX: 10,
            dirY: 0,
            reconstructTo: liquifyBase,
          );
          break;
        case FilterTab.noise:
          if (reduceNoise) {
            Filters.reduceNoise(pixels, w, h, amount: noiseAmount.clamp(0.05, 1));
          } else {
            Filters.noise(pixels, w, h, amount: noiseAmount, kind: noiseKind, monochromatic: mono);
          }
          break;
        case FilterTab.despeckle:
          Filters.despeckle(pixels, w, h, strength: despeckleStrength, threshold: despeckleThreshold);
          break;
        case FilterTab.clarify:
          Filters.clarify(pixels, w, h, strength: clarifyStrength);
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: SizedBox(
        width: 720,
        height: 520,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Filters & Effects', style: Theme.of(context).textTheme.titleMedium),
              ),
            ),
            TabBar(
              controller: tabs,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: FilterTab.values.map((t) => Tab(text: t.label)).toList(),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _body(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: [
                  const Text('Live preview updates the active layer.'),
                  const Spacer(),
                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    switch (current) {
      case FilterTab.blur:
        return _sliders([
          _row('Amount', blurAmount, 1, 24, (v) => blurAmount = v),
        ]);
      case FilterTab.gaussian:
        return _sliders([
          _row('Radius', gaussianRadius, 1, 32, (v) => gaussianRadius = v),
        ]);
      case FilterTab.liquid:
        return _sliders([
          _row('Flow', liquidFlow, 0, 1, (v) => liquidFlow = v),
          _row('Intensity', liquidIntensity, 1, 32, (v) => liquidIntensity = v),
        ]);
      case FilterTab.field:
        return _sliders([
          _row('Focus X', focusX, 0, 1, (v) => focusX = v),
          _row('Focus Y', focusY, 0, 1, (v) => focusY = v),
          _row('Bokeh strength', fieldStrength, 1, 28, (v) => fieldStrength = v),
          _row('Depth', fieldDepth, 0.05, 1, (v) => fieldDepth = v),
        ]);
      case FilterTab.liquify:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              children: [
                for (final mode in LiquifyMode.values)
                  ChoiceChip(
                    label: Text(_liquifyLabel(mode)),
                    selected: liquifyMode == mode,
                    onSelected: (_) {
                      setState(() => liquifyMode = mode);
                      _preview();
                    },
                  ),
              ],
            ),
            _row('Radius', liquifyRadius, 8, 160, (v) => liquifyRadius = v),
            _row('Strength', liquifyStrength, 0.05, 1, (v) => liquifyStrength = v),
            const SizedBox(height: 8),
            const Text('Preview applies the selected warp at the canvas center. Use the Liquify tool for freehand strokes.'),
          ],
        );
      case FilterTab.noise:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Reduce Noise'),
              value: reduceNoise,
              onChanged: (v) {
                setState(() => reduceNoise = v);
                _preview();
              },
            ),
            _row('Amount', noiseAmount, 0.02, 0.6, (v) => noiseAmount = v),
            if (!reduceNoise) ...[
              Wrap(
                spacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Uniform'),
                    selected: noiseKind == NoiseKind.uniform,
                    onSelected: (_) {
                      setState(() => noiseKind = NoiseKind.uniform);
                      _preview();
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Gaussian'),
                    selected: noiseKind == NoiseKind.gaussian,
                    onSelected: (_) {
                      setState(() => noiseKind = NoiseKind.gaussian);
                      _preview();
                    },
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Monochromatic'),
                value: mono,
                onChanged: (v) {
                  setState(() => mono = v);
                  _preview();
                },
              ),
            ],
          ],
        );
      case FilterTab.despeckle:
        return _sliders([
          _row('Strength', despeckleStrength, 1, 4, (v) => despeckleStrength = v),
          _row('Threshold', despeckleThreshold, 4, 80, (v) => despeckleThreshold = v),
        ]);
      case FilterTab.clarify:
        return _sliders([
          _row('Strength', clarifyStrength, 1, 10, (v) => clarifyStrength = v),
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Corel Photo X2-style Clarify crisps midtone contrast and lifts haze without blowing highlights or shadows.'),
          ),
        ]);
    }
  }

  String _liquifyLabel(LiquifyMode mode) {
    switch (mode) {
      case LiquifyMode.push:
        return 'Push';
      case LiquifyMode.bloat:
        return 'Bloat';
      case LiquifyMode.pinch:
        return 'Pucker';
      case LiquifyMode.twirl:
        return 'Twirl';
      case LiquifyMode.reconstruct:
        return 'Reconstruct';
    }
  }

  Widget _sliders(List<Widget> children) => ListView(children: children);

  Widget _row(String label, double value, double min, double max, ValueChanged<double> set) {
    return Row(
      children: [
        SizedBox(width: 120, child: Text(label, overflow: TextOverflow.ellipsis)),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: (v) {
              setState(() => set(v));
              _preview();
            },
          ),
        ),
      ],
    );
  }
}
