import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../models/blend_mode.dart';
import '../../models/layer_style.dart';
import '../../state/editor_controller.dart';
import '../dialogs/color_picker_dialog.dart';
import '../widgets/ps_color_picker.dart';
import '../dialogs/editor_dialogs.dart';
import '../dialogs/layer_style_dialog.dart';
import '../dialogs/retouch_studio_dialog.dart';
import '../widgets/compact_controls.dart';
import '../widgets/ps_chrome.dart';
import '../widgets/ps_context_menu.dart';
import 'brushes_panel.dart';

class PsStudioDock extends StatefulWidget {
  const PsStudioDock({super.key, required this.controller});

  final EditorController controller;

  @override
  State<PsStudioDock> createState() => _PsStudioDockState();
}

class _PsStudioDockState extends State<PsStudioDock> {
  int colorTab = 0;
  int midTab = 0;
  int layerTab = 0;
  bool colorOpen = true;
  bool midOpen = true;
  bool layersOpen = true;
  String? flyout;
  String? renamingId;
  final rename = TextEditingController();

  EditorController get c => widget.controller;

  @override
  void dispose() {
    rename.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: PsChrome.panel(dark),
      child: SizedBox(
        width: 278,
        child: Row(
          children: [
            _strip(dark),
            Expanded(
              child: Column(
                children: [
                  _section(
                    dark: dark,
                    open: colorOpen,
                    onToggle: () => setState(() => colorOpen = !colorOpen),
                    tabs: const ['Color', 'Swatches'],
                    selected: colorTab,
                    onTab: (i) => setState(() {
                      colorTab = i;
                      colorOpen = true;
                    }),
                    height: colorOpen ? 236 : 24,
                    child: colorTab == 0
                        ? ListenableBuilder(
                            listenable: c.colorListenable,
                            builder: (context, _) => _colorBody(),
                          )
                        : _swatchesBody(),
                  ),
                  _section(
                    dark: dark,
                    open: midOpen,
                    onToggle: () => setState(() => midOpen = !midOpen),
                    tabs: const ['Libraries', 'Adjustments', 'Styles'],
                    selected: midTab,
                    onTab: (i) => setState(() {
                      midTab = i;
                      midOpen = true;
                    }),
                    height: midOpen ? 148 : 24,
                    child: midTab == 0
                        ? BrushesPanel(controller: c, compact: true)
                        : midTab == 1
                            ? _adjustmentsBody()
                            : _stylesBody(),
                  ),
                  Expanded(
                    child: _section(
                      dark: dark,
                      open: layersOpen,
                      onToggle: () => setState(() => layersOpen = !layersOpen),
                      tabs: const ['Layers', 'Channels', 'Paths'],
                      selected: layerTab,
                      onTab: (i) => setState(() {
                        layerTab = i;
                        layersOpen = true;
                      }),
                      expand: true,
                      child: layerTab == 0
                          ? _layersBody(dark)
                          : layerTab == 1
                              ? _channelsBody()
                              : _pathsBody(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _strip(bool dark) {
    Widget icon(String id, IconData data, String tooltip) {
      return IconButton(
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 28, height: 28),
        onPressed: () => setState(() => flyout = flyout == id ? null : id),
        icon: Icon(data, size: 15, color: PsChrome.ink(dark)),
      );
    }

    return Container(
      width: 28,
      color: PsChrome.bar(dark),
      child: Column(
        children: [
          icon('history', Icons.history, 'History'),
          icon('brushes', Icons.brush, 'Brushes'),
          icon('retouch', Icons.face_retouching_natural, 'Facetune Retouch Studio'),
          icon('props', Icons.tune, 'Properties'),
          if (flyout != null)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Text(
                  flyout == 'history'
                      ? '${c.undo.undoCount}'
                      : flyout == 'brushes'
                          ? 'B'
                          : flyout == 'retouch'
                              ? 'Fx'
                              : 'P',
                  style: TextStyle(fontSize: 9, color: PsChrome.muted(dark)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _section({
    required bool dark,
    required bool open,
    required VoidCallback onToggle,
    required List<String> tabs,
    required int selected,
    required ValueChanged<int> onTab,
    required Widget child,
    double? height,
    bool expand = false,
  }) {
    final body = Column(
      children: [
        SizedBox(
          height: 24,
          child: Row(
            children: [
              InkWell(
                onTap: onToggle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(open ? Icons.expand_more : Icons.chevron_right, size: 14),
                ),
              ),
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTab(i),
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                      color: selected == i ? PsChrome.raised(dark) : Colors.transparent,
                      child: Text(
                        tabs[i],
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: selected == i ? FontWeight.w700 : FontWeight.w500,
                          color: PsChrome.ink(dark),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (open) Expanded(child: child),
      ],
    );
    final framed = DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: PsChrome.border(dark)))),
      child: body,
    );
    if (expand) return framed;
    return SizedBox(height: height, child: framed);
  }

  Widget _colorBody() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
      child: PsColorPicker(
        color: c.color,
        backgroundColor: c.backgroundColor,
        onChanged: c.setForeground,
        onBackgroundTap: () async {
          final next = await showColorPickerDialog(
            context,
            initial: c.backgroundColor,
            background: c.color,
            title: 'Background Color',
          );
          if (next != null) c.setBackground(next);
        },
      ),
    );
  }

  Widget _swatchesBody() {
    final swatches = <int>[...kPhotoshopSwatches, ...c.customSwatches];
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Tooltip(
            message: 'Add current foreground',
            child: InkWell(
              key: const ValueKey('add-swatch'),
              onTap: c.addCustomSwatch,
              child: const Padding(
                padding: EdgeInsets.fromLTRB(0, 2, 8, 0),
                child: Icon(Icons.add, size: 14),
              ),
            ),
          ),
        ),
        Expanded(
          child: RepaintBoundary(
            child: GridView.builder(
            padding: const EdgeInsets.all(6),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 8,
              mainAxisSpacing: 3,
              crossAxisSpacing: 3,
            ),
            itemCount: swatches.length,
            itemBuilder: (context, index) {
              final color = swatches[index];
              return Tooltip(
                message: colorToHex(color),
                child: GestureDetector(
                  onTap: () => c.setForeground(color),
                  onSecondaryTap: () => c.setBackground(color),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Color(color),
                      border: Border.all(color: const Color(0xFF1E1E1E)),
                    ),
                  ),
                ),
              );
            },
          ),
          ),
        ),
      ],
    );
  }

  Widget _adjustmentsBody() {
    Widget chip(String label, VoidCallback onTap) {
      return CompactToggleChip(label: label, selected: false, onSelected: (_) => onTap());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(6),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          chip('Levels', () => showAdjustmentDialog(context, c, AdjustmentKind.levels)),
          chip('Curves', () => showAdjustmentDialog(context, c, AdjustmentKind.curves)),
          chip('Hue/Sat', () => showAdjustmentDialog(context, c, AdjustmentKind.hueSat)),
          chip('Balance', () => showAdjustmentDialog(context, c, AdjustmentKind.colorBalance)),
          chip('B&W', c.applyDesaturate),
          chip('Invert', c.applyInvert),
          chip('Clarify', () => showAdjustmentDialog(context, c, AdjustmentKind.clarify)),
          chip('Retouch', () => showRetouchStudioDialog(context, c)),
        ],
      ),
    );
  }

  Widget _stylesBody() {
    const presets = <(String, LayerStyleKind)>[
      ('Shadow', LayerStyleKind.dropShadow),
      ('Glow', LayerStyleKind.outerGlow),
      ('Bevel', LayerStyleKind.bevelEmboss),
      ('Stroke', LayerStyleKind.stroke),
      ('Texture', LayerStyleKind.texture),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(6),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final preset in presets)
            CompactToggleChip(
              label: preset.$1,
              selected: false,
              onSelected: (_) {
                for (final style in c.document.activeLayer.styles) {
                  if (style.kind == preset.$2) style.enabled = true;
                }
                c.refreshDisplay(chrome: false);
              },
            ),
          CompactIconAction(
            tooltip: 'Layer Style',
            icon: Icons.auto_awesome,
            label: 'fx',
            onPressed: () => showLayerStyleDialog(context, c),
          ),
        ],
      ),
    );
  }

  Widget _layersBody(bool dark) {
    final layer = c.document.activeLayer;
    final layers = c.document.layers;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 2),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButton<KotaBlendMode>(
                      isExpanded: true,
                      isDense: true,
                      value: layer.blendMode,
                      items: KotaBlendMode.values
                          .map((m) => DropdownMenuItem(value: m, child: Text(m.label, style: const TextStyle(fontSize: 11))))
                          .toList(),
                      onChanged: (mode) {
                        if (mode == null) return;
                        layer.blendMode = mode;
                        c.refreshDisplay(chrome: false);
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 72,
                    child: _percentField('Opacity', layer.opacity, (v) {
                      layer.opacity = v;
                      c.refreshDisplay(chrome: false);
                    }),
                  ),
                ],
              ),
              Row(
                children: [
                  _lock(Icons.opacity, 'Lock transparent pixels', layer.lockTransparent, () {
                    layer.lockTransparent = !layer.lockTransparent;
                    c.touch();
                  }),
                  _lock(Icons.brush, 'Lock image pixels', layer.lockPixels, () {
                    layer.lockPixels = !layer.lockPixels;
                    c.touch();
                  }),
                  _lock(Icons.open_with, 'Lock position', layer.lockPosition, () {
                    layer.lockPosition = !layer.lockPosition;
                    c.touch();
                  }),
                  _lock(Icons.lock, 'Lock all', layer.locked, () {
                    layer.locked = !layer.locked;
                    c.touch();
                  }),
                  Expanded(
                    child: _percentField('Fill', layer.fill, (v) {
                      layer.fill = v;
                      c.refreshDisplay(chrome: false);
                    }),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: layers.length,
            itemBuilder: (context, index) {
              final layerIndex = layers.length - 1 - index;
              final item = layers[layerIndex];
              final selected = layerIndex == c.document.activeLayerIndex;
              final renaming = renamingId == item.id;
              return GestureDetector(
                onSecondaryTapDown: (details) {
                  unawaited(showLayerContextMenu(
                    context: context,
                    controller: c,
                    globalPosition: details.globalPosition,
                    layerIndex: layerIndex,
                  ));
                },
                onDoubleTap: () {
                  c.selectLayer(layerIndex);
                  showLayerStyleDialog(context, c);
                },
                child: Container(
                  height: 28,
                  color: selected ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.16) : Colors.transparent,
                  child: Row(
                    children: [
                      CompactIconAction(
                        tooltip: item.visible ? 'Hide layer' : 'Show layer',
                        icon: item.visible ? Icons.visibility : Icons.visibility_off,
                        onPressed: () {
                          item.visible = !item.visible;
                          c.refreshDisplay(chrome: false);
                        },
                      ),
                      GestureDetector(
                        key: ValueKey('layer-thumb-${item.id}'),
                        onDoubleTap: () {
                          c.selectLayer(layerIndex);
                          showLayerStyleDialog(context, c);
                        },
                        child: Container(
                          width: 22,
                          height: 18,
                          margin: const EdgeInsets.only(right: 4),
                          decoration: BoxDecoration(
                            color: PsChrome.raised(dark),
                            border: Border.all(color: PsChrome.border(dark)),
                          ),
                          child: c.layerCache.thumbFor(item.id) == null
                              ? null
                              : RawImage(
                                  image: c.layerCache.thumbFor(item.id),
                                  fit: BoxFit.cover,
                                  filterQuality: FilterQuality.none,
                                ),
                        ),
                      ),
                      Expanded(
                        child: renaming
                            ? TextField(
                                controller: rename,
                                autofocus: true,
                                style: const TextStyle(fontSize: 11),
                                onSubmitted: (value) {
                                  c.selectLayer(layerIndex);
                                  c.renameLayer(value.trim().isEmpty ? item.name : value.trim());
                                  setState(() => renamingId = null);
                                },
                              )
                            : GestureDetector(
                                key: ValueKey('layer-name-${item.id}'),
                                onTap: () => c.selectLayer(layerIndex),
                                onDoubleTap: () {
                                  c.selectLayer(layerIndex);
                                  rename.text = item.name;
                                  setState(() => renamingId = item.id);
                                },
                                child: Text(item.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                              ),
                      ),
                      if (item.styles.any((s) => s.enabled))
                        GestureDetector(
                          onTap: () {
                            c.selectLayer(layerIndex);
                            showLayerStyleDialog(context, c);
                          },
                          onDoubleTap: () {
                            c.selectLayer(layerIndex);
                            showLayerStyleDialog(context, c);
                          },
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Text('fx', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(
          height: 26,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              CompactIconAction(tooltip: 'Link layers', icon: Icons.link, onPressed: () {}),
              CompactIconAction(tooltip: 'Layer Style', icon: Icons.auto_awesome, label: 'fx', onPressed: () => showLayerStyleDialog(context, c)),
              CompactIconAction(tooltip: 'Add Mask', icon: Icons.texture, onPressed: c.addLayerMask),
              CompactIconAction(
                tooltip: 'Adjustment',
                icon: Icons.tune,
                onPressed: () => showAdjustmentDialog(context, c, AdjustmentKind.levels),
              ),
              CompactIconAction(tooltip: 'New Group', icon: Icons.folder_outlined, onPressed: c.addGroup),
              CompactIconAction(tooltip: 'New Layer', icon: Icons.add, onPressed: c.addLayer),
              CompactIconAction(tooltip: 'Delete', icon: Icons.delete_outline, onPressed: c.deleteLayer),
            ],
          ),
        ),
      ],
    );
  }

  Widget _channelsBody() {
    return ListView(
      padding: const EdgeInsets.all(6),
      children: const [
        Text('RGB', style: TextStyle(fontSize: 11)),
        Text('Red', style: TextStyle(fontSize: 11)),
        Text('Green', style: TextStyle(fontSize: 11)),
        Text('Blue', style: TextStyle(fontSize: 11)),
      ],
    );
  }

  Widget _pathsBody() {
    final vectors = c.document.activeLayer.vectors;
    if (vectors.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(8),
        child: Text('No paths', style: TextStyle(fontSize: 11)),
      );
    }
    return ListView(
      children: [
        for (final path in vectors) Text(path.kind, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  Widget _percentField(String label, double value, ValueChanged<double> onChanged) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 10)),
        Expanded(
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 2,
              overlayShape: SliderComponentShape.noOverlay,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
            ),
            child: Slider(value: value.clamp(0, 1), onChanged: onChanged),
          ),
        ),
      ],
    );
  }

  Widget _lock(IconData icon, String tooltip, bool selected, VoidCallback onTap) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 22, height: 22),
      onPressed: onTap,
      icon: Icon(icon, size: 13, color: selected ? Theme.of(context).colorScheme.primary : null),
    );
  }
}
