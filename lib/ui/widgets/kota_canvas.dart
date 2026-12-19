import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/pixel_scale.dart';
import '../../models/brush_preset.dart';
import '../../models/tools.dart';
import '../../state/editor_controller.dart';
import 'ps_context_menu.dart';

class CanvasViewTransform {
  const CanvasViewTransform({
    required this.fit,
    required this.scale,
    required this.pan,
    required this.origin,
    required this.dest,
  });

  final double fit;
  final double scale;
  final Offset pan;
  final Offset origin;
  final Rect dest;

  static CanvasViewTransform of({
    required Size size,
    required int docW,
    required int docH,
    required double scale,
    required Offset pan,
  }) {
    final width = docW.toDouble();
    final height = docH.toDouble();
    final fit = (size.width / width < size.height / height) ? size.width / width : size.height / height;
    final drawW = width * fit * scale;
    final drawH = height * fit * scale;
    final origin = Offset((size.width - drawW) / 2 + pan.dx, (size.height - drawH) / 2 + pan.dy);
    return CanvasViewTransform(
      fit: fit,
      scale: scale,
      pan: pan,
      origin: origin,
      dest: Rect.fromLTWH(origin.dx, origin.dy, drawW, drawH),
    );
  }

  Offset toDoc(Offset local, int docW, int docH) {
    return Offset(
      ((local.dx - origin.dx) / (fit * scale)).clamp(0, docW - 1),
      ((local.dy - origin.dy) / (fit * scale)).clamp(0, docH - 1),
    );
  }
}

class KotaCanvas extends StatefulWidget {
  const KotaCanvas({super.key, required this.controller});

  final EditorController controller;

  @override
  State<KotaCanvas> createState() => _KotaCanvasState();
}

