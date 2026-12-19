import 'package:material_ui/material_ui.dart';

import '../../engine/filters.dart';
import '../../engine/photo_engine.dart';
import '../../models/tools.dart';
import '../../state/editor_controller.dart';
import '../widgets/compact_controls.dart';

class PhotoPanel extends StatelessWidget {
  const PhotoPanel({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final photo = controller.document.photo;
    Widget slider(String label, double value, double min, double max, ValueChanged<double> set) {
      return CompactSliderRow(
        label: label,
        value: value,
        min: min,
        max: max,
        onChanged: (v) {
          set(v);
          controller.refreshDisplay();
        },
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
      children: [
        CompactSection(
          title: 'Looks',
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: PhotoEngine.looks()
                .map(
                  (look) => CompactToggleChip(
                    label: look.name,
                    selected: false,
                    onSelected: (_) => controller.applyFilterLook(look.apply()),
                  ),
                )
                .toList(),
          ),
        ),
        CompactSection(
          title: 'Adjust',
          child: Column(
            children: [
              slider('Exposure', photo.exposure, -2, 2, (v) => photo.exposure = v),
              slider('Contrast', photo.contrast, -1, 1, (v) => photo.contrast = v),
              slider('Highlights', photo.highlights, -1, 1, (v) => photo.highlights = v),
              slider('Shadows', photo.shadows, -1, 1, (v) => photo.shadows = v),
              slider('Warmth', photo.warmth, -1, 1, (v) => photo.warmth = v),
              slider('Tint', photo.tint, -1, 1, (v) => photo.tint = v),
              slider('Saturation', photo.saturation, -1, 1, (v) => photo.saturation = v),
              slider('Vibrance', photo.vibrance, -1, 1, (v) => photo.vibrance = v),
              slider('Clarity', photo.clarity, -1, 1, (v) => photo.clarity = v),
              slider('Vignette', photo.vignette, 0, 1, (v) => photo.vignette = v),
              slider('Hue', photo.hue, -180, 180, (v) => photo.hue = v),
              slider('HSL Sat', photo.hslSaturation, -1, 1, (v) => photo.hslSaturation = v),
              slider('Lightness', photo.lightness, -1, 1, (v) => photo.lightness = v),
              slider('Curve mid', photo.curveRgb[2], 0, 1, (v) => photo.curveRgb[2] = v),
              CompactToggleChip(
                label: 'Before / After',
                selected: photo.showBeforeAfter,
                onSelected: (v) {
                  photo.showBeforeAfter = v;
                  controller.refreshDisplay();
                },
              ),
              if (photo.showBeforeAfter) slider('Split', photo.beforeAfter, 0, 1, (v) => photo.beforeAfter = v),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: controller.commitPhotoToLayer,
                  child: const Text('Apply to layer'),
                ),
              ),
            ],
          ),
        ),
        CompactSection(
          title: 'Filters',
          initiallyExpanded: false,
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              CompactToggleChip(label: 'Gaussian', selected: false, onSelected: (_) => controller.applyBlur(BlurKind.gaussian)),
              CompactToggleChip(label: 'Motion', selected: false, onSelected: (_) => controller.applyBlur(BlurKind.motion)),
              CompactToggleChip(label: 'Radial', selected: false, onSelected: (_) => controller.applyBlur(BlurKind.radial)),
              CompactToggleChip(label: 'Surface', selected: false, onSelected: (_) => controller.applyBlur(BlurKind.surface)),
              CompactToggleChip(label: 'Clarify', selected: false, onSelected: (_) => controller.applyClarify()),
              CompactToggleChip(label: 'Grain', selected: false, onSelected: (_) => controller.applyNoise()),
              CompactToggleChip(label: 'Despeckle', selected: false, onSelected: (_) => controller.applyDespeckle()),
              CompactToggleChip(label: 'Grad Map', selected: false, onSelected: (_) => controller.applyGradientMap()),
            ],
          ),
        ),
        CompactSection(
          title: 'Retouch',
          initiallyExpanded: false,
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: RetouchKind.values
                .map(
                  (k) => CompactToggleChip(
                    label: k.name,
                    selected: controller.retouchKind == k,
                    onSelected: (_) {
                      controller.retouchKind = k;
                      controller.setTool(KotaTool.retouch);
                    },
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}
