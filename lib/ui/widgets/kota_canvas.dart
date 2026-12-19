import 'dart:ui' as ui;

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/brush_preset.dart';
import '../../models/tools.dart';
import '../../state/editor_controller.dart';
import 'ps_context_menu.dart';

class KotaCanvas extends StatefulWidget {
  const KotaCanvas({super.key, required this.controller});

  final EditorController controller;

  @override
  State<KotaCanvas> createState() => _KotaCanvasState();
}

class _KotaCanvasState extends State<KotaCanvas> {
  EditorController get c => widget.controller;
  double get _scale => c.viewScale;
  Offset get _pan => c.viewPan;
  bool _panning = false;

  Offset _toDoc(Offset local, Size size) {
    final docW = c.document.width.toDouble();
    final docH = c.document.height.toDouble();
    final fit = (size.width / docW < size.height / docH) ? size.width / docW : size.height / docH;
    final drawW = docW * fit * _scale;
    final drawH = docH * fit * _scale;
    final origin = Offset((size.width - drawW) / 2 + _pan.dx, (size.height - drawH) / 2 + _pan.dy);
    return Offset(
      ((local.dx - origin.dx) / (fit * _scale)).clamp(0, docW - 1),
      ((local.dy - origin.dy) / (fit * _scale)).clamp(0, docH - 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return Listener(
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
            final p = _toDoc(e.localPosition, size);
            final pressure = (!c.prefs.pressureSensitivity || e.pressure == 0) ? 1.0 : e.pressure;
            c.beginStroke(StrokePoint(p.dx, p.dy, pressure: pressure, tilt: e.tilt));
          },
          onPointerMove: (e) {
            if (e.buttons == kSecondaryMouseButton) {
              return;
            }
            if (_panning || c.tool == KotaTool.hand) {
              c.viewPan += e.delta;
              c.touch();
              return;
            }
            if (c.tool == KotaTool.zoom) {
              return;
            }
            final p = _toDoc(e.localPosition, size);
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
                c.viewScale = (c.viewScale * details.scale).clamp(0.2, 8);
                c.viewPan += details.focalPointDelta;
                c.touch();
              }
            },
            child: CustomPaint(
              painter: _CanvasPainter(controller: c, scale: _scale, pan: _pan),
              child: const SizedBox.expand(),
            ),
          ),
        );
      },
    );
  }
}

class _CanvasPainter extends CustomPainter {
  _CanvasPainter({required this.controller, required this.scale, required this.pan})
      : super(repaint: controller);

  final EditorController controller;
  final double scale;
  final Offset pan;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFF101012);
    canvas.drawRect(Offset.zero & size, bg);
    final image = controller.displayImage;
    final docW = controller.document.width.toDouble();
    final docH = controller.document.height.toDouble();
    final fit = (size.width / docW < size.height / docH) ? size.width / docW : size.height / docH;
    final drawW = docW * fit * scale;
    final drawH = docH * fit * scale;
    final origin = Offset((size.width - drawW) / 2 + pan.dx, (size.height - drawH) / 2 + pan.dy);
    final dest = Rect.fromLTWH(origin.dx, origin.dy, drawW, drawH);

    _checker(canvas, dest);
    if (image != null) {
      paintImage(canvas: canvas, rect: dest, image: image, fit: BoxFit.fill, filterQuality: FilterQuality.medium);
    }
    if (controller.showGrid) {
      _grid(canvas, dest, controller.document.width, controller.document.height);
    }
    if (controller.showPerspective) {
      _perspective(canvas, dest, controller.perspectiveVanishing);
    }
    if (controller.showGuides) {
      _guides(canvas, dest);
    }
    if (controller.showPrintBleed) {
      _printBleed(canvas, dest);
    }
    if (controller.workspace.name == 'photo' && controller.document.photo.showBeforeAfter) {
      final split = dest.left + dest.width * controller.document.photo.beforeAfter;
      canvas.drawLine(
        Offset(split, dest.top),
        Offset(split, dest.bottom),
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
    for (var y = dest.top; y < dest.bottom; y += cell) {
      for (var x = dest.left; x < dest.right; x += cell) {
        final odd = (((x - dest.left) / cell).floor() + ((y - dest.top) / cell).floor()).isOdd;
        canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), odd ? dark : light);
      }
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
  bool shouldRepaint(covariant _CanvasPainter oldDelegate) =>
      oldDelegate.controller.revision != controller.revision ||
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
    ui.Image? image;
    try {
      image = ui.decodeImageFromPixelsSync(
        controller.referenceImage!,
        controller.referenceWidth,
        controller.referenceHeight,
        ui.PixelFormat.rgba8888,
      );
    } catch (_) {
      image = null;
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
        child: RawImage(image: image, fit: BoxFit.contain),
      ),
    );
  }
}
