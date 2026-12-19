import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../brushes/brush_library.dart';
import '../core/kp_limits.dart';
import '../core/prefs/app_prefs.dart';
import '../engine/brush_engine.dart';
import '../engine/compositor.dart';
import '../engine/filters.dart';
import '../engine/flood_fill.dart';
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
  int color = 0xFF171719;
  int colorB = 0xFFFF603B;
  double fillTolerance = 24;
  double liquifyRadius = 48;
  double liquifyStrength = 0.45;
  bool showGrid = false;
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
  int revision = 0;
  String status = 'Ready';
  final List<StrokePoint> _stroke = <StrokePoint>[];
  Offset? _dragStart;
  Uint8List? _beforeStroke;
  bool textBold = false;
  bool textItalic = false;
  double textSize = 32;
  String pendingText = 'KotaPro';

  TrackLimits get limits => prefs.limits;

  void touch() => notifyListeners();

  Raster get composite {
    final raster = Compositor.composite(document);
    if (workspace == WorkspaceMode.photo) {
      PhotoEngine.apply(raster.pixels, document.width, document.height, document.photo);
    }
    return raster;
  }

  Future<void> refreshDisplay() async {
    final raster = composite;
    displayImage?.dispose();
    displayImage = await _decodeRgba(raster.premultiplied(), raster.width, raster.height);
    if (limits.flushLayerCaches) {
      onionPrev?.dispose();
      onionNext?.dispose();
      onionPrev = null;
      onionNext = null;
    }
    revision++;
    notifyListeners();
  }

  void setWorkspace(WorkspaceMode mode) {
    workspace = mode;
    notifyListeners();
    refreshDisplay();
  }

  void setTool(KotaTool next) {
    tool = next;
    notifyListeners();
  }

  void selectBrush(BrushPreset preset) {
    selectedBrushId = preset.id;
    brush = preset.toSettings();
    notifyListeners();
  }

  void newDocument(int width, int height) {
    final fitted = limits.clampCanvas(width, height);
    document = KotaDocument(width: fitted.width, height: fitted.height);
    undo.clear();
    selection = null;
    status = 'New canvas ${fitted.width}×${fitted.height}';
    refreshDisplay();
  }

  void addLayer() {
    document.layers.add(KotaLayer(
      name: 'Layer ${document.layers.length + 1}',
      width: document.width,
      height: document.height,
    ));
    document.activeLayerIndex = document.layers.length - 1;
    refreshDisplay();
  }

  void duplicateLayer() {
    final copy = document.activeLayer.duplicate();
    document.layers.insert(document.activeLayerIndex + 1, copy);
    document.activeLayerIndex += 1;
    refreshDisplay();
  }

  void deleteLayer() {
    if (document.layers.length <= 1) return;
    document.layers.removeAt(document.activeLayerIndex);
    document.activeLayerIndex = document.activeLayerIndex.clamp(0, document.layers.length - 1);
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
    if (document.activeLayer.locked) return;
    _beforeStroke = undo.snapshot(document, document.activeLayer.id);
    _stroke
      ..clear()
      ..add(point);
    _dragStart = Offset(point.x, point.y);
    _applyLive(point);
  }

  void extendStroke(StrokePoint point) {
    if (_beforeStroke == null) return;
    _stroke.add(point);
    _applyLive(point);
  }

  void endStroke() {
    if (_beforeStroke == null) return;
    _commitTool();
    final after = undo.snapshot(document, document.activeLayer.id);
    undo.push(layerId: document.activeLayer.id, beforePng: _beforeStroke!, afterPng: after);
    _beforeStroke = null;
    _stroke.clear();
    _dragStart = null;
    refreshDisplay();
  }

  void _applyLive(StrokePoint point) {
    final layer = document.activeLayer;
    switch (tool) {
      case KotaTool.brush:
        BrushEngine.stamp(
          pixels: layer.pixels,
          width: document.width,
          height: document.height,
          x: point.x,
          y: point.y,
          pressure: point.pressure,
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
          pressure: point.pressure,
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
      default:
        break;
    }
    refreshDisplay();
  }

  void _commitTool() {
    if (_stroke.isEmpty || _dragStart == null) return;
    final start = _stroke.first;
    final end = _stroke.last;
    final layer = document.activeLayer;
    switch (tool) {
      case KotaTool.brush:
      case KotaTool.eraser:
        BrushEngine.paintStroke(
          pixels: layer.pixels,
          width: document.width,
          height: document.height,
          points: _stroke,
          settings: brush,
          color: color,
          erase: tool == KotaTool.eraser,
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

  Future<ui.Image?> _decodeRgba(Uint8List pixels, int width, int height) {
    final completer = Completer<ui.Image>();
    try {
      ui.decodeImageFromPixels(
        pixels,
        width,
        height,
        ui.PixelFormat.rgba8888,
        completer.complete,
      );
    } catch (_) {
      return Future<ui.Image?>.value(null);
    }
    return completer.future;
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
