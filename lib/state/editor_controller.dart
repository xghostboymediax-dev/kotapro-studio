import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../brushes/brush_library.dart';
import '../core/aspect_ratio.dart';
import '../core/kp_limits.dart';
import '../core/pixel_scale.dart';
import '../core/ppi.dart';
import '../core/prefs/app_prefs.dart';
import '../engine/brush_engine.dart';
import '../engine/compositor.dart';
import '../engine/document_ops.dart';
import '../engine/filters.dart';
import '../engine/flood_fill.dart';
import '../engine/layer_cache.dart';
import '../engine/layer_styles.dart';
import '../engine/liquify.dart';
import '../engine/photo_engine.dart';
import '../engine/pixels.dart';
import '../engine/retouch.dart';
import '../engine/selection.dart';
import '../engine/shapes.dart';
import '../engine/texture_brush.dart';
import '../engine/undo_stack.dart';
import '../io/document_io.dart';
import '../io/file_gateway.dart';
import '../io/image_codec.dart';
import '../models/brush_preset.dart';
import '../models/document.dart';
import '../models/layer.dart';
import '../models/layer_style.dart';
import '../models/photo_settings.dart';
import '../models/tools.dart';

class EditorController extends ChangeNotifier {
  EditorController({
    required this.prefs,
    FileGateway? files,
    KotaDocument? document,
  })  : files = files ?? FileGateway(),
        document = document ??
            KotaDocument(
              width: TrackLimits.current.lite ? 1280 : 1920,
              height: TrackLimits.current.lite ? 800 : 1080,
            ),
        undo = UndoStack(limit: prefs.limits.undoSteps) {
    brush = BrushLibrary.presets.first.toSettings();
    selectedBrushId = BrushLibrary.presets.first.id;
    workspace = prefs.defaultMode;
    sessions.add(DocumentSession(this.document));
  }

  final AppPrefs prefs;
  final FileGateway files;
  KotaDocument document;
  final UndoStack undo;

  WorkspaceMode workspace = WorkspaceMode.studio;
  KotaTool tool = KotaTool.brush;
  ShapeKind shapeKind = ShapeKind.rectangle;
  GradientKind gradientKind = GradientKind.linear;
  SymmetryMode symmetry = SymmetryMode.none;
  LiquifyMode liquifyMode = LiquifyMode.push;
  RetouchKind retouchKind = RetouchKind.smooth;
  late BrushSettings brush;
  String selectedBrushId = '';
  int color = 0xFF000000;
  int backgroundColor = 0xFFFFFFFF;
  final List<int> customSwatches = <int>[];
  int colorB = 0xFFFF603B;
  bool autoSelectLayer = true;
  bool showTransformControls = false;
  double selectionFeather = 0;
  String textAlign = 'left';
  bool railTwoColumn = false;
  final List<DocumentSession> sessions = <DocumentSession>[];
  int activeSessionIndex = 0;
  double fillTolerance = 24;
  double liquifyRadius = 48;
  double liquifyStrength = 0.45;
  bool showGrid = false;
  bool showGuides = false;
  bool showRulers = false;
  AspectRatioLock cropLock = const AspectRatioLock.free();
  Rect? cropRect;
  Offset? _cropDragStart;
  MeasureUnit rulerUnit = MeasureUnit.px;
  bool showPrintBleed = false;
  bool showPerspective = false;
  bool showReference = false;
  bool show3d = false;
  bool onionSkin = true;
  bool playing = false;
  Offset perspectiveVanishing = const Offset(0.5, 0.35);
  Uint8List? selection;
  Uint8List? referenceImage;
  int referenceWidth = 0;
  int referenceHeight = 0;
  ui.Image? displayImage;
  ui.Image? onionPrev;
  ui.Image? onionNext;
  ui.Image? liveStrokeImage;
  int revision = 0;
  String status = 'Ready';
  final LayerImageCache layerCache = LayerImageCache();
  final ValueNotifier<int> canvasListenable = ValueNotifier<int>(0);
  final ValueNotifier<int> viewListenable = ValueNotifier<int>(0);
  final ValueNotifier<int> colorListenable = ValueNotifier<int>(0);
  final ValueNotifier<int> hoverListenable = ValueNotifier<int>(0);
  final ValueNotifier<int> liveStrokeListenable = ValueNotifier<int>(0);
  final ValueNotifier<int> brushListenable = ValueNotifier<int>(0);
  final ValueNotifier<int> layerUiListenable = ValueNotifier<int>(0);
  final ValueNotifier<int> cropListenable = ValueNotifier<int>(0);
  final ValueNotifier<int> overlayListenable = ValueNotifier<int>(0);
  Offset? hoverLocal;
  Offset? hoverDoc;
  Size canvasViewSize = Size.zero;
  final List<StrokePoint> _stroke = <StrokePoint>[];
  Offset? _dragStart;
  Uint8List? _beforeStroke;
  Uint8List? _liveOverlay;
  bool _liveOverlayStroke = false;
  bool _refreshing = false;
  bool _refreshQueued = false;
  bool _queuedChrome = true;
  Timer? _previewDebounce;
  void Function(Uint8List pixels)? _pendingPreview;
  int chromeRebuilds = 0;
  int canvasPaints = 0;
  bool _disposed = false;
  int _refreshGeneration = 0;
  bool textBold = false;
  bool textItalic = false;
  double textSize = 32;
  String pendingText = 'KotaPro';
  double viewScale = 1;
  Offset viewPan = Offset.zero;
  bool showLayersPanel = true;
  bool showBrushesPanel = true;
  bool showColorPanel = false;
  bool showAdjustmentsPanel = false;
  bool showTimeline = false;
  bool showAssetsPanel = false;
  Uint8List? clipboardPixels;
  int clipboardWidth = 0;
  int clipboardHeight = 0;
  List<LayerStyle>? copiedLayerStyles;
  Uint8List? _previewOriginal;
  Uint8List? liquifyOriginal;

  TrackLimits get limits => prefs.limits;

  void touch() {
    chromeRebuilds++;
    notifyListeners();
  }

  void notifyCanvas() {
    canvasPaints++;
    revision++;
    canvasListenable.value++;
  }

  void notifyView() => viewListenable.value++;
  void notifyColor() => colorListenable.value++;
  void notifyHover() => hoverListenable.value++;
  void notifyLiveStroke() => liveStrokeListenable.value++;
  void notifyBrush() => brushListenable.value++;
  void notifyLayerUi() => layerUiListenable.value++;
  void notifyCrop() => cropListenable.value++;
  void notifyOverlay() => overlayListenable.value++;

  bool get snapToPixel => document.snapToPixel;
  int get pixelScale => document.pixelScale;

  bool get nearestNeighborDisplay =>
      PixelScaleMath.nearestNeighbor(pixelScale: document.pixelScale, snapToPixel: document.snapToPixel);

  StrokePoint snapStroke(StrokePoint point) {
    if (!document.snapToPixel && document.pixelScale <= 1) {
      return point;
    }
    if (!document.snapToPixel) {
      return point;
    }
    final snapped = PixelScaleMath.snapPoint(
      x: point.x,
      y: point.y,
      scale: document.pixelScale,
      width: document.width,
      height: document.height,
    );
    return StrokePoint(snapped.x, snapped.y, pressure: point.pressure, tilt: point.tilt);
  }

  bool pixelGridVisible({required double screenPixelsPerDocPixel}) {
    return PixelScaleMath.overlayVisible(
      enabled: document.showPixelGrid,
      pixelScale: document.pixelScale,
      screenPixelsPerDocPixel: screenPixelsPerDocPixel,
    );
  }

  void togglePixelGrid() {
    document.showPixelGrid = !document.showPixelGrid;
    notifyOverlay();
    notifyView();
  }

