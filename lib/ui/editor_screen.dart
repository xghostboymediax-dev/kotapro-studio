import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';
import '../core/kp_limits.dart';
import '../core/prefs/app_prefs.dart';
import '../models/tools.dart';
import '../state/editor_controller.dart';
import 'dialogs/layer_style_dialog.dart';
import 'panels/animation_panel.dart';
import 'panels/brushes_panel.dart';
import 'panels/layers_panel.dart';
import 'panels/photo_panel.dart';
import 'panels/reference_3d.dart';
import 'panels/styles_panel.dart';
import 'widgets/compact_controls.dart';
import 'widgets/file_drop_region.dart';
import 'widgets/kota_canvas.dart';
import 'widgets/ps_menu_bar.dart';
import 'widgets/tool_rail.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.controller});

  final EditorController controller;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  int studioTab = 0;

  EditorController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_onChange);
    c.refreshDisplay();
    if (kIsWeb) {
      unawaited(BrowserContextMenu.disableContextMenu());
    }
  }

  @override
  void dispose() {
    if (kIsWeb) {
      unawaited(BrowserContextMenu.enableContextMenu());
    }
    c.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final simple = c.workspace == WorkspaceMode.simple;
    final photo = c.workspace == WorkspaceMode.photo;
    final rail = ToolRail(controller: c, simple: simple);
    final canvas = Stack(
      children: [
        KotaCanvas(controller: c),
        ReferenceWindow(controller: c),
        if (c.show3d)
          Align(
            alignment: Alignment.bottomLeft,
            child: SizedBox(
              width: 280,
              height: 260,
              child: Card(
                child: Reference3D(fullQuality: c.limits.enableFull3d),
              ),
            ),
          ),
      ],
    );

    final sidePanel = _studioSidePanel();

    final body = photo
        ? Row(
            children: [
              rail,
              Expanded(child: canvas),
              SizedBox(width: 268, child: PhotoPanel(controller: c)),
            ],
          )
        : simple
            ? Row(
                children: [
                  if (c.prefs.toolbarSide == ToolbarSide.left) rail,
                  Expanded(child: canvas),
                  if (c.prefs.toolbarSide == ToolbarSide.right) rail,
                ],
              )
            : Row(
                children: [
                  if (c.prefs.toolbarSide == ToolbarSide.left) rail,
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(child: canvas),
                        if (c.showTimeline) SizedBox(height: 180, child: AnimationPanel(controller: c)),
                      ],
                    ),
                  ),
                  if (sidePanel != null) SizedBox(width: 268, child: sidePanel),
                  if (c.prefs.toolbarSide == ToolbarSide.right) rail,
                ],
              );

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true): c.undoOnce,
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true): c.undoOnce,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true, shift: true): c.redoOnce,
        const SingleActivator(LogicalKeyboardKey.keyY, control: true): c.redoOnce,
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): c.saveProject,
        const SingleActivator(LogicalKeyboardKey.keyA, control: true): c.selectAll,
        const SingleActivator(LogicalKeyboardKey.keyD, control: true): c.deselect,
        const SingleActivator(LogicalKeyboardKey.keyT, control: true): () {
          c.transformActiveLayer(scaleX: 1, scaleY: 1);
        },
        const SingleActivator(LogicalKeyboardKey.keyB): () => c.setTool(KotaTool.brush),
        const SingleActivator(LogicalKeyboardKey.keyE): () => c.setTool(KotaTool.eraser),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(40),
            child: PsMenuBar(
              controller: c,
              onToggleTimeline: () {
                c.showTimeline = !c.showTimeline;
                c.touch();
              },
            ),
          ),
          body: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(c.prefs.uiScale)),
            child: FileDropRegion(
              onDrop: (bytes, name) => c.importBytes(bytes, filename: name),
              child: body,
            ),
          ),
          bottomNavigationBar: simple
              ? BottomAppBar(
                  child: Row(
                    children: [
                      IconButton(onPressed: () => setState(() => studioTab = 0), icon: const Icon(Icons.layers)),
                      Expanded(child: Text(c.status, overflow: TextOverflow.ellipsis)),
                      Flexible(
                        child: Text(
                          '${c.document.width}×${c.document.height}  ${kKpLite ? KotaBrand.liteName : KotaBrand.studioName}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                )
              : null,
          floatingActionButton: simple
              ? FloatingActionButton.extended(
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) => SafeArea(
                        child: SizedBox(
                          height: MediaQuery.of(context).size.height * 0.7,
                          child: BrushesPanel(controller: c),
                        ),
                      ),
                    );
                  },
                  label: const Text('Brushes'),
                  icon: const Icon(Icons.brush),
                )
              : null,
        ),
      ),
    );
  }

  Widget? _studioSidePanel() {
    final tabs = <(int, String, IconData, Widget)>[
      if (c.showLayersPanel) (0, 'Layers', Icons.layers, LayersPanel(controller: c, onOpenStyles: _openStyles)),
      if (c.showBrushesPanel) (1, 'Brushes', Icons.brush, BrushesPanel(controller: c)),
      (2, 'Styles', Icons.auto_awesome, StylesPanel(controller: c, onOpenDialog: _openStyles)),
      if (c.showAdjustmentsPanel) (3, 'Photo', Icons.tune, PhotoPanel(controller: c)),
      if (c.showColorPanel) (4, 'Color', Icons.palette, _colorPanel()),
      if (c.showAssetsPanel) (5, 'Assets', Icons.inventory_2, _assetsPanel()),
    ];
    if (tabs.isEmpty) return null;
    if (!tabs.any((t) => t.$1 == studioTab)) {
      studioTab = tabs.first.$1;
    }
    final current = tabs.firstWhere((t) => t.$1 == studioTab, orElse: () => tabs.first);
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        children: [
          CompactDockTabBar(
            tabs: [
              for (final tab in tabs) CompactDockTab(id: tab.$1, icon: tab.$3, label: tab.$2),
            ],
            selectedId: studioTab,
            onSelected: (id) => setState(() => studioTab = id),
          ),
          _toolOptionsStrip(),
          Expanded(child: current.$4),
        ],
      ),
    );
  }

  Widget _toolOptionsStrip() {
    final selecting = c.tool == KotaTool.selectRect || c.tool == KotaTool.selectLasso || c.selection != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 4),
      child: Column(
        children: [
          CompactSliderRow(
            label: 'Size',
            value: c.brush.size,
            min: 1,
            max: 128,
            onChanged: (v) {
              c.brush.size = v;
              c.touch();
            },
          ),
          if (selecting)
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                CompactToggleChip(label: 'All', tooltip: 'Select All', selected: false, onSelected: (_) => c.selectAll()),
                CompactToggleChip(label: 'None', tooltip: 'Deselect', selected: c.selection == null, onSelected: (_) => c.deselect()),
                CompactToggleChip(label: 'Inverse', tooltip: 'Inverse Selection', selected: false, onSelected: (_) => c.invertSelection()),
                CompactToggleChip(label: 'Rect', tooltip: 'Rectangle select', selected: c.tool == KotaTool.selectRect, onSelected: (_) => c.setTool(KotaTool.selectRect)),
                CompactToggleChip(label: 'Lasso', tooltip: 'Lasso select', selected: c.tool == KotaTool.selectLasso, onSelected: (_) => c.setTool(KotaTool.selectLasso)),
              ],
            ),
        ],
      ),
    );
  }

  void _openStyles() {
    showLayerStyleDialog(context, c);
  }

  Widget _colorPanel() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      children: [
        const Text('Foreground', style: TextStyle(fontSize: 11)),
        Container(height: 18, color: Color(c.color)),
        CompactSliderRow(
          label: 'R',
          value: ((c.color >> 16) & 0xFF).toDouble(),
          min: 0,
          max: 255,
          onChanged: (v) {
            c.color = (c.color & 0xFF00FFFF) | (v.round() << 16);
            c.touch();
          },
        ),
        CompactSliderRow(
          label: 'G',
          value: ((c.color >> 8) & 0xFF).toDouble(),
          min: 0,
          max: 255,
          onChanged: (v) {
            c.color = (c.color & 0xFFFF00FF) | (v.round() << 8);
            c.touch();
          },
        ),
        CompactSliderRow(
          label: 'B',
          value: (c.color & 0xFF).toDouble(),
          min: 0,
          max: 255,
          onChanged: (v) {
            c.color = (c.color & 0xFFFFFF00) | v.round();
            c.touch();
          },
        ),
      ],
    );
  }

  Widget _assetsPanel() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
      children: [
        CompactIconAction(tooltip: 'Import image onto canvas', icon: Icons.image, label: 'Import', onPressed: c.importFile),
        CompactIconAction(tooltip: 'Reference image', icon: Icons.photo, label: 'Reference', onPressed: c.importReference),
      ],
    );
  }
}
