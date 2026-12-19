import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';
import '../core/kp_limits.dart';
import '../core/prefs/app_prefs.dart';
import '../io/image_codec.dart';
import '../models/tools.dart';
import '../state/editor_controller.dart';
import 'panels/animation_panel.dart';
import 'panels/brushes_panel.dart';
import 'panels/layers_panel.dart';
import 'panels/photo_panel.dart';
import 'panels/preferences_panel.dart';
import 'panels/reference_3d.dart';
import 'panels/styles_panel.dart';
import 'widgets/file_drop_region.dart';
import 'widgets/kota_canvas.dart';
import 'widgets/tool_rail.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.controller});

  final EditorController controller;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  int studioTab = 0;
  bool showTimeline = false;

  EditorController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_onChange);
    c.refreshDisplay();
  }

  @override
  void dispose() {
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

    final body = photo
        ? Row(
            children: [
              rail,
              Expanded(child: canvas),
              SizedBox(width: 320, child: PhotoPanel(controller: c)),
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
                        if (showTimeline) SizedBox(height: 180, child: AnimationPanel(controller: c)),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 300,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Wrap(
                            spacing: 4,
                            children: [
                              ChoiceChip(label: const Text('Layers'), selected: studioTab == 0, onSelected: (_) => setState(() => studioTab = 0)),
                              ChoiceChip(label: const Text('Brushes'), selected: studioTab == 1, onSelected: (_) => setState(() => studioTab = 1)),
                              ChoiceChip(label: const Text('Styles'), selected: studioTab == 2, onSelected: (_) => setState(() => studioTab = 2)),
                              ChoiceChip(label: const Text('Photo'), selected: studioTab == 3, onSelected: (_) => setState(() => studioTab = 3)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: studioTab == 0
                              ? LayersPanel(controller: c)
                              : studioTab == 1
                                  ? BrushesPanel(controller: c)
                                  : studioTab == 2
                                      ? StylesPanel(controller: c)
                                      : PhotoPanel(controller: c),
                        ),
                      ],
                    ),
                  ),
                  if (c.prefs.toolbarSide == ToolbarSide.right) rail,
                ],
              );

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true): c.undoOnce,
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true): c.undoOnce,
        const SingleActivator(LogicalKeyboardKey.keyY, control: true): c.redoOnce,
        const SingleActivator(LogicalKeyboardKey.keyB): () => c.setTool(KotaTool.brush),
        const SingleActivator(LogicalKeyboardKey.keyE): () => c.setTool(KotaTool.eraser),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: Text(c.limits.productName),
            actions: [
              ModeSwitcher(controller: c),
              IconButton(tooltip: 'Undo', onPressed: c.undoOnce, icon: const Icon(Icons.undo)),
              IconButton(tooltip: 'Redo', onPressed: c.redoOnce, icon: const Icon(Icons.redo)),
              PopupMenuButton<String>(
                onSelected: (v) {
                  switch (v) {
                    case 'save':
                      c.saveProject();
                      break;
                    case 'saveas':
                      c.saveProjectAs();
                      break;
                    case 'open':
                      c.openProject();
                      break;
                    case 'export':
                      _exportDialog();
                      break;
                    case 'new':
                      _newCanvas();
                      break;
                    case 'import':
                      c.importFile();
                      break;
                    case 'reference':
                      c.importReference();
                      break;
                    case '3d':
                      c.show3d = !c.show3d;
                      c.touch();
                      break;
                    case 'timeline':
                      setState(() => showTimeline = !showTimeline);
                      break;
                    case 'texture':
                      _textureDialog();
                      break;
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'new', child: Text('New canvas')),
                  PopupMenuItem(value: 'open', child: Text('Open / Import…')),
                  PopupMenuItem(value: 'import', child: Text('Import onto canvas…')),
                  PopupMenuItem(value: 'save', child: Text('Save .kdp')),
                  PopupMenuItem(value: 'saveas', child: Text('Save As .kdp…')),
                  PopupMenuItem(value: 'export', child: Text('Export…')),
                  PopupMenuItem(value: 'reference', child: Text('Reference image')),
                  PopupMenuItem(value: 'texture', child: Text('Photo-to-texture brush')),
                  PopupMenuItem(value: '3d', child: Text('3D reference')),
                  PopupMenuItem(value: 'timeline', child: Text('Animation timeline')),
                ],
              ),
              IconButton(
                tooltip: 'Preferences',
                onPressed: () {
                  showDialog<void>(
                    context: context,
                    builder: (context) => PreferencesPanel(
                      prefs: c.prefs,
                      onClose: () => Navigator.pop(context),
                    ),
                  );
                },
                icon: const Icon(Icons.settings),
              ),
            ],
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
                      Text('${c.document.width}×${c.document.height}  ${kKpLite ? KotaBrand.liteName : KotaBrand.studioName}'),
                    ],
                  ),
                )
              : null,
          floatingActionButton: simple
              ? FloatingActionButton.extended(
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: context,
                      builder: (context) => SizedBox(height: 420, child: BrushesPanel(controller: c)),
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

  Future<void> _newCanvas() async {
    final limits = c.limits;
    final w = TextEditingController(text: '${c.document.width}');
    final h = TextEditingController(text: '${c.document.height}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New canvas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Cap ${limits.maxCanvasPixels} pixels'),
            TextField(controller: w, decoration: const InputDecoration(labelText: 'Width')),
            TextField(controller: h, decoration: const InputDecoration(labelText: 'Height')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Create')),
        ],
      ),
    );
    if (ok == true) {
      c.newDocument(int.tryParse(w.text) ?? 1280, int.tryParse(h.text) ?? 720);
    }
  }

  Future<void> _textureDialog() async {
    final bytes = await c.files.pickBytes(extensions: ImageCodec.importExtensions);
    if (bytes == null) return;
    final stamp = c.textureFromBytes(bytes);
    if (stamp == null) return;
    if (!mounted) return;
    final use = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Photo-to-texture brush'),
        content: Text('Extracted ${stamp.width}×${stamp.height} stamp. Save as reusable brush?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Use brush')),
        ],
      ),
    );
    if (use == true) {
      c.applyTexture(stamp);
    }
  }

  Future<void> _exportDialog() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Export'),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.pop(context, 'kdp'), child: const Text('KotaPro Document (.kdp)')),
          SimpleDialogOption(onPressed: () => Navigator.pop(context, 'psd'), child: const Text('Photoshop (.psd)')),
          SimpleDialogOption(onPressed: () => Navigator.pop(context, 'png'), child: const Text('PNG')),
          SimpleDialogOption(onPressed: () => Navigator.pop(context, 'jpg'), child: const Text('JPEG')),
          SimpleDialogOption(onPressed: () => Navigator.pop(context, 'webp'), child: const Text('WebP')),
          SimpleDialogOption(onPressed: () => Navigator.pop(context, 'tiff'), child: const Text('TIFF')),
          SimpleDialogOption(onPressed: () => Navigator.pop(context, 'bmp'), child: const Text('BMP')),
          SimpleDialogOption(onPressed: () => Navigator.pop(context, 'gif'), child: const Text('GIF (single or animated)')),
        ],
      ),
    );
    switch (choice) {
      case 'kdp':
        await c.saveProjectAs();
        break;
      case 'psd':
        await c.exportPsd();
        break;
      case 'png':
        await c.exportRaster(RasterExportFormat.png);
        break;
      case 'jpg':
        await c.exportRaster(RasterExportFormat.jpg);
        break;
      case 'webp':
        await c.exportRaster(RasterExportFormat.webp);
        break;
      case 'tiff':
        await c.exportRaster(RasterExportFormat.tiff);
        break;
      case 'bmp':
        await c.exportRaster(RasterExportFormat.bmp);
        break;
      case 'gif':
        await c.exportRaster(RasterExportFormat.gif);
        break;
    }
  }
}