  void toggleSnapToPixel() {
    document.snapToPixel = !document.snapToPixel;
    notifyOverlay();
    notifyView();
  }

  void setPixelScale(int scale) {
    document.pixelScale = PixelScaleMath.clampScale(scale);
    if (document.pixelScale > 1) {
      document.showPixelGrid = true;
      document.snapToPixel = true;
    }
    status = 'Pixel Scale ${PixelScaleMath.label(document.pixelScale)}';
    notifyOverlay();
    notifyView();
    touch();
  }

  void setCropLock(AspectRatioLock lock) {
    cropLock = lock;
    if (cropRect != null && lock.locked) {
      final box = AspectRatioMath.constrainCrop(
        startX: cropRect!.left.round(),
        startY: cropRect!.top.round(),
        endX: cropRect!.right.round(),
        endY: cropRect!.bottom.round(),
        canvasWidth: document.width,
        canvasHeight: document.height,
        lock: lock,
      );
      cropRect = Rect.fromLTWH(box.left.toDouble(), box.top.toDouble(), box.width.toDouble(), box.height.toDouble());
    }
    notifyCrop();
    notifyView();
  }

  void beginCropSession() {
    cropRect ??= Rect.fromLTWH(0, 0, document.width.toDouble(), document.height.toDouble());
    notifyCrop();
  }

  void applyCrop() {
    final rect = cropRect;
    if (rect == null) {
      return;
    }
    final fitted = limits.clampCanvas(rect.width.round(), rect.height.round());
    DocumentOps.crop(
      document,
      rect.left.round(),
      rect.top.round(),
      fitted.width,
      fitted.height,
    );
    cropRect = null;
    selection = null;
    layerCache.invalidateAll();
    status = PpiMath.documentSummary(document.width, document.height, document.ppi);
    notifyCrop();
    refreshDisplay();
  }

  void cancelCrop() {
    cropRect = null;
    notifyCrop();
  }

  bool get usesLiveStrokeOverlay =>
      tool == KotaTool.brush || tool == KotaTool.pencil || tool == KotaTool.airbrush;

  List<StrokePoint> get liveStrokePoints => List<StrokePoint>.unmodifiable(_stroke);

  Raster get composite {
    final raster = Compositor.composite(document);
    if (workspace == WorkspaceMode.photo) {
      PhotoEngine.apply(raster.pixels, document.width, document.height, document.photo);
    }
    return raster;
  }

  Future<void> refreshDisplay({bool chrome = true, bool invalidateActive = true}) async {
    if (_disposed) {
      return;
    }
    if (_refreshing) {
      _refreshQueued = true;
      _queuedChrome = _queuedChrome || chrome;
      return;
    }
    _refreshing = true;
    final generation = ++_refreshGeneration;
    try {
      if (invalidateActive && document.layers.isNotEmpty) {
        document.activeLayer.markDirty();
      }
      ui.Image? next;
      if (workspace == WorkspaceMode.photo) {
        final raster = composite;
        next = await decodeRgba(raster.premultiplied(), raster.width, raster.height);
      } else {
        await layerCache.ensure(document);
        next = await layerCache.flatten(document);
      }
      if (_disposed || generation != _refreshGeneration) {
        next?.dispose();
        return;
      }
      final previous = displayImage;
      displayImage = next;
      previous?.dispose();
      if (limits.flushLayerCaches) {
        onionPrev?.dispose();
        onionNext?.dispose();
        onionPrev = null;
        onionNext = null;
      }
      notifyCanvas();
      notifyLayerUi();
      if (chrome) {
        touch();
      }
    } finally {
      _refreshing = false;
      if (!_disposed && _refreshQueued) {
        final queuedChrome = _queuedChrome;
        _refreshQueued = false;
        _queuedChrome = true;
        unawaited(refreshDisplay(chrome: queuedChrome, invalidateActive: false));
      }
    }
  }

  void setWorkspace(WorkspaceMode mode) {
    workspace = mode;
    notifyListeners();
    refreshDisplay();
  }

  void setTool(KotaTool next) {
    tool = next;
    if (next == KotaTool.pencil) {
      brush.hardness = 1;
      brush.flow = 1;
      brush.spacing = 0.08;
    } else if (next == KotaTool.airbrush) {
      brush.hardness = 0.12;
      brush.flow = 0.35;
      brush.spacing = 0.12;
    }
    if (next == KotaTool.crop) {
      beginCropSession();
    }
    notifyListeners();
  }

  void swapColors() {
    final previous = color;
    color = backgroundColor;
    backgroundColor = previous;
    colorB = backgroundColor;
    notifyColor();
    notifyListeners();
  }

  void resetDefaultColors() {
    color = 0xFF000000;
    backgroundColor = 0xFFFFFFFF;
    colorB = backgroundColor;
    notifyColor();
    notifyListeners();
  }

  void setForeground(int value) {
    color = value;
    notifyColor();
  }

  void setBackground(int value) {
    backgroundColor = value;
    colorB = value;
    notifyColor();
  }

  void addCustomSwatch([int? value]) {
    final next = value ?? color;
    if (!customSwatches.contains(next)) {
      customSwatches.add(next);
      notifyListeners();
    }
  }

  void setZoomPercent(double percent) {
    viewScale = (percent / 100).clamp(0.1, 16);
    notifyView();
  }

  void setHover({Offset? local, Offset? doc, Size? viewSize}) {
    hoverLocal = local;
    hoverDoc = doc;
    if (viewSize != null) {
      canvasViewSize = viewSize;
    }
    notifyHover();
  }

  void clearHover() {
    hoverLocal = null;
    hoverDoc = null;
    notifyHover();
  }

  void toggleRulers() {
    showRulers = !showRulers;
    touch();
  }

  void setRulerUnit(MeasureUnit unit) {
    rulerUnit = unit;
    touch();
  }

  void setDocumentPpi(int value, {bool resample = false}) {
    final next = PpiMath.clampPpi(value);
    if (resample && next != document.ppi) {
      final sized = PpiMath.imageSizePixels(
        width: document.width,
        height: document.height,
        oldPpi: document.ppi,
        newPpi: next,
        resample: true,
      );
      final fitted = limits.clampCanvas(sized.width, sized.height);
      DocumentOps.resizeImage(document, fitted.width, fitted.height);
      layerCache.invalidateAll();
    }
    document.ppi = next;
    status = 'Resolution ${document.ppi} PPI';
    touch();
    refreshDisplay(chrome: false);
  }

  String get documentTabLabel {
    final zoom = (viewScale * 100).toStringAsFixed(viewScale * 100 == (viewScale * 100).roundToDouble() ? 0 : 2);
    return '${document.name}.kdp @ $zoom% (${document.activeLayer.name}, RGB/8)';
  }

  void _stashSession() {
    if (sessions.isEmpty) {
      sessions.add(DocumentSession(document, viewScale: viewScale, viewPan: viewPan));
      activeSessionIndex = 0;
      return;
    }
    sessions[activeSessionIndex]
      ..document = document
      ..viewScale = viewScale
      ..viewPan = viewPan;
  }

  void _activateSession(int index) {
    activeSessionIndex = index.clamp(0, sessions.length - 1);
    final session = sessions[activeSessionIndex];
    document = session.document;
    viewScale = session.viewScale;
    viewPan = session.viewPan;
    undo.clear();
    selection = null;
  }

