import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../engine/texture_library.dart';
import '../../io/image_codec.dart';
import '../../models/blend_mode.dart';
import '../../models/layer_style.dart';
import '../../state/editor_controller.dart';

Future<void> showLayerStyleDialog(
  BuildContext context,
  EditorController controller, {
  LayerStyleKind? focus,
}) async {
  final layer = controller.document.activeLayer;
  layer.styles = LayerStyle.completeStack(layer.styles);
  final snapshot = layer.styles.map((s) => s.copy()).toList();
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => LayerStyleDialog(
      controller: controller,
      initialKind: focus ?? LayerStyleKind.dropShadow,
      snapshot: snapshot,
    ),
  );
}

class LayerStyleDialog extends StatefulWidget {
  const LayerStyleDialog({
    super.key,
    required this.controller,
    required this.initialKind,
    required this.snapshot,
  });

  final EditorController controller;
  final LayerStyleKind initialKind;
  final List<LayerStyle> snapshot;

  @override
  State<LayerStyleDialog> createState() => _LayerStyleDialogState();
}

class _LayerStyleDialogState extends State<LayerStyleDialog> {
  late LayerStyleKind selected;

  EditorController get c => widget.controller;
  List<LayerStyle> get styles => c.document.activeLayer.styles;

  @override
  void initState() {
    super.initState();
    selected = widget.initialKind;
    final match = styles.cast<LayerStyle?>().firstWhere(
          (s) => s!.kind == selected,
          orElse: () => styles.first,
        );
    if (match != null) {
      match.enabled = true;
    }
    unawaited(c.refreshDisplay(chrome: false));
  }

  LayerStyle get current => styles.firstWhere((s) => s.kind == selected, orElse: () => styles.first);

