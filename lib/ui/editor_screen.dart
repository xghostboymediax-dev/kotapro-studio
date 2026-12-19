import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';
import '../core/kp_limits.dart';
import '../core/prefs/app_prefs.dart';
import '../models/tools.dart';
import '../state/editor_controller.dart';
import 'dialogs/editor_dialogs.dart';
import 'panels/animation_panel.dart';
import 'panels/brushes_panel.dart';
import 'panels/photo_panel.dart';
import 'panels/ps_studio_dock.dart';
import 'panels/reference_3d.dart';
import 'widgets/file_drop_region.dart';
import 'widgets/kota_canvas.dart';
import 'widgets/ps_document_tabs.dart';
import 'widgets/ps_menu_bar.dart';
import 'widgets/ps_options_bar.dart';
import 'widgets/ps_rulers.dart';
import 'widgets/ps_status_bar.dart';
import 'widgets/tool_rail.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.controller});

  final EditorController controller;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  EditorController get c => widget.controller;

  @override
  void initState() {
    super.initState();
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => _buildWorkspace(context),
    );
  }

  Widget _buildWorkspace(BuildContext context) {
    final simple = c.workspace == WorkspaceMode.simple;
    final photo = c.workspace == WorkspaceMode.photo;
    final studio = c.workspace == WorkspaceMode.studio;
    final rail = RepaintBoundary(child: ToolRail(controller: c, simple: simple));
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

    final canvasBody = c.showRulers
        ? Column(
            children: [
              Row(
                children: [
                  PsRulerCorner(controller: c),
                  Expanded(child: PsHorizontalRuler(controller: c)),
                ],
              ),
              Expanded(
                child: Row(
                  children: [
                    PsVerticalRuler(controller: c),
                    Expanded(child: canvas),
                  ],
                ),
              ),
            ],
          )
        : canvas;

    final canvasColumn = Column(
      children: [
        if (studio)
          RepaintBoundary(
            child: ListenableBuilder(
              listenable: Listenable.merge(<Listenable>[c, c.viewListenable]),
              builder: (context, _) => PsDocumentTabs(controller: c, onNewTab: () => _newTab(context)),
            ),
          ),
        Expanded(child: canvasBody),
        if (studio && c.showTimeline) SizedBox(height: 180, child: AnimationPanel(controller: c)),
      ],
    );

    final body = photo
        ? Row(
            children: [
              rail,
              Expanded(child: canvasColumn),
              SizedBox(width: 268, child: PhotoPanel(controller: c)),
            ],
          )
        : simple
            ? Row(
                children: [
                  if (c.prefs.toolbarSide == ToolbarSide.left) rail,
                  Expanded(child: canvasColumn),
                  if (c.prefs.toolbarSide == ToolbarSide.right) rail,
                ],
              )
            : Row(
                children: [
                  if (c.prefs.toolbarSide == ToolbarSide.left) rail,
                  Expanded(child: canvasColumn),
                  RepaintBoundary(
                    child: ListenableBuilder(
                      listenable: Listenable.merge(<Listenable>[c, c.layerUiListenable]),
                      builder: (context, _) => PsStudioDock(controller: c),
                    ),
                  ),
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
        const SingleActivator(LogicalKeyboardKey.keyV): () => c.setTool(KotaTool.move),
        const SingleActivator(LogicalKeyboardKey.keyM): () => c.setTool(KotaTool.selectRect),
        const SingleActivator(LogicalKeyboardKey.keyC): () => c.setTool(KotaTool.crop),
        const SingleActivator(LogicalKeyboardKey.keyL): () => c.setTool(KotaTool.selectLasso),
        const SingleActivator(LogicalKeyboardKey.keyH): () => c.setTool(KotaTool.hand),
        const SingleActivator(LogicalKeyboardKey.keyZ): () => c.setTool(KotaTool.zoom),
        const SingleActivator(LogicalKeyboardKey.keyT): () => c.setTool(KotaTool.text),
        const SingleActivator(LogicalKeyboardKey.keyD): c.resetDefaultColors,
        const SingleActivator(LogicalKeyboardKey.keyX): c.swapColors,
        const SingleActivator(LogicalKeyboardKey.keyR, control: true): c.toggleRulers,
        const SingleActivator(LogicalKeyboardKey.keyR, meta: true): c.toggleRulers,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Column(
            children: [
              RepaintBoundary(
                child: PsMenuBar(
                  controller: c,
                  onToggleTimeline: () {
                    c.showTimeline = !c.showTimeline;
                    c.touch();
                  },
                ),
              ),
              if (studio)
                RepaintBoundary(
                  child: ListenableBuilder(
                    listenable: Listenable.merge(<Listenable>[c, c.brushListenable, c.colorListenable]),
                    builder: (context, _) => PsOptionsBar(controller: c),
                  ),
                ),
              Expanded(
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(c.prefs.uiScale)),
                  child: FileDropRegion(
                    onDrop: (bytes, name) => c.importBytes(bytes, filename: name),
                    child: body,
                  ),
                ),
              ),
              if (studio)
                RepaintBoundary(
                  child: ListenableBuilder(
                    listenable: Listenable.merge(<Listenable>[c, c.viewListenable]),
                    builder: (context, _) => PsStatusBar(controller: c),
                  ),
                ),
            ],
          ),
          bottomNavigationBar: simple
              ? BottomAppBar(
                  child: Row(
                    children: [
                      IconButton(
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
                        icon: const Icon(Icons.layers),
                      ),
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

  Future<void> _newTab(BuildContext context) async {
    final result = await showNewDocumentDialog(context, c);
    if (result == null) return;
    c.openNewDocumentTab(
      width: result.width,
      height: result.height,
      dpi: result.dpi,
      ppi: result.dpi,
      background: result.background,
      name: result.name,
      pixelScale: result.pixelScale,
    );
  }

}