  void openNewDocumentTab({
    int? width,
    int? height,
    int dpi = 72,
    int? ppi,
    int background = 0xFFF7F5EF,
    String? name,
    int pixelScale = 1,
  }) {
    _stashSession();
    final fitted = limits.clampCanvas(
      width ?? (limits.lite ? 1280 : 1920),
      height ?? (limits.lite ? 800 : 1080),
    );
    final untitled = sessions.where((s) => s.document.name.startsWith('Untitled')).length + 1;
    final doc = KotaDocument(
      width: fitted.width,
      height: fitted.height,
      ppi: PpiMath.clampPpi(ppi ?? dpi),
      backgroundColor: background,
      name: name ?? 'Untitled-$untitled',
      pixelScale: pixelScale,
      showPixelGrid: pixelScale > 1,
      snapToPixel: pixelScale > 1,
    );
    sessions.add(DocumentSession(doc));
    _activateSession(sessions.length - 1);
    status = 'New canvas ${fitted.width}×${fitted.height} @ ${dpi}dpi';
    notifyListeners();
    refreshDisplay();
  }

  void switchDocumentTab(int index) {
    if (index < 0 || index >= sessions.length || index == activeSessionIndex) return;
    _stashSession();
    _activateSession(index);
    status = 'Switched to ${document.name}';
    notifyListeners();
    refreshDisplay();
  }

  void closeDocumentTab(int index) {
    if (index < 0 || index >= sessions.length) return;
    _stashSession();
    sessions.removeAt(index);
    if (sessions.isEmpty) {
      final fitted = limits.clampCanvas(limits.lite ? 1280 : 1920, limits.lite ? 800 : 1080);
      final doc = KotaDocument(width: fitted.width, height: fitted.height, name: 'Untitled-1');
      sessions.add(DocumentSession(doc));
      _activateSession(0);
    } else {
      var next = activeSessionIndex;
      if (index < activeSessionIndex) {
        next = activeSessionIndex - 1;
      } else if (index == activeSessionIndex) {
        next = index.clamp(0, sessions.length - 1);
      }
      _activateSession(next);
    }
    status = 'Closed document';
    notifyListeners();
    refreshDisplay();
  }

  void selectBrush(BrushPreset preset) {
    selectedBrushId = preset.id;
    brush = preset.toSettings();
    notifyListeners();
  }

  void newDocument(int width, int height, {int dpi = 72, int? ppi, int backgroundColor = 0xFFF7F5EF, String name = 'Untitled', int pixelScale = 1}) {
    final fitted = limits.clampCanvas(width, height);
    document = KotaDocument(
      width: fitted.width,
      height: fitted.height,
      ppi: PpiMath.clampPpi(ppi ?? dpi),
      backgroundColor: backgroundColor,
      name: name,
      pixelScale: pixelScale,
      showPixelGrid: pixelScale > 1,
      snapToPixel: pixelScale > 1,
    );
    sessions
      ..clear()
      ..add(DocumentSession(document));
    activeSessionIndex = 0;
    undo.clear();
    selection = null;
    viewScale = 1;
    viewPan = Offset.zero;
    status = 'New canvas ${fitted.width}×${fitted.height} @ ${dpi}dpi';
    refreshDisplay();
  }

  void addLayer() {
    addLayerAbove();
  }

  void addLayerAbove() {
    final insertAt = (document.activeLayerIndex + 1).clamp(0, document.layers.length);
    document.layers.insert(
      insertAt,
      KotaLayer(
        name: 'Layer ${document.layers.length + 1}',
        width: document.width,
        height: document.height,
      ),
    );
    document.activeLayerIndex = insertAt;
    touch();
    refreshDisplay();
  }

  void selectLayer(int index) {
    document.activeLayerIndex = index;
    touch();
  }

  void duplicateLayer() {
    final copy = document.activeLayer.duplicate();
    document.layers.insert(document.activeLayerIndex + 1, copy);
    document.activeLayerIndex += 1;
    touch();
    refreshDisplay();
  }

  void deleteLayer() {
    if (document.layers.length <= 1) return;
    document.layers.removeAt(document.activeLayerIndex);
    document.activeLayerIndex = document.activeLayerIndex.clamp(0, document.layers.length - 1);
    touch();
    refreshDisplay();
  }

  void mergeDown() {
    Compositor.mergeDown(document, document.activeLayerIndex);
    refreshDisplay();
  }

  void flatten() {
    Compositor.flatten(document);
    refreshDisplay();
  }

  void reorderLayer(int from, int to) {
    if (from == to || from < 0 || to < 0 || from >= document.layers.length || to >= document.layers.length) {
      return;
    }
    final layer = document.layers.removeAt(from);
    document.layers.insert(to, layer);
    document.activeLayerIndex = to;
    refreshDisplay();
  }

  void reorderStyle(int from, int to) {
    final styles = document.activeLayer.styles;
    if (from == to || from < 0 || to < 0 || from >= styles.length || to >= styles.length) {
      return;
    }
    final style = styles.removeAt(from);
    styles.insert(to, style);
    refreshDisplay();
  }

  List<LayerStyleKind> get activeStyleOrder =>
      LayerStyleRenderer.enabledOrder(document.activeLayer.styles);

  void beginStroke(StrokePoint point) {
    if (tool == KotaTool.hand || tool == KotaTool.zoom) return;
    final snapped = snapStroke(point);
    if (tool == KotaTool.crop) {
      _cropDragStart = Offset(snapped.x, snapped.y);
      cropRect = Rect.fromLTWH(snapped.x, snapped.y, 1, 1);
      notifyCrop();
      return;
    }
    final layer = document.activeLayer;
    if (layer.locked || layer.lockPixels) return;
    if (tool == KotaTool.move && layer.lockPosition) return;
    _beforeStroke = undo.snapshot(document, document.activeLayer.id);
    _stroke
      ..clear()
      ..add(snapped);
    _dragStart = Offset(snapped.x, snapped.y);
    _liveOverlayStroke = usesLiveStrokeOverlay;
    if (_liveOverlayStroke) {
      _liveOverlay = Uint8List(document.width * document.height * 4);
      _stampLiveOverlay(point);
      notifyLiveStroke();
      return;
    }
    _applyLive(point);
  }

  void extendStroke(StrokePoint point) {
    final snapped = snapStroke(point);
    if (tool == KotaTool.crop && _cropDragStart != null) {
      final box = AspectRatioMath.constrainCrop(
        startX: _cropDragStart!.dx.round(),
        startY: _cropDragStart!.dy.round(),
        endX: snapped.x.round(),
        endY: snapped.y.round(),
        canvasWidth: document.width,
        canvasHeight: document.height,
        lock: cropLock,
      );
      cropRect = Rect.fromLTWH(box.left.toDouble(), box.top.toDouble(), box.width.toDouble(), box.height.toDouble());
      notifyCrop();
      return;
    }
    if (_beforeStroke == null) return;
    _stroke.add(snapped);
    if (_liveOverlayStroke) {
      _stampLiveOverlay(point);
      notifyLiveStroke();
      return;
    }
    _applyLive(point);
  }

  void endStroke() {
    if (tool == KotaTool.crop) {
      _cropDragStart = null;
      notifyCrop();
      return;
    }
    if (_beforeStroke == null) return;
    _commitTool();
    final after = undo.snapshot(document, document.activeLayer.id);
    undo.push(layerId: document.activeLayer.id, beforePng: _beforeStroke!, afterPng: after);
    _beforeStroke = null;
    _stroke.clear();
    _dragStart = null;
    liquifyOriginal = null;
    _liveOverlayStroke = false;
    _liveOverlay = null;
    liveStrokeImage?.dispose();
    liveStrokeImage = null;
    notifyLiveStroke();
    refreshDisplay(chrome: false);
  }

