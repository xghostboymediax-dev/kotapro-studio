import 'package:material_ui/material_ui.dart';

import '../../core/aspect_ratio.dart';
import '../../core/pixel_scale.dart';

class SizeLockControls extends StatelessWidget {
  const SizeLockControls({
    super.key,
    required this.locked,
    required this.squareLock,
    required this.lock,
    required this.customWidth,
    required this.customHeight,
    required this.readout,
    required this.onLocked,
    required this.onSquareLock,
    required this.onSwap,
    required this.onPreset,
    required this.onCustom,
    this.showPixelScale = false,
    this.pixelScale = 1,
    this.onPixelScale,
  });

  final bool locked;
  final bool squareLock;
  final AspectRatioLock lock;
  final int customWidth;
  final int customHeight;
  final String readout;
  final ValueChanged<bool> onLocked;
  final ValueChanged<bool> onSquareLock;
  final VoidCallback onSwap;
  final ValueChanged<AspectRatioPreset> onPreset;
  final void Function(int width, int height) onCustom;
  final bool showPixelScale;
  final int pixelScale;
  final ValueChanged<int>? onPixelScale;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterChip(
              key: const Key('lock-aspect-ratio'),
              label: const Text('Lock Aspect Ratio'),
              selected: locked,
              onSelected: onLocked,
            ),
            FilterChip(
              key: const Key('lock-square'),
              label: const Text('X × X'),
              selected: squareLock,
              onSelected: onSquareLock,
            ),
            ActionChip(
              key: const Key('swap-orientation'),
              avatar: const Icon(Icons.swap_horiz, size: 16),
              label: const Text('Swap W ↔ H'),
              onPressed: onSwap,
            ),
            Text(readout, key: const Key('aspect-readout'), style: const TextStyle(fontSize: 12)),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final preset in AspectRatioMath.presets)
              ChoiceChip(
                key: Key('aspect-${preset.id}'),
                label: Text(preset.label),
                selected: _presetSelected(preset),
                onSelected: (_) => onPreset(preset),
              ),
          ],
        ),
        if (locked && !squareLock) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Text('Custom', style: TextStyle(fontSize: 12)),
              const SizedBox(width: 8),
              SizedBox(
                width: 56,
                child: TextFormField(
                  key: const Key('custom-ratio-w'),
                  initialValue: '$customWidth',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(isDense: true, labelText: 'W'),
                  onFieldSubmitted: (value) {
                    final w = int.tryParse(value) ?? customWidth;
                    onCustom(w.clamp(1, 999), customHeight);
                  },
                ),
              ),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text(':')),
              SizedBox(
                width: 56,
                child: TextFormField(
                  key: const Key('custom-ratio-h'),
                  initialValue: '$customHeight',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(isDense: true, labelText: 'H'),
                  onFieldSubmitted: (value) {
                    final h = int.tryParse(value) ?? customHeight;
                    onCustom(customWidth, h.clamp(1, 999));
                  },
                ),
              ),
            ],
          ),
        ],
        if (showPixelScale && onPixelScale != null) ...[
          const SizedBox(height: 8),
          const Text('Pixel Scale / Pixel Grid', style: TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final cell in PixelScaleMath.cellPresets)
                ChoiceChip(
                  key: Key('pixel-scale-$cell'),
                  label: Text(PixelScaleMath.label(cell)),
                  selected: pixelScale == cell,
                  onSelected: (_) => onPixelScale!(cell),
                ),
              SizedBox(
                width: 72,
                child: TextFormField(
                  key: const Key('custom-pixel-scale'),
                  initialValue: '$pixelScale',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(isDense: true, labelText: 'Custom'),
                  onFieldSubmitted: (value) {
                    final next = int.tryParse(value);
                    if (next != null) {
                      onPixelScale!(PixelScaleMath.clampScale(next));
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  bool _presetSelected(AspectRatioPreset preset) {
    if (preset.isFree) {
      return !locked;
    }
    if (preset.isCustom) {
      return locked && AspectRatioMath.matchingPreset(lock.width, lock.height) == null && !squareLock;
    }
    return locked && lock.width * preset.height! == lock.height * preset.width!;
  }
}

mixin SizeLockDialogMixin<T extends StatefulWidget> on State<T> {
  bool aspectLocked = false;
  bool squareLock = false;
  AspectRatioLock aspectLock = const AspectRatioLock.free();
  int customRatioW = 16;
  int customRatioH = 9;

  String aspectReadout(int widthPx, int heightPx) => AspectRatioMath.format(widthPx, heightPx);

  void lockCurrent(int widthPx, int heightPx) {
    aspectLocked = true;
    squareLock = widthPx == heightPx;
    aspectLock = squareLock ? const AspectRatioLock.square() : AspectRatioMath.simplify(widthPx, heightPx);
    customRatioW = aspectLock.width;
    customRatioH = aspectLock.height;
  }

  void unlockAspect() {
    aspectLocked = false;
    squareLock = false;
    aspectLock = const AspectRatioLock.free();
  }

  void applyPreset(AspectRatioPreset preset, {required int widthPx, required int heightPx, required void Function(int w, int h) write}) {
    if (preset.isFree) {
      unlockAspect();
      return;
    }
    if (preset.isCustom) {
      aspectLocked = true;
      squareLock = customRatioW == customRatioH;
      aspectLock = AspectRatioLock(customRatioW, customRatioH);
    } else {
      aspectLocked = true;
      squareLock = preset.width == preset.height;
      aspectLock = preset.lock;
      customRatioW = preset.width!;
      customRatioH = preset.height!;
    }
    final fitted = AspectRatioMath.fitLocked(width: widthPx, height: heightPx, lock: aspectLock);
    write(fitted.width, fitted.height);
  }

  void applySquareLock(bool enabled, {required int widthPx, required int heightPx, required void Function(int w, int h) write}) {
    squareLock = enabled;
    if (!enabled) {
      if (aspectLocked && aspectLock.isSquare) {
        unlockAspect();
      }
      return;
    }
    aspectLocked = true;
    aspectLock = const AspectRatioLock.square();
    customRatioW = 1;
    customRatioH = 1;
    final side = widthPx;
    write(side, side);
  }

  ({int width, int height}) swapSize(int widthPx, int heightPx) {
    if (aspectLocked) {
      aspectLock = aspectLock.swapped;
      customRatioW = aspectLock.width;
      customRatioH = aspectLock.height;
      squareLock = aspectLock.isSquare;
    }
    return AspectRatioMath.swap(widthPx, heightPx);
  }
}
