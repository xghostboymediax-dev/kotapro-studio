import 'package:material_ui/material_ui.dart';

import '../../engine/filters.dart';
import '../../engine/photo_engine.dart';
import '../../models/tools.dart';
import '../../state/editor_controller.dart';

class PhotoPanel extends StatelessWidget {
  const PhotoPanel({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final photo = controller.document.photo;
    Widget slider(String label, double value, double min, double max, ValueChanged<double> set) {
      return Row(
        children: [
          SizedBox(width: 92, child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: (v) {
                set(v);
                controller.refreshDisplay();
              },
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(8),
      children: [
        const Text('Looks'),
        Wrap(
          spacing: 6,
          children: PhotoEngine.looks()
              .map(
                (look) => ActionChip(
                  label: Text(look.name),
                  onPressed: () => controller.applyFilterLook(look.apply()),
                ),
              )
              .toList(),
        ),
        const Divider(),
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
        SwitchListTile(
          title: const Text('Before / After'),
          value: photo.showBeforeAfter,
          onChanged: (v) {
            photo.showBeforeAfter = v;
            controller.refreshDisplay();
          },
        ),
        if (photo.showBeforeAfter)
          slider('Split', photo.beforeAfter, 0, 1, (v) => photo.beforeAfter = v),
        FilledButton(
          onPressed: controller.commitPhotoToLayer,
          child: const Text('Apply adjustments to layer'),
        ),
        const Divider(),
        const Text('Filters'),
        Wrap(
          spacing: 6,
          children: [
            ActionChip(label: const Text('Gaussian'), onPressed: () => controller.applyBlur(BlurKind.gaussian)),
            ActionChip(label: const Text('Motion'), onPressed: () => controller.applyBlur(BlurKind.motion)),
            ActionChip(label: const Text('Radial'), onPressed: () => controller.applyBlur(BlurKind.radial)),
            ActionChip(label: const Text('Surface'), onPressed: () => controller.applyBlur(BlurKind.surface)),
            ActionChip(label: const Text('Clarify'), onPressed: controller.applyClarify),
            ActionChip(label: const Text('Grain'), onPressed: controller.applyNoise),
            ActionChip(label: const Text('Despeckle'), onPressed: controller.applyDespeckle),
            ActionChip(label: const Text('Gradient Map'), onPressed: controller.applyGradientMap),
          ],
        ),
        const Divider(),
        const Text('Retouch'),
        Wrap(
          spacing: 6,
          children: RetouchKind.values
              .map(
                (k) => ChoiceChip(
                  label: Text(k.name),
                  selected: controller.retouchKind == k,
                  onSelected: (_) {
                    controller.retouchKind = k;
                    controller.setTool(KotaTool.retouch);
                  },
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