  void _stampLiveOverlay(StrokePoint point) {
    final overlay = _liveOverlay;
    if (overlay == null) return;
    BrushEngine.stamp(
      pixels: overlay,
      width: document.width,
      height: document.height,
      x: point.x,
      y: point.y,
      pressure: prefs.pressureSensitivity ? point.pressure : 1,
      tilt: point.tilt,
      settings: brush,
      color: color,
      erase: false,
      selection: selection,
      mask: document.activeLayer.mask,
    );
    unawaited(_decodeLiveOverlay());
  }

  Future<void> _decodeLiveOverlay() async {
    final overlay = _liveOverlay;
    if (overlay == null) return;
    final next = await decodeRgba(LayerImageCache.premultiply(overlay), document.width, document.height);
    if (!identical(overlay, _liveOverlay)) {
      next?.dispose();
      return;
    }
    liveStrokeImage?.dispose();
    liveStrokeImage = next;
    notifyLiveStroke();
  }

  void _applyLive(StrokePoint point) {
    final layer = document.activeLayer;
    switch (tool) {
      case KotaTool.brush:
      case KotaTool.pencil:
      case KotaTool.airbrush:
        BrushEngine.stamp(
          pixels: layer.pixels,
          width: document.width,
          height: document.height,
          x: point.x,
          y: point.y,
          pressure: prefs.pressureSensitivity ? point.pressure : 1,
          tilt: point.tilt,
          settings: brush,
          color: color,
          erase: false,
          selection: selection,
          mask: layer.mask,
        );
        break;
      case KotaTool.eraser:
        BrushEngine.stamp(
          pixels: layer.pixels,
          width: document.width,
          height: document.height,
          x: point.x,
          y: point.y,
          pressure: prefs.pressureSensitivity ? point.pressure : 1,
          tilt: point.tilt,
          settings: brush,
          color: color,
          erase: true,
          selection: selection,
          mask: layer.mask,
        );
        break;
      case KotaTool.smudge:
        if (_stroke.length >= 2) {
          BrushEngine.smudge(
            pixels: layer.pixels,
            width: document.width,
            height: document.height,
            points: _stroke.sublist(_stroke.length - 2),
            settings: brush,
            selection: selection,
          );
        }
        break;
      case KotaTool.liquify:
        liquifyOriginal ??= Uint8List.fromList(layer.pixels);
        Liquify.deform(
          pixels: layer.pixels,
          width: document.width,
          height: document.height,
          cx: point.x,
          cy: point.y,
          radius: liquifyRadius,
          strength: liquifyStrength,
          mode: liquifyMode,
          dirX: _stroke.length >= 2 ? point.x - _stroke[_stroke.length - 2].x : 0,
          dirY: _stroke.length >= 2 ? point.y - _stroke[_stroke.length - 2].y : 0,
          reconstructTo: liquifyOriginal,
        );
        break;
      case KotaTool.retouch:
        Retouch.applyStroke(
          pixels: layer.pixels,
          width: document.width,
          height: document.height,
          points: <StrokePoint>[point],
          settings: brush,
          kind: retouchKind,
          liquifyStrength: liquifyStrength,
          liquifyMode: liquifyMode,
        );
        break;
      case KotaTool.blur:
      case KotaTool.sharpen:
      case KotaTool.dodge:
      case KotaTool.burn:
      case KotaTool.sponge:
        _applyToneStroke(layer.pixels, point);
        break;
      default:
        break;
    }
    document.activeLayer.markDirty();
    refreshDisplay(chrome: false);
  }

  void _commitTool() {
    if (_stroke.isEmpty || _dragStart == null) return;
    final start = _stroke.first;
    final end = _stroke.last;
    final layer = document.activeLayer;
    switch (tool) {
      case KotaTool.brush:
      case KotaTool.pencil:
      case KotaTool.airbrush:
        BrushEngine.paintStroke(
          pixels: layer.pixels,
          width: document.width,
          height: document.height,
          points: _stroke,
          settings: brush,
          color: color,
          erase: false,
          symmetry: symmetry,
          selection: selection,
          mask: layer.mask,
        );
        break;
      case KotaTool.eraser:
        if (_beforeStroke != null && _beforeStroke!.length == layer.pixels.length) {
          layer.pixels = Uint8List.fromList(_beforeStroke!);
        }
        BrushEngine.paintStroke(
          pixels: layer.pixels,
          width: document.width,
          height: document.height,
          points: _stroke,
          settings: brush,
          color: color,
          erase: true,
          symmetry: symmetry,
          selection: selection,
          mask: layer.mask,
        );
        break;
      case KotaTool.fill:
        FloodFill.fill(
          pixels: layer.pixels,
          width: document.width,
          height: document.height,
          x: start.x.round(),
          y: start.y.round(),
          color: color,
          tolerance: fillTolerance.round(),
          selection: selection,
        );
        break;
      case KotaTool.eyedropper:
        final x = start.x.round().clamp(0, document.width - 1);
        final y = start.y.round().clamp(0, document.height - 1);
        final raster = composite;
        final i = (y * document.width + x) * 4;
        color = (raster.pixels[i + 3] << 24) |
            (raster.pixels[i] << 16) |
            (raster.pixels[i + 1] << 8) |
            raster.pixels[i + 2];
        break;
      case KotaTool.selectRect:
        selection = SelectionMask.rect(
          document.width,
          document.height,
          start.x.round(),
          start.y.round(),
          end.x.round(),
          end.y.round(),
        );
        break;
      case KotaTool.selectEllipse:
        selection = SelectionMask.ellipse(
          document.width,
          document.height,
          start.x.round(),
          start.y.round(),
          end.x.round(),
          end.y.round(),
        );
        break;
      case KotaTool.magicWand:
        final raster = composite;
        selection = SelectionMask.wand(
          pixels: raster.pixels,
          width: document.width,
          height: document.height,
          x: start.x.round(),
          y: start.y.round(),
          tolerance: fillTolerance.round(),
        );
        break;
      case KotaTool.selectLasso:
        final pts = <double>[];
        for (final p in _stroke) {
          pts.addAll(<double>[p.x, p.y]);
        }
        selection = SelectionMask.lasso(document.width, document.height, pts);
        break;
      case KotaTool.move:
        if (selection != null) {
          SelectionMask.move(
            pixels: layer.pixels,
            width: document.width,
            height: document.height,
            mask: selection!,
            dx: (end.x - start.x).round(),
            dy: (end.y - start.y).round(),
          );
        }
        break;
      case KotaTool.smartShape:
      case KotaTool.vector:
        Shapes.draw(
          pixels: layer.pixels,
          width: document.width,
          height: document.height,
          kind: shapeKind,
          x0: start.x,
          y0: start.y,
          x1: end.x,
          y1: end.y,
          color: color,
          strokeWidth: brush.size / 4,
        );
        if (tool == KotaTool.vector) {
          layer.kind = LayerKind.vector;
          layer.vectors.add(VectorPrimitive(
            kind: shapeKind.name,
            points: <double>[start.x, start.y, end.x, end.y],
            color: color,
            strokeWidth: brush.size / 4,
          ));
        }
        break;
      case KotaTool.gradient:
        Shapes.gradient(
          pixels: layer.pixels,
          width: document.width,
          height: document.height,
          x0: start.x,
          y0: start.y,
          x1: end.x,
          y1: end.y,
          colorA: color,
          colorB: colorB,
          kind: gradientKind,
          selection: selection,
        );
        break;
      case KotaTool.text:
        _rasterizeText(layer, start.x, start.y);
        break;
      default:
        break;
    }
  }