  void _restore() {
    c.document.activeLayer.styles = widget.snapshot.map((s) => s.copy()).toList();
    unawaited(c.refreshDisplay(chrome: false));
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      child: SizedBox(
        width: 760,
        height: 520,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: dark ? const Color(0xFF2A2A2E) : const Color(0xFFE4E0D6),
              child: Text('Layer Style — ${c.document.activeLayer.name}', style: Theme.of(context).textTheme.titleMedium),
            ),
            Expanded(
              child: Row(
                children: [
                  SizedBox(
                    width: 230,
                    child: ReorderableListView.builder(
                      itemCount: styles.length,
                      onReorderItem: (from, to) {
                        c.reorderStyle(from, to);
                        setState(() {});
                      },
                      itemBuilder: (context, index) {
                        final style = styles[index];
                        final active = style.kind == selected;
                        return ListTile(
                          key: ValueKey(style.id),
                          dense: true,
                          selected: active,
                          leading: Checkbox(
                            value: style.enabled,
                            onChanged: (v) {
                              style.enabled = v ?? false;
                              unawaited(c.refreshDisplay(chrome: false));
                              setState(() {});
                            },
                          ),
                          title: Text(style.kind.label, overflow: TextOverflow.ellipsis),
                          trailing: const Icon(Icons.drag_handle, size: 18),
                          onTap: () {
                            setState(() => selected = style.kind);
                            if (!style.enabled) {
                              style.enabled = true;
                              unawaited(c.refreshDisplay(chrome: false));
                            }
                          },
                        );
                      },
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: _editor(current)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () {
                      current.resetToDefault();
                      current.enabled = true;
                      unawaited(c.refreshDisplay(chrome: false));
                      setState(() {});
                    },
                    child: const Text('Reset to Default'),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      _restore();
                      Navigator.pop(context);
                    },
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _editor(LayerStyle style) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(style.kind.label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        _blend(style),
        _slider('Opacity', style.opacity, 0, 1, (v) => style.opacity = v),
        ..._fieldsFor(style),
      ],
    );
  }

  List<Widget> _fieldsFor(LayerStyle style) {
    switch (style.kind) {
      case LayerStyleKind.dropShadow:
        return [
          _color(style),
          _slider('Angle', style.angle, 0, 360, (v) => style.angle = v),
          _slider('Distance', style.distance, 0, 80, (v) => style.distance = v),
          _slider('Spread', style.spread, 0, 24, (v) => style.spread = v),
          _slider('Size', style.size, 1, 48, (v) => style.size = v),
        ];
      case LayerStyleKind.innerShadow:
        return [
          _color(style),
          _slider('Angle', style.angle, 0, 360, (v) => style.angle = v),
          _slider('Distance', style.distance, 0, 80, (v) => style.distance = v),
          _slider('Choke', style.choke, 0, 24, (v) => style.choke = v),
          _slider('Size', style.size, 1, 48, (v) => style.size = v),
        ];
      case LayerStyleKind.outerGlow:
        return [
          _color(style),
          _slider('Spread', style.spread, 0, 24, (v) => style.spread = v),
          _slider('Size', style.size, 1, 48, (v) => style.size = v),
        ];
      case LayerStyleKind.innerGlow:
        return [
          _color(style),
          _slider('Choke', style.choke, 0, 24, (v) => style.choke = v),
          _slider('Size', style.size, 1, 48, (v) => style.size = v),
        ];
      case LayerStyleKind.bevelEmboss:
        return [
          DropdownButtonFormField<BevelStyle>(
            initialValue: style.bevelStyle,
            decoration: const InputDecoration(labelText: 'Style'),
            items: BevelStyle.values.map((s) => DropdownMenuItem(value: s, child: Text(s.label))).toList(),
            onChanged: (v) {
              if (v == null) return;
              style.bevelStyle = v;
              unawaited(c.refreshDisplay(chrome: false));
              setState(() {});
            },
          ),
          _slider('Depth', style.size, 1, 24, (v) => style.size = v),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Direction Up'),
            value: style.bevelDirection == BevelDirection.up,
            onChanged: (v) {
              style.bevelDirection = v ? BevelDirection.up : BevelDirection.down;
              unawaited(c.refreshDisplay(chrome: false));
              setState(() {});
            },
          ),
          _slider('Soften', style.softness, 0, 1, (v) => style.softness = v),
          _slider('Angle', style.angle, 0, 360, (v) => style.angle = v),
          _slider('Highlight Opacity', style.highlightOpacity, 0, 1, (v) => style.highlightOpacity = v),
          _slider('Shadow Opacity', style.shadowOpacity, 0, 1, (v) => style.shadowOpacity = v),
        ];
      case LayerStyleKind.texture:
        return [
          const Text('Texture library'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: TextureLibraryId.values.where((id) => id != TextureLibraryId.custom).map((id) {
              final thumb = TextureLibrary.thumbnail(id);
              return InkWell(
                onTap: () {
                  style.textureId = id;
                  unawaited(c.refreshDisplay(chrome: false));
                  setState(() {});
                },
                child: Container(
                  width: 72,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: style.textureId == id ? Theme.of(context).colorScheme.primary : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Image.memory(
                        ImageCodec.encodePng(thumb.pixels, thumb.width, thumb.height),
                        width: 36,
                        height: 36,
                        filterQuality: FilterQuality.none,
                        gaplessPlayback: true,
                      ),
                      Text(id.label, style: const TextStyle(fontSize: 10), overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              final bytes = await c.files.pickBytes(extensions: ImageCodec.importExtensions);
              if (bytes == null) return;
              style.customTextureBytes = bytes;
              style.textureId = TextureLibraryId.custom;
              unawaited(c.refreshDisplay(chrome: false));
              setState(() {});
            },
            icon: const Icon(Icons.image),
            label: const Text('Upload custom texture…'),
          ),
          _slider('Scale', style.textureScale, 0.2, 6, (v) => style.textureScale = v),
          _slider('Depth / Opacity', style.opacity, 0, 1, (v) => style.opacity = v),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Invert Texture'),
            value: style.invertTexture,
            onChanged: (v) {
              style.invertTexture = v;
              unawaited(c.refreshDisplay(chrome: false));
              setState(() {});
            },
          ),
        ];
      case LayerStyleKind.gradientOverlay:
        return [
          DropdownButtonFormField<GradientPresetId>(
            initialValue: style.gradientPreset,
            decoration: const InputDecoration(labelText: 'Gradient preset'),
            items: GradientPresetId.values.map((g) => DropdownMenuItem(value: g, child: Text(g.label))).toList(),
            onChanged: (v) {
              if (v == null) return;
              style.gradientPreset = v;
              if (v != GradientPresetId.custom) {
                style.color = v.colors.$1;
                style.colorB = v.colors.$2;
              }
              unawaited(c.refreshDisplay(chrome: false));
              setState(() {});
            },
          ),
          _color(style, label: 'Start color'),
          _colorB(style),
          DropdownButtonFormField<GradientOverlayStyle>(
            initialValue: style.gradientStyle,
            decoration: const InputDecoration(labelText: 'Style'),
            items: GradientOverlayStyle.values.map((g) => DropdownMenuItem(value: g, child: Text(g.label))).toList(),
            onChanged: (v) {
              if (v == null) return;
              style.gradientStyle = v;
              unawaited(c.refreshDisplay(chrome: false));
              setState(() {});
            },
          ),
          _slider('Angle', style.angle, 0, 360, (v) => style.angle = v),
          _slider('Scale', style.gradientScale, 0.2, 4, (v) => style.gradientScale = v),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Reverse'),
            value: style.reverseGradient,
            onChanged: (v) {
              style.reverseGradient = v;
              unawaited(c.refreshDisplay(chrome: false));
              setState(() {});
            },
          ),
        ];
      case LayerStyleKind.colorOverlay:
        return [_color(style)];
      case LayerStyleKind.patternOverlay:
        return [
          DropdownButtonFormField<PatternLibraryId>(
            initialValue: style.patternId,
            decoration: const InputDecoration(labelText: 'Pattern'),
            items: PatternLibraryId.values.map((p) => DropdownMenuItem(value: p, child: Text(p.label))).toList(),
            onChanged: (v) {
              if (v == null) return;
              style.patternId = v;
              unawaited(c.refreshDisplay(chrome: false));
              setState(() {});
            },
          ),
          _slider('Scale', style.patternScale, 0.2, 6, (v) => style.patternScale = v),
        ];
      case LayerStyleKind.stroke:
        return [
          _slider('Size', style.size, 1, 32, (v) => style.size = v),
          DropdownButtonFormField<StrokePosition>(
            initialValue: style.strokePosition,
            decoration: const InputDecoration(labelText: 'Position'),
            items: StrokePosition.values.map((p) => DropdownMenuItem(value: p, child: Text(p.label))).toList(),
            onChanged: (v) {
              if (v == null) return;
              style.strokePosition = v;
              unawaited(c.refreshDisplay(chrome: false));
              setState(() {});
            },
          ),
          _color(style),
        ];
    }
  }

  Widget _blend(LayerStyle style) {
    return DropdownButtonFormField<KotaBlendMode>(
      initialValue: style.blendMode,
      decoration: const InputDecoration(labelText: 'Blend Mode'),
      items: KotaBlendMode.values.map((m) => DropdownMenuItem(value: m, child: Text(m.label))).toList(),
      onChanged: (v) {
        if (v == null) return;
        style.blendMode = v;
        unawaited(c.refreshDisplay(chrome: false));
        setState(() {});
      },
    );
  }

  Widget _slider(String label, double value, double min, double max, ValueChanged<double> set) {
    return Row(
      children: [
        SizedBox(width: 120, child: Text(label, overflow: TextOverflow.ellipsis)),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: (v) {
              set(v);
              unawaited(c.refreshDisplay(chrome: false));
              setState(() {});
            },
          ),
        ),
      ],
    );
  }

  Widget _color(LayerStyle style, {String label = 'Color'}) {
    return _colorRow(label, style.color, (v) => style.color = v);
  }

  Widget _colorB(LayerStyle style) {
    return _colorRow('End color', style.colorB, (v) {
      style.colorB = v;
      style.gradientPreset = GradientPresetId.custom;
    });
  }

  Widget _colorRow(String label, int value, ValueChanged<int> set) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label)),
          GestureDetector(
            onTap: () async {
              final next = await showDialog<int>(
                context: context,
                builder: (context) => _ColorPickDialog(initial: value),
              );
              if (next == null) return;
              set(next);
              unawaited(c.refreshDisplay(chrome: false));
              setState(() {});
            },
            child: Container(
              width: 36,
              height: 24,
              decoration: BoxDecoration(
                color: Color(value),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColorPickDialog extends StatefulWidget {
  const _ColorPickDialog({required this.initial});
  final int initial;

  @override
  State<_ColorPickDialog> createState() => _ColorPickDialogState();
}

class _ColorPickDialogState extends State<_ColorPickDialog> {
  late double r, g, b;

  @override
  void initState() {
    super.initState();
    r = ((widget.initial >> 16) & 0xFF).toDouble();
    g = ((widget.initial >> 8) & 0xFF).toDouble();
    b = (widget.initial & 0xFF).toDouble();
  }

  int get argb => 0xFF000000 | (r.round() << 16) | (g.round() << 8) | b.round();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Color'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(height: 28, color: Color(argb)),
          Slider(value: r, max: 255, onChanged: (v) => setState(() => r = v)),
          Slider(value: g, max: 255, onChanged: (v) => setState(() => g = v)),
          Slider(value: b, max: 255, onChanged: (v) => setState(() => b = v)),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, argb), child: const Text('OK')),
      ],
    );
  }
}