class _KotaCanvasState extends State<KotaCanvas> {
  EditorController get c => widget.controller;
  bool _panning = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        if (c.canvasViewSize != size) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (c.canvasViewSize != size) {
              c.canvasViewSize = size;
              c.notifyView();
            }
          });
        }
        return MouseRegion(
          onHover: (e) {
            final t = CanvasViewTransform.of(
              size: size,
              docW: c.document.width,
              docH: c.document.height,
              scale: c.viewScale,
              pan: c.viewPan,
            );
            c.setHover(local: e.localPosition, doc: t.toDoc(e.localPosition, c.document.width, c.document.height), viewSize: size);
          },
          onExit: (_) => c.clearHover(),
          child: Listener(
            onPointerDown: (e) {
              if (e.buttons == kSecondaryMouseButton) {
                return;
              }
              if (c.tool == KotaTool.hand) {
                _panning = true;
                return;
              }
              if (c.tool == KotaTool.zoom) {
                c.zoomIn();
                return;
              }
              final t = CanvasViewTransform.of(
                size: size,
                docW: c.document.width,
                docH: c.document.height,
                scale: c.viewScale,
                pan: c.viewPan,
              );
              final p = t.toDoc(e.localPosition, c.document.width, c.document.height);
              final pressure = (!c.prefs.pressureSensitivity || e.pressure == 0) ? 1.0 : e.pressure;
              c.beginStroke(StrokePoint(p.dx, p.dy, pressure: pressure, tilt: e.tilt));
            },
            onPointerMove: (e) {
              if (e.buttons == kSecondaryMouseButton) {
                return;
              }
              if (_panning || c.tool == KotaTool.hand) {
                c.panBy(e.delta);
                return;
              }
              if (c.tool == KotaTool.zoom) {
                return;
              }
              final t = CanvasViewTransform.of(
                size: size,
                docW: c.document.width,
                docH: c.document.height,
                scale: c.viewScale,
                pan: c.viewPan,
              );
              final p = t.toDoc(e.localPosition, c.document.width, c.document.height);
              final pressure = (!c.prefs.pressureSensitivity || e.pressure == 0) ? 1.0 : e.pressure;
              c.extendStroke(StrokePoint(p.dx, p.dy, pressure: pressure, tilt: e.tilt));
            },
            onPointerUp: (e) {
              if (e.buttons == kSecondaryMouseButton) {
                return;
              }
              if (_panning || c.tool == KotaTool.hand || c.tool == KotaTool.zoom) {
                _panning = false;
                return;
              }
              c.endStroke();
            },
            child: GestureDetector(
              onSecondaryTapDown: (details) {
                unawaited(showCanvasContextMenu(
                  context: context,
                  controller: c,
                  globalPosition: details.globalPosition,
                ));
              },
              onScaleUpdate: (details) {
                if (details.pointerCount >= 2) {
                  c.zoomBy(details.scale, details.focalPointDelta);
                }
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: ListenableBuilder(
                      listenable: Listenable.merge(<Listenable>[c.canvasListenable, c.viewListenable, c.overlayListenable]),
                      builder: (context, _) {
                        return CustomPaint(
                          painter: CanvasCompositePainter(
                            image: c.displayImage,
                            revision: c.revision,
                            scale: c.viewScale,
                            pan: c.viewPan,
                            docW: c.document.width,
                            docH: c.document.height,
                            showGrid: c.showGrid,
                            showPixelGrid: c.document.showPixelGrid,
                            pixelScale: c.document.pixelScale,
                            nearestNeighbor: c.nearestNeighborDisplay,
                            showGuides: c.showGuides,
                            showPrintBleed: c.showPrintBleed,
                            showPerspective: c.showPerspective,
                            perspectiveVanishing: c.perspectiveVanishing,
                            photoSplit: c.workspace.name == 'photo' && c.document.photo.showBeforeAfter
                                ? c.document.photo.beforeAfter
                                : null,
                          ),
                          child: const SizedBox.expand(),
                        );
                      },
                    ),
                  ),
                  RepaintBoundary(
                    child: ListenableBuilder(
                      listenable: c.liveStrokeListenable,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: LiveStrokePainter(
                            image: c.liveStrokeImage,
                            scale: c.viewScale,
                            pan: c.viewPan,
                            docW: c.document.width,
                            docH: c.document.height,
                            token: c.liveStrokeListenable.value,
                            nearestNeighbor: c.nearestNeighborDisplay,
                          ),
                          child: const SizedBox.expand(),
                        );
                      },
                    ),
                  ),
                  RepaintBoundary(
                    child: ListenableBuilder(
                      listenable: Listenable.merge(<Listenable>[c.cropListenable, c.viewListenable]),
                      builder: (context, _) {
                        return CustomPaint(
                          painter: CropOverlayPainter(
                            crop: c.tool == KotaTool.crop ? c.cropRect : null,
                            scale: c.viewScale,
                            pan: c.viewPan,
                            docW: c.document.width,
                            docH: c.document.height,
                            token: c.cropListenable.value,
                          ),
                          child: const SizedBox.expand(),
                        );
                      },
                    ),
                  ),
                  RepaintBoundary(
                    child: ListenableBuilder(
                      listenable: Listenable.merge(<Listenable>[c.hoverListenable, c.brushListenable, c.viewListenable]),
                      builder: (context, _) {
                        return CustomPaint(
                          painter: BrushCursorPainter(
                            hover: c.hoverLocal,
                            brushSize: c.brush.size,
                            tool: c.tool,
                            scale: c.viewScale,
                            pan: c.viewPan,
                            docW: c.document.width,
                            docH: c.document.height,
                            token: c.hoverListenable.value,
                          ),
                          child: const SizedBox.expand(),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class CanvasCompositePainter extends CustomPainter {
  CanvasCompositePainter({
    required this.image,
    required this.revision,
    required this.scale,
    required this.pan,
    required this.docW,
    required this.docH,
    required this.showGrid,
    required this.showPixelGrid,
    required this.pixelScale,
    required this.nearestNeighbor,
    required this.showGuides,
    required this.showPrintBleed,
    required this.showPerspective,
    required this.perspectiveVanishing,
    required this.photoSplit,
  });

  final ui.Image? image;
  final int revision;
  final double scale;
  final Offset pan;
  final int docW;
  final int docH;
  final bool showGrid;
  final bool showPixelGrid;
  final int pixelScale;
  final bool nearestNeighbor;
  final bool showGuides;
  final bool showPrintBleed;
  final bool showPerspective;
  final Offset perspectiveVanishing;
  final double? photoSplit;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFF101012);
    canvas.drawRect(Offset.zero & size, bg);
    final view = CanvasViewTransform.of(size: size, docW: docW, docH: docH, scale: scale, pan: pan);
    _checker(canvas, view.dest);
    if (image != null) {
      paintImage(
        canvas: canvas,
        rect: view.dest,
        image: image!,
        fit: BoxFit.fill,
        filterQuality: nearestNeighbor ? FilterQuality.none : FilterQuality.medium,
      );
    }
    if (showGrid) {
      _grid(canvas, view.dest, docW, docH);
    }
    final screenPx = view.dest.width / docW;
    if (PixelScaleMath.overlayVisible(
      enabled: showPixelGrid,
      pixelScale: pixelScale,
      screenPixelsPerDocPixel: screenPx,
    )) {
      _pixelGrid(canvas, view.dest, docW, docH, PixelScaleMath.gridStep(pixelScale), screenPx);
    }
    if (showPerspective) {
      _perspective(canvas, view.dest, perspectiveVanishing);
    }
    if (showGuides) {
      _guides(canvas, view.dest);
    }
    if (showPrintBleed) {
      _printBleed(canvas, view.dest);
    }
    if (photoSplit != null) {
      final split = view.dest.left + view.dest.width * photoSplit!;
      canvas.drawLine(
        Offset(split, view.dest.top),
        Offset(split, view.dest.bottom),
        Paint()
          ..color = const Color(0xFFFF603B)
          ..strokeWidth = 2,
      );
    }
  }

  void _checker(Canvas canvas, Rect dest) {
    const cell = 12.0;
    final light = Paint()..color = const Color(0xFF2A2A2E);
    final dark = Paint()..color = const Color(0xFF1E1E22);
    canvas.save();
    canvas.clipRect(dest);
    canvas.drawRect(dest, light);
    for (var y = dest.top; y < dest.bottom; y += cell) {
      for (var x = dest.left; x < dest.right; x += cell) {
        final odd = (((x - dest.left) / cell).floor() + ((y - dest.top) / cell).floor()).isOdd;
        if (odd) {
          canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), dark);
        }
      }
    }
    canvas.restore();
  }

  void _pixelGrid(Canvas canvas, Rect dest, int w, int h, int step, double screenPx) {
    final cell = step < 1 ? 1 : step;
    if (screenPx * cell < 3) {
      return;
    }
    final paint = Paint()
      ..color = const Color(0x66FF603B)
      ..strokeWidth = 1;
    canvas.save();
    canvas.clipRect(dest);
    for (var x = 0; x <= w; x += cell) {
      final dx = dest.left + dest.width * (x / w);
      canvas.drawLine(Offset(dx, dest.top), Offset(dx, dest.bottom), paint);
    }
    for (var y = 0; y <= h; y += cell) {
      final dy = dest.top + dest.height * (y / h);
      canvas.drawLine(Offset(dest.left, dy), Offset(dest.right, dy), paint);
    }
    canvas.restore();
  }

  void _grid(Canvas canvas, Rect dest, int w, int h) {
    final paint = Paint()
      ..color = const Color(0x55F7F5EF)
      ..strokeWidth = 1;
    const step = 32;
    for (var x = 0; x <= w; x += step) {
      final dx = dest.left + dest.width * (x / w);
      canvas.drawLine(Offset(dx, dest.top), Offset(dx, dest.bottom), paint);
    }
    for (var y = 0; y <= h; y += step) {
      final dy = dest.top + dest.height * (y / h);
      canvas.drawLine(Offset(dest.left, dy), Offset(dest.right, dy), paint);
    }
  }

  void _guides(Canvas canvas, Rect dest) {
    final paint = Paint()
      ..color = const Color(0x883BA0FF)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(dest.center.dx, dest.top), Offset(dest.center.dx, dest.bottom), paint);
    canvas.drawLine(Offset(dest.left, dest.center.dy), Offset(dest.right, dest.center.dy), paint);
    final insetX = dest.width * 0.05;
    final insetY = dest.height * 0.05;
    canvas.drawRect(
      Rect.fromLTRB(dest.left + insetX, dest.top + insetY, dest.right - insetX, dest.bottom - insetY),
      paint..style = PaintingStyle.stroke,
    );
  }

  void _printBleed(Canvas canvas, Rect dest) {
    final bleed = Paint()
      ..color = const Color(0x66FF3B3B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final trim = Paint()
      ..color = const Color(0xAAF7F5EF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final safe = Paint()
      ..color = const Color(0x883BDBFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(dest.inflate(8), bleed);
    canvas.drawRect(dest, trim);
    canvas.drawRect(dest.deflate(dest.shortestSide * 0.04), safe);
  }

  void _perspective(Canvas canvas, Rect dest, Offset vanishing) {
    final vp = Offset(dest.left + dest.width * vanishing.dx, dest.top + dest.height * vanishing.dy);
    final paint = Paint()
      ..color = const Color(0x88FF603B)
      ..strokeWidth = 1;
    for (var i = 0; i <= 8; i++) {
      final t = i / 8;
      canvas.drawLine(vp, Offset(dest.left + dest.width * t, dest.bottom), paint);
      canvas.drawLine(vp, Offset(dest.left, dest.top + dest.height * t), paint);
      canvas.drawLine(vp, Offset(dest.right, dest.top + dest.height * t), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CanvasCompositePainter oldDelegate) =>
      oldDelegate.revision != revision ||
      oldDelegate.image != image ||
      oldDelegate.scale != scale ||
      oldDelegate.pan != pan ||
      oldDelegate.docW != docW ||
      oldDelegate.docH != docH ||
      oldDelegate.showGrid != showGrid ||
      oldDelegate.showPixelGrid != showPixelGrid ||
      oldDelegate.pixelScale != pixelScale ||
      oldDelegate.nearestNeighbor != nearestNeighbor ||
      oldDelegate.showGuides != showGuides ||
      oldDelegate.showPrintBleed != showPrintBleed ||
      oldDelegate.showPerspective != showPerspective ||
      oldDelegate.perspectiveVanishing != perspectiveVanishing ||
      oldDelegate.photoSplit != photoSplit;
}

class LiveStrokePainter extends CustomPainter {
  LiveStrokePainter({
    required this.image,
    required this.scale,
    required this.pan,
    required this.docW,
    required this.docH,
    required this.token,
    required this.nearestNeighbor,
  });

  final ui.Image? image;
  final double scale;
  final Offset pan;
  final int docW;
  final int docH;
  final int token;
  final bool nearestNeighbor;

  @override
  void paint(Canvas canvas, Size size) {
    if (image == null) {
      return;
    }
    final view = CanvasViewTransform.of(size: size, docW: docW, docH: docH, scale: scale, pan: pan);
    paintImage(
      canvas: canvas,
      rect: view.dest,
      image: image!,
      fit: BoxFit.fill,
      filterQuality: nearestNeighbor ? FilterQuality.none : FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant LiveStrokePainter oldDelegate) =>
      oldDelegate.token != token ||
      oldDelegate.image != image ||
      oldDelegate.scale != scale ||
      oldDelegate.pan != pan ||
      oldDelegate.nearestNeighbor != nearestNeighbor;
}

class CropOverlayPainter extends CustomPainter {
  CropOverlayPainter({
    required this.crop,
    required this.scale,
    required this.pan,
    required this.docW,
    required this.docH,
    required this.token,
  });

  final Rect? crop;
  final double scale;
  final Offset pan;
  final int docW;
  final int docH;
  final int token;

  @override
  void paint(Canvas canvas, Size size) {
    final box = crop;
    if (box == null) {
      return;
    }
    final view = CanvasViewTransform.of(size: size, docW: docW, docH: docH, scale: scale, pan: pan);
    final left = view.origin.dx + box.left * view.fit * view.scale;
    final top = view.origin.dy + box.top * view.fit * view.scale;
    final rect = Rect.fromLTWH(left, top, box.width * view.fit * view.scale, box.height * view.fit * view.scale);
    final dim = Paint()..color = const Color(0x88000000);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(view.dest),
        Path()..addRect(rect),
      ),
      dim,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..color = const Color(0xFFFF603B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant CropOverlayPainter oldDelegate) =>
      oldDelegate.token != token ||
      oldDelegate.crop != crop ||
      oldDelegate.scale != scale ||
      oldDelegate.pan != pan;
}

class BrushCursorPainter extends CustomPainter {
  BrushCursorPainter({
    required this.hover,
    required this.brushSize,
    required this.tool,
    required this.scale,
    required this.pan,
    required this.docW,
    required this.docH,
    required this.token,
  });

  final Offset? hover;
  final double brushSize;
  final KotaTool tool;
  final double scale;
  final Offset pan;
  final int docW;
  final int docH;
  final int token;

  @override
  void paint(Canvas canvas, Size size) {
    final point = hover;
    if (point == null) {
      return;
    }
    final painting = tool == KotaTool.brush ||
        tool == KotaTool.pencil ||
        tool == KotaTool.airbrush ||
        tool == KotaTool.eraser ||
        tool == KotaTool.smudge ||
        tool == KotaTool.blur ||
        tool == KotaTool.sharpen;
    if (!painting) {
      return;
    }
    final view = CanvasViewTransform.of(size: size, docW: docW, docH: docH, scale: scale, pan: pan);
    final radius = (brushSize * 0.5 * view.fit * view.scale).clamp(2.0, 256.0);
    canvas.drawCircle(
      point,
      radius,
      Paint()
        ..color = const Color(0xCCF7F5EF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant BrushCursorPainter oldDelegate) =>
      oldDelegate.token != token ||
      oldDelegate.hover != hover ||
      oldDelegate.brushSize != brushSize ||
      oldDelegate.tool != tool ||
      oldDelegate.scale != scale ||
      oldDelegate.pan != pan;
}

class ReferenceWindow extends StatelessWidget {
  const ReferenceWindow({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    if (!controller.showReference || controller.referenceImage == null) {
      return const SizedBox.shrink();
    }
    return Align(
      alignment: Alignment.topRight,
      child: Container(
        width: 220,
        height: 180,
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF232325),
          border: Border.all(color: const Color(0xFFFF603B)),
        ),
        child: const Center(child: Text('Reference', style: TextStyle(fontSize: 11))),
      ),
    );
  }
}