  void _rasterizeText(KotaLayer layer, double x, double y) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final painter = TextPainter(
      text: TextSpan(
        text: pendingText,
        style: TextStyle(
          color: Color(color),
          fontSize: textSize,
          fontWeight: textBold ? FontWeight.w700 : FontWeight.w400,
          fontStyle: textItalic ? FontStyle.italic : FontStyle.normal,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(x, y));
    final picture = recorder.endRecording();
    picture.toImage(document.width, document.height).then((image) async {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      image.dispose();
      picture.dispose();
      if (bytes == null) return;
      final overlay = bytes.buffer.asUint8List();
      for (var i = 0; i < layer.pixels.length; i += 4) {
        srcOver(layer.pixels, i, overlay[i], overlay[i + 1], overlay[i + 2], overlay[i + 3] / 255.0);
      }
      layer.kind = LayerKind.text;
      layer.text = pendingText;
      unawaited(refreshDisplay());
    });
  }

  void undoOnce() {
    undo.undo(document);
    refreshDisplay();
  }

  void redoOnce() {
    undo.redo(document);
    refreshDisplay();
  }

  Future<void> saveKota() => saveProject();

  Future<void> openKota() => openProject();

  Future<void> saveProject() async {
    final bytes = DocumentIo.saveKdp(document);
    final path = await files.saveBytes(
      bytes: bytes,
      suggestedName: '${document.name}.kdp',
      extensions: DocumentIo.saveExtensions,
    );
    status = path == null ? 'Save cancelled' : 'Saved $path';
    notifyListeners();
  }

  Future<void> saveProjectAs() => saveProject();

  Future<void> openProject() async {
    final picked = await files.pickFile(extensions: DocumentIo.openExtensions);
    if (picked == null) return;
    await openBytes(picked.bytes, filename: picked.name ?? picked.path);
  }

  Future<void> openBytes(Uint8List bytes, {String? filename}) async {
    try {
      final opened = DocumentIo.open(bytes, filename: filename);
      document = opened.document;
      _stashSession();
      if (sessions.isEmpty) {
        sessions.add(DocumentSession(document));
        activeSessionIndex = 0;
      } else {
        sessions[activeSessionIndex] = DocumentSession(document);
      }
      undo.clear();
      selection = null;
      status = 'Opened ${document.name} (${opened.format})';
      await refreshDisplay();
    } catch (error) {
      status = 'Could not open file: $error';
      notifyListeners();
    }
  }

  Future<void> importImage() => importFile();

  Future<void> importFile() async {
    final picked = await files.pickFile(extensions: DocumentIo.openExtensions);
    if (picked == null) return;
    await importBytes(picked.bytes, filename: picked.name ?? picked.path);
  }

  Future<void> importBytes(Uint8List bytes, {String? filename}) async {
    try {
      final opened = DocumentIo.open(bytes, filename: filename);
      if (opened.kind == OpenedKind.layered && opened.document.layers.length > 1) {
        for (final layer in opened.document.layers) {
          final copy = layer.duplicate(name: layer.name);
          if (opened.document.width != document.width || opened.document.height != document.height) {
            final fitted = KotaLayer(
              name: layer.name,
              width: document.width,
              height: document.height,
            );
            _blit(
              DecodedRaster(
                width: opened.document.width,
                height: opened.document.height,
                pixels: layer.pixels,
              ),
              fitted.pixels,
              document.width,
              document.height,
            );
            fitted.visible = layer.visible;
            fitted.opacity = layer.opacity;
            fitted.blendMode = layer.blendMode;
            document.layers.add(fitted);
          } else {
            document.layers.add(copy);
          }
        }
        document.activeLayerIndex = document.layers.length - 1;
        status = 'Imported ${opened.document.layers.length} layers';
      } else {
        final raster = opened.kind == OpenedKind.raster
            ? DecodedRaster(
                width: opened.document.width,
                height: opened.document.height,
                pixels: opened.document.layers.first.pixels,
              )
            : DecodedRaster(
                width: opened.document.width,
                height: opened.document.height,
                pixels: Compositor.composite(opened.document).pixels,
              );
        document.embeddedPhoto = bytes;
        final layer = KotaLayer(
          name: opened.document.name,
          width: document.width,
          height: document.height,
        );
        _blit(raster, layer.pixels, document.width, document.height);
        document.layers.add(layer);
        document.activeLayerIndex = document.layers.length - 1;
        status = 'Imported ${opened.format}';
      }
      await refreshDisplay();
    } catch (error) {
      status = 'Could not import file: $error';
      notifyListeners();
    }
  }

  Future<void> importReference() async {
    final bytes = await files.pickBytes(extensions: ImageCodec.importExtensions);
    if (bytes == null) return;
    final decoded = ImageCodec.decode(bytes, maxEdge: 1024);
    if (decoded == null) return;
    referenceImage = decoded.pixels;
    referenceWidth = decoded.width;
    referenceHeight = decoded.height;
    showReference = true;
    notifyListeners();
  }

  TextureStamp? textureFromBytes(Uint8List bytes, {double threshold = 0.82}) {
    final decoded = ImageCodec.decode(bytes, maxEdge: 512);
    if (decoded == null) return null;
    return TextureBrush.extract(
      pixels: decoded.pixels,
      width: decoded.width,
      height: decoded.height,
      threshold: threshold,
    );
  }

  void applyTexture(TextureStamp stamp) {
    brush.texture = stamp.pixels;
    brush.textureWidth = stamp.width;
    brush.textureHeight = stamp.height;
    brush.stampKind = StampKind.stamp;
    status = 'Custom texture brush ready';
    notifyListeners();
  }

  Future<void> exportPng() => exportRaster(RasterExportFormat.png);

  Future<void> exportJpg() => exportRaster(RasterExportFormat.jpg);

  Future<void> exportGif() => exportRaster(RasterExportFormat.gif);

  Future<void> exportPsd() async {
    final bytes = DocumentIo.exportPsd(document);
    await files.saveBytes(
      bytes: bytes,
      suggestedName: '${document.name}.psd',
      extensions: const ['psd'],
    );
    status = 'Exported PSD';
    notifyListeners();
  }

  Future<void> exportRaster(RasterExportFormat format) async {
    final bytes = DocumentIo.exportRaster(document, format);
    final ext = switch (format) {
      RasterExportFormat.png => 'png',
      RasterExportFormat.jpg => 'jpg',
      RasterExportFormat.webp => 'webp',
      RasterExportFormat.tiff => 'tiff',
      RasterExportFormat.bmp => 'bmp',
      RasterExportFormat.gif => 'gif',
    };
    await files.saveBytes(
      bytes: bytes,
      suggestedName: '${document.name}.$ext',
      extensions: <String>[ext],
    );
    status = 'Exported ${ext.toUpperCase()}';
    notifyListeners();
  }

  Future<void> exportPngSequence() async {
    if (document.frames.isEmpty) {
      await exportPng();
      return;
    }
    final live = document.layers;
    for (var i = 0; i < document.frames.length; i++) {
      document.layers = document.frames[i].layers;
      final raster = Compositor.composite(document);
      final bytes = ImageCodec.encodePng(raster.pixels, raster.width, raster.height);
      await files.saveBytes(
        bytes: bytes,
        suggestedName: '${document.name}_${i.toString().padLeft(3, '0')}.png',
        extensions: const ['png'],
      );
    }
    document.layers = live;
    status = 'Exported PNG sequence';
    notifyListeners();
  }

  void applyFilterLook(PhotoSettings settings) {
    document.photo = settings;
    refreshDisplay();
  }

  void applyBlur(BlurKind kind) {
    Filters.blur(document.activeLayer.pixels, document.width, document.height, kind);
    refreshDisplay();
  }

  void applyClarify() {
    Filters.clarify(document.activeLayer.pixels, document.width, document.height);
    refreshDisplay();
  }

  void applyNoise() {
    Filters.noise(document.activeLayer.pixels, document.width, document.height);
    refreshDisplay();
  }

  void applyDespeckle() {
    Filters.despeckle(document.activeLayer.pixels, document.width, document.height);
    refreshDisplay();
  }

  void applyGradientMap() {
    Filters.gradientMap(document.activeLayer.pixels, document.width, document.height, color, colorB);
    refreshDisplay();
  }

  void addTextLayer({String text = 'KotaPro'}) {
    pendingText = text;
    final layer = KotaLayer(
      name: text,
      width: document.width,
      height: document.height,
      kind: LayerKind.text,
      text: text,
    );
    document.layers.add(layer);
    document.activeLayerIndex = document.layers.length - 1;
    _rasterizeText(layer, 48, 48);
    status = 'Text layer created';
    refreshDisplay();
  }

  void addGroup() {
    document.layers.add(KotaLayer(
      name: 'Group ${document.layers.length + 1}',
      width: document.width,
      height: document.height,
    ));
    document.activeLayerIndex = document.layers.length - 1;
    refreshDisplay();
  }

  void renameLayer(String name) {
    document.activeLayer.name = name;
    touch();
  }

  void rasterizeLayer() {
    document.activeLayer.kind = LayerKind.raster;
    document.activeLayer.text = null;
    status = 'Layer rasterized';
    refreshDisplay();
  }

  void mergeVisible() {
    Compositor.mergeVisible(document);
    refreshDisplay();
  }

  void setClippingMask(bool value) {
    document.activeLayer.clippingMask = value;
    refreshDisplay();
  }

  void addLayerMask() {
    document.activeLayer.enableMask();
    refreshDisplay();
  }

  void releaseClippingMask() {
    document.activeLayer.clippingMask = false;
    refreshDisplay();
  }

  void copyLayer() {
    clipboardPixels = Uint8List.fromList(document.activeLayer.pixels);
    clipboardWidth = document.width;
    clipboardHeight = document.height;
    status = 'Copied layer';
    notifyListeners();
  }

  void copyMerged() {
    final raster = composite;
    clipboardPixels = Uint8List.fromList(raster.pixels);
    clipboardWidth = raster.width;
    clipboardHeight = raster.height;
    status = 'Copied merged';
    notifyListeners();
  }

  void copyLayerStyle() {
    copiedLayerStyles = document.activeLayer.styles.map((s) => s.copy()).toList();
    status = 'Copied layer style';
    notifyListeners();
  }

  void pasteLayerStyle() {
    if (copiedLayerStyles == null) return;
    document.activeLayer.styles = copiedLayerStyles!.map((s) => s.copy()).toList();
    status = 'Pasted layer style';
    touch();
    refreshDisplay();
  }

  void clearLayerStyle() {
    for (final style in document.activeLayer.styles) {
      style.enabled = false;
    }
    status = 'Cleared layer style';
    touch();
    refreshDisplay();
  }

  bool get hasCopiedLayerStyle => copiedLayerStyles != null && copiedLayerStyles!.isNotEmpty;

  bool get activeLayerHasEnabledStyles => document.activeLayer.styles.any((s) => s.enabled);

  void layerViaCopy() {
    _layerVia(cut: false);
  }

  void layerViaCut() {
    _layerVia(cut: true);
  }

  void _layerVia({required bool cut}) {
    final src = document.activeLayer;
    final layer = KotaLayer(
      name: cut ? '${src.name} cut' : '${src.name} copy',
      width: document.width,
      height: document.height,
    );
    for (var p = 0; p < document.width * document.height; p++) {
      if (selection != null && selection![p] == 0) continue;
      final i = p * 4;
      layer.pixels[i] = src.pixels[i];
      layer.pixels[i + 1] = src.pixels[i + 1];
      layer.pixels[i + 2] = src.pixels[i + 2];
      layer.pixels[i + 3] = src.pixels[i + 3];
      if (cut) {
        src.pixels[i] = 0;
        src.pixels[i + 1] = 0;
        src.pixels[i + 2] = 0;
        src.pixels[i + 3] = 0;
      }
    }
    document.layers.insert(document.activeLayerIndex + 1, layer);
    document.activeLayerIndex += 1;
    touch();
    refreshDisplay();
  }

  void cutLayer() {
    copyLayer();
    clearLayer();
  }

  void pasteLayer() {
    if (clipboardPixels == null) return;
    final layer = KotaLayer(
      name: 'Pasted',
      width: document.width,
      height: document.height,
    );
    final w = mathMin(clipboardWidth, document.width);
    final h = mathMin(clipboardHeight, document.height);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final si = (y * clipboardWidth + x) * 4;
        final di = (y * document.width + x) * 4;
        layer.pixels[di] = clipboardPixels![si];
        layer.pixels[di + 1] = clipboardPixels![si + 1];
        layer.pixels[di + 2] = clipboardPixels![si + 2];
        layer.pixels[di + 3] = clipboardPixels![si + 3];
      }
    }
    document.layers.add(layer);
    document.activeLayerIndex = document.layers.length - 1;
    refreshDisplay();
  }

  void clearLayer() {
    DocumentOps.clearLayer(document.activeLayer, selection: selection);
    refreshDisplay();
  }

  void fillLayer() {
    DocumentOps.fillLayer(document.activeLayer, color, selection: selection);
    refreshDisplay();
  }

  void strokeLayer({int size = 3}) {
    DocumentOps.strokeSelection(document.activeLayer, selection, color, size);
    refreshDisplay();
  }

  void selectAll() {
    selection = Uint8List.fromList(List<int>.filled(document.width * document.height, 255));
    status = 'Selected all';
    notifyListeners();
  }

  void deselect() {
    selection = null;
    status = 'Deselected';
    notifyListeners();
  }

  void invertSelection() {
    final mask = selection ?? Uint8List(document.width * document.height);
    for (var i = 0; i < mask.length; i++) {
      mask[i] = 255 - mask[i];
    }
    selection = mask;
    notifyListeners();
  }

  void featherSelection({int radius = 4}) {
    if (selection == null) return;
    final src = Uint8List.fromList(selection!);
    final w = document.width;
    final h = document.height;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var sum = 0, n = 0;
        for (var oy = -radius; oy <= radius; oy++) {
          for (var ox = -radius; ox <= radius; ox++) {
            final xx = (x + ox).clamp(0, w - 1);
            final yy = (y + oy).clamp(0, h - 1);
            sum += src[yy * w + xx];
            n++;
          }
        }
        selection![y * w + x] = (sum / n).round();
      }
    }
    notifyListeners();
  }

  void expandSelection({int radius = 2}) {
    _morphSelection(radius: radius, expand: true);
  }

  void contractSelection({int radius = 2}) {
    _morphSelection(radius: radius, expand: false);
  }

  void _morphSelection({required int radius, required bool expand}) {
    if (selection == null) return;
    final src = Uint8List.fromList(selection!);
    final w = document.width;
    final h = document.height;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var hit = expand ? 0 : 255;
        for (var oy = -radius; oy <= radius; oy++) {
          for (var ox = -radius; ox <= radius; ox++) {
            if (ox * ox + oy * oy > radius * radius) continue;
            final xx = x + ox;
            final yy = y + oy;
            if (xx < 0 || yy < 0 || xx >= w || yy >= h) {
              if (!expand) hit = 0;
              continue;
            }
            final v = src[yy * w + xx];
            hit = expand ? (v > hit ? v : hit) : (v < hit ? v : hit);
          }
        }
        selection![y * w + x] = hit;
      }
    }
    notifyListeners();
  }

  void resizeCanvas(int width, int height) {
    final fitted = limits.clampCanvas(width, height);
    DocumentOps.resizeCanvas(document, fitted.width, fitted.height);
    selection = null;
    layerCache.invalidateAll();
    refreshDisplay();
  }

  void resizeImage(int width, int height, {int? ppi}) {
    if (ppi != null) {
      document.ppi = PpiMath.clampPpi(ppi);
    }
    final fitted = limits.clampCanvas(width, height);
    if (fitted.width != document.width || fitted.height != document.height) {
      DocumentOps.resizeImage(document, fitted.width, fitted.height);
      layerCache.invalidateAll();
    }
    selection = null;
    status = PpiMath.documentSummary(document.width, document.height, document.ppi);
    refreshDisplay();
  }

  void rotateCanvas(int quarterTurns) {
    DocumentOps.rotateCanvas(document, quarterTurns);
    selection = null;
    refreshDisplay();
  }

  void flipCanvas({required bool horizontal}) {
    DocumentOps.flipCanvas(document, horizontal: horizontal);
    refreshDisplay();
  }

  void transformActiveLayer({
    double scaleX = 1,
    double scaleY = 1,
    double rotationDeg = 0,
    double skewX = 0,
    double skewY = 0,
    bool flipH = false,
    bool flipV = false,
  }) {
    DocumentOps.transformLayer(
      document.activeLayer,
      scaleX: scaleX,
      scaleY: scaleY,
      rotationDeg: rotationDeg,
      skewX: skewX,
      skewY: skewY,
      flipH: flipH,
      flipV: flipV,
    );
    refreshDisplay();
  }

  void commitPixelEdit(void Function(Uint8List pixels) edit) {
    final before = undo.snapshot(document, document.activeLayer.id);
    edit(document.activeLayer.pixels);
    final after = undo.snapshot(document, document.activeLayer.id);
    undo.push(layerId: document.activeLayer.id, beforePng: before, afterPng: after);
    touch();
    refreshDisplay();
  }

  void bringToFront() {
    final index = document.activeLayerIndex;
    if (index >= document.layers.length - 1) return;
    reorderLayer(index, document.layers.length - 1);
  }

  void bringForward() {
    final index = document.activeLayerIndex;
    if (index >= document.layers.length - 1) return;
    reorderLayer(index, index + 1);
  }

  void sendBackward() {
    final index = document.activeLayerIndex;
    if (index <= 0) return;
    reorderLayer(index, index - 1);
  }

  void sendToBack() {
    final index = document.activeLayerIndex;
    if (index <= 0) return;
    reorderLayer(index, 0);
  }

  void alignActiveLayer(String edge) {
    commitPixelEdit((_) => DocumentOps.alignLayer(document.activeLayer, edge: edge));
  }

  void fitActiveLayer({required bool fillFrame, required bool proportional}) {
    commitPixelEdit((_) => DocumentOps.fitLayerContent(
          document.activeLayer,
          fillFrame: fillFrame,
          proportional: proportional,
        ));
  }

  void scaleFitToCanvas() {
    fitActiveLayer(fillFrame: false, proportional: true);
  }

  void applyInvert() {
    commitPixelEdit(Filters.invert);
  }

  void applyDesaturate() {
    commitPixelEdit(Filters.desaturate);
  }

  void applyAutoContrast() {
    commitPixelEdit(Filters.autoContrast);
  }

  void applyBrightnessContrast({double brightness = 0.08, double contrast = 0.12}) {
    commitPixelEdit((pixels) => Filters.brightnessContrast(pixels, brightness: brightness, contrast: contrast));
  }

  void toggleLayerMask() {
    if (document.activeLayer.mask == null) {
      document.activeLayer.enableMask();
    } else {
      document.activeLayer.mask = null;
    }
    touch();
    refreshDisplay();
  }

  void toggleClippingMask() {
    document.activeLayer.clippingMask = !document.activeLayer.clippingMask;
    touch();
    refreshDisplay();
  }

  void applySmoothSkin({double strength = 0.55}) {
    commitPixelEdit((pixels) => Retouch.smoothSkin(pixels, document.width, document.height, strength: strength));
  }

  void applyWhitenBrighten({double amount = 0.28}) {
    commitPixelEdit((pixels) => Retouch.whitenBrighten(pixels, amount: amount));
  }

  void applyDetailPop({double strength = 6}) {
    commitPixelEdit((pixels) => Retouch.detailPop(pixels, document.width, document.height, strength: strength));
  }

  void applyMatteDeShine({double amount = 0.35}) {
    commitPixelEdit((pixels) => Retouch.matteDeShine(pixels, amount: amount));
  }

  void applyGlamourGlow({double amount = 0.28}) {
    commitPixelEdit((pixels) => Retouch.glamourGlow(pixels, document.width, document.height, amount: amount));
  }

  void openRetouchMode(RetouchKind kind) {
    retouchKind = kind;
    setTool(KotaTool.retouch);
    setWorkspace(WorkspaceMode.photo);
  }

  void openLiquifyReshape() {
    liquifyMode = LiquifyMode.push;
    retouchKind = RetouchKind.reshape;
    setTool(KotaTool.liquify);
  }

  Future<void> exportPrintReady() async {
    document.ppi = 300;
    status = 'Print-ready export at 300 PPI';
    notifyListeners();
    await exportRaster(RasterExportFormat.png);
  }

  void _applyToneStroke(Uint8List pixels, StrokePoint point) {
    final radius = brush.size.clamp(2, 64).round();
    final cx = point.x.round();
    final cy = point.y.round();
    for (var y = cy - radius; y <= cy + radius; y++) {
      for (var x = cx - radius; x <= cx + radius; x++) {
        if (x < 0 || y < 0 || x >= document.width || y >= document.height) continue;
        final dx = x - cx;
        final dy = y - cy;
        if (dx * dx + dy * dy > radius * radius) continue;
        final i = (y * document.width + x) * 4;
        if (pixels[i + 3] == 0) continue;
        switch (tool) {
          case KotaTool.dodge:
            pixels[i] = (pixels[i] + 10).clamp(0, 255);
            pixels[i + 1] = (pixels[i + 1] + 10).clamp(0, 255);
            pixels[i + 2] = (pixels[i + 2] + 10).clamp(0, 255);
            break;
          case KotaTool.burn:
            pixels[i] = (pixels[i] - 10).clamp(0, 255);
            pixels[i + 1] = (pixels[i + 1] - 10).clamp(0, 255);
            pixels[i + 2] = (pixels[i + 2] - 10).clamp(0, 255);
            break;
          case KotaTool.sponge:
            final gray = ((pixels[i] + pixels[i + 1] + pixels[i + 2]) / 3).round();
            pixels[i] = ((pixels[i] + gray) / 2).round();
            pixels[i + 1] = ((pixels[i + 1] + gray) / 2).round();
            pixels[i + 2] = ((pixels[i + 2] + gray) / 2).round();
            break;
          case KotaTool.blur:
            pixels[i] = ((pixels[i] + 128) / 2).round();
            pixels[i + 1] = ((pixels[i + 1] + 128) / 2).round();
            pixels[i + 2] = ((pixels[i + 2] + 128) / 2).round();
            break;
          case KotaTool.sharpen:
            pixels[i] = (pixels[i] + (pixels[i] - 128) ~/ 6).clamp(0, 255);
            pixels[i + 1] = (pixels[i + 1] + (pixels[i + 1] - 128) ~/ 6).clamp(0, 255);
            pixels[i + 2] = (pixels[i + 2] + (pixels[i + 2] - 128) ~/ 6).clamp(0, 255);
            break;
          default:
            break;
        }
      }
    }
  }

  void resetTransform() {
    DocumentOps.resetTransform(document.activeLayer);
    refreshDisplay();
  }

  void zoomIn() {
    viewScale = (viewScale * 1.25).clamp(0.1, 16);
    notifyView();
  }

  void zoomOut() {
    viewScale = (viewScale / 1.25).clamp(0.1, 16);
    notifyView();
  }

  void fitOnScreen() {
    viewScale = 1;
    viewPan = Offset.zero;
    notifyView();
  }

  void actualPixels() {
    viewScale = 1;
    viewPan = Offset.zero;
    notifyView();
  }

  void panBy(Offset delta) {
    viewPan += delta;
    notifyView();
  }

  void zoomBy(double factor, Offset panDelta) {
    viewScale = (viewScale * factor).clamp(0.2, 8);
    viewPan += panDelta;
    notifyView();
  }

  void resetWorkspace() {
    showLayersPanel = true;
    showBrushesPanel = true;
    showColorPanel = false;
    showAdjustmentsPanel = false;
    showTimeline = false;
    show3d = false;
    showAssetsPanel = false;
    showReference = false;
    workspace = WorkspaceMode.studio;
    notifyListeners();
  }

  void beginFilterPreview() {
    _previewOriginal = Uint8List.fromList(document.activeLayer.pixels);
  }

  void previewFilter(void Function(Uint8List pixels) apply) {
    if (_previewOriginal == null) {
      beginFilterPreview();
    }
    _pendingPreview = apply;
    _previewDebounce?.cancel();
    _previewDebounce = Timer(const Duration(milliseconds: 24), _runFilterPreview);
  }

  void _runFilterPreview() {
    final apply = _pendingPreview;
    final original = _previewOriginal;
    if (apply == null || original == null) {
      return;
    }
    document.activeLayer.pixels = Uint8List.fromList(original);
    apply(document.activeLayer.pixels);
    refreshDisplay(chrome: false);
  }

  void commitFilterPreview() {
    _previewDebounce?.cancel();
    if (_previewOriginal == null) return;
    final apply = _pendingPreview;
    document.activeLayer.pixels = Uint8List.fromList(_previewOriginal!);
    apply?.call(document.activeLayer.pixels);
    final after = undo.snapshot(document, document.activeLayer.id);
    undo.push(
      layerId: document.activeLayer.id,
      beforePng: Uint8List.fromList(_previewOriginal!),
      afterPng: after,
    );
    _previewOriginal = null;
    _pendingPreview = null;
    status = 'Filter applied';
    notifyListeners();
    refreshDisplay(chrome: false);
  }

  void cancelFilterPreview() {
    _previewDebounce?.cancel();
    _pendingPreview = null;
    if (_previewOriginal != null) {
      document.activeLayer.pixels = Uint8List.fromList(_previewOriginal!);
    }
    _previewOriginal = null;
    refreshDisplay(chrome: false);
  }

  void applyUnsharp({double amount = 0.8, double radius = 2}) {
    Filters.unsharpMask(document.activeLayer.pixels, document.width, document.height, amount: amount, radius: radius);
    refreshDisplay();
  }

  void applyLevels({double black = 0, double white = 1, double gamma = 1}) {
    Filters.levels(document.activeLayer.pixels, black: black, white: white, gamma: gamma);
    refreshDisplay();
  }

  void applyHueSaturation({double hue = 0, double saturation = 0, double lightness = 0}) {
    Filters.hueSaturation(document.activeLayer.pixels, hue: hue, saturation: saturation, lightness: lightness);
    refreshDisplay();
  }

  void applyColorBalance({double cyanRed = 0, double magentaGreen = 0, double yellowBlue = 0}) {
    Filters.colorBalance(
      document.activeLayer.pixels,
      cyanRed: cyanRed,
      magentaGreen: magentaGreen,
      yellowBlue: yellowBlue,
    );
    refreshDisplay();
  }

  void applyAutoTone() {
    Filters.autoTone(document.activeLayer.pixels);
    refreshDisplay();
  }

  void applyCurves() {
    PhotoEngine.apply(document.activeLayer.pixels, document.width, document.height, document.photo);
    refreshDisplay();
  }

  int mathMin(int a, int b) => a < b ? a : b;

  void commitPhotoToLayer() {
    PhotoEngine.apply(document.activeLayer.pixels, document.width, document.height, document.photo);
    document.photo.reset();
    refreshDisplay();
  }

  void addFrame() {
    _syncCurrentFrame();
    document.frames.add(AnimFrame(
      id: const Uuid().v4(),
      hold: 1,
      layers: document.layers.map((l) => l.duplicate(name: l.name)).toList(),
    ));
    document.currentFrame = document.frames.length - 1;
    notifyListeners();
  }

  void duplicateFrame() {
    if (document.frames.isEmpty) {
      addFrame();
      return;
    }
    _syncCurrentFrame();
    final copy = document.frames[document.currentFrame].duplicate(const Uuid().v4());
    document.frames.insert(document.currentFrame + 1, copy);
    document.currentFrame += 1;
    document.layers = document.frames[document.currentFrame].layers;
    refreshDisplay();
  }

  void deleteFrame() {
    if (document.frames.length <= 1) return;
    document.frames.removeAt(document.currentFrame);
    document.currentFrame = document.currentFrame.clamp(0, document.frames.length - 1);
    document.layers = document.frames[document.currentFrame].layers;
    refreshDisplay();
  }

  void selectFrame(int index) {
    if (document.frames.isEmpty) return;
    _syncCurrentFrame();
    document.currentFrame = index.clamp(0, document.frames.length - 1);
    document.layers = document.frames[document.currentFrame].layers;
    refreshDisplay();
  }

  void setFrameHold(int hold) {
    if (document.frames.isEmpty) return;
    document.frames[document.currentFrame].hold = hold.clamp(1, 24);
    notifyListeners();
  }

  void _syncCurrentFrame() {
    if (document.frames.isEmpty) {
      document.frames.add(AnimFrame(
        id: const Uuid().v4(),
        hold: 1,
        layers: document.layers,
      ));
      document.currentFrame = 0;
      return;
    }
    document.frames[document.currentFrame].layers = document.layers;
  }

  @override
  void dispose() {
    _disposed = true;
    _previewDebounce?.cancel();
    displayImage?.dispose();
    displayImage = null;
    liveStrokeImage?.dispose();
    liveStrokeImage = null;
    onionPrev?.dispose();
    onionPrev = null;
    onionNext?.dispose();
    onionNext = null;
    layerCache.dispose();
    canvasListenable.dispose();
    viewListenable.dispose();
    colorListenable.dispose();
    hoverListenable.dispose();
    liveStrokeListenable.dispose();
    brushListenable.dispose();
    layerUiListenable.dispose();
    cropListenable.dispose();
    overlayListenable.dispose();
    super.dispose();
  }

  void _blit(DecodedRaster src, Uint8List dst, int dw, int dh) {
    final scale = (dw / src.width < dh / src.height) ? dw / src.width : dh / src.height;
    final w = (src.width * scale).round();
    final h = (src.height * scale).round();
    final ox = ((dw - w) / 2).round();
    final oy = ((dh - h) / 2).round();
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final sx = (x / scale).floor().clamp(0, src.width - 1);
        final sy = (y / scale).floor().clamp(0, src.height - 1);
        final si = (sy * src.width + sx) * 4;
        final dx = x + ox;
        final dy = y + oy;
        if (dx < 0 || dy < 0 || dx >= dw || dy >= dh) continue;
        final di = (dy * dw + dx) * 4;
        dst[di] = src.pixels[si];
        dst[di + 1] = src.pixels[si + 1];
        dst[di + 2] = src.pixels[si + 2];
        dst[di + 3] = src.pixels[si + 3];
      }
    }
  }
}

class DocumentSession {
  DocumentSession(this.document, {this.viewScale = 1, this.viewPan = Offset.zero});

  KotaDocument document;
  double viewScale;
  Offset viewPan;
}
