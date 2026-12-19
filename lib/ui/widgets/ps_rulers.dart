import 'package:material_ui/material_ui.dart';

import '../../core/ppi.dart';
import '../../state/editor_controller.dart';
import 'kota_canvas.dart';
import 'ps_chrome.dart';

class PsRulerCorner extends StatelessWidget {
  const PsRulerCorner({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onSecondaryTapDown: (details) => pickGridControls(context, details.globalPosition),
      child: Container(
        width: 18,
        height: 18,
        alignment: Alignment.center,
        color: PsChrome.bar(dark),
        child: Text(
          controller.rulerUnit.shortLabel,
          style: TextStyle(fontSize: 8, color: PsChrome.muted(dark)),
        ),
      ),
    );
  }

  Future<void> pickGridControls(BuildContext context, Offset global) async {
    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(global.dx, global.dy, global.dx, global.dy),
      items: [
        PopupMenuItem(value: 'pixelGrid', child: Text(controller.document.showPixelGrid ? 'Hide Pixel Grid' : 'Pixel Grid')),
        PopupMenuItem(value: 'snap', child: Text(controller.document.snapToPixel ? 'Snap to Pixel: On' : 'Snap to Pixel')),
        for (final cell in const <int>[1, 2, 4, 8, 16, 32, 64])
          PopupMenuItem(value: 'scale-$cell', child: Text('Pixel Scale $cell×$cell')),
        for (final unit in MeasureUnit.values)
          if (unit != MeasureUnit.pc) PopupMenuItem(value: 'unit-${unit.name}', child: Text(unit.menuLabel)),
      ],
    );
    if (selected == null) {
      return;
    }
    if (selected == 'pixelGrid') {
      controller.togglePixelGrid();
      return;
    }
    if (selected == 'snap') {
      controller.toggleSnapToPixel();
      return;
    }
    if (selected.startsWith('scale-')) {
      controller.setPixelScale(int.parse(selected.substring(6)));
      return;
    }
    if (selected.startsWith('unit-')) {
      final name = selected.substring(5);
      controller.setRulerUnit(MeasureUnit.values.firstWhere((unit) => unit.name == name));
    }
  }
}

class PsHorizontalRuler extends StatelessWidget {
  const PsHorizontalRuler({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[controller, controller.viewListenable]),
        builder: (context, _) {
          return GestureDetector(
            onSecondaryTapDown: (details) => PsRulerCorner(controller: controller).pickGridControls(context, details.globalPosition),
            child: CustomPaint(
              painter: _RulerPainter(controller: controller, horizontal: true),
              child: const SizedBox(height: 18, width: double.infinity),
            ),
          );
        },
      ),
    );
  }
}

class PsVerticalRuler extends StatelessWidget {
  const PsVerticalRuler({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[controller, controller.viewListenable]),
        builder: (context, _) {
          return GestureDetector(
            onSecondaryTapDown: (details) => PsRulerCorner(controller: controller).pickGridControls(context, details.globalPosition),
            child: CustomPaint(
              painter: _RulerPainter(controller: controller, horizontal: false),
              child: const SizedBox(width: 18, height: double.infinity),
            ),
          );
        },
      ),
    );
  }
}

class _RulerPainter extends CustomPainter {
  _RulerPainter({required this.controller, required this.horizontal});

  final EditorController controller;
  final bool horizontal;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = true;
    canvas.drawRect(Offset.zero & size, Paint()..color = PsChrome.bar(dark));
    final viewSize = controller.canvasViewSize;
    if (viewSize == Size.zero) {
      return;
    }
    final view = CanvasViewTransform.of(
      size: viewSize,
      docW: controller.document.width,
      docH: controller.document.height,
      scale: controller.viewScale,
      pan: controller.viewPan,
    );
    final ppi = controller.document.ppi;
    final unit = controller.rulerUnit;
    final docSpan = horizontal ? controller.document.width.toDouble() : controller.document.height.toDouble();
    final unitSpan = PpiMath.fromPixels(docSpan, unit, ppi);
    final step = _niceStep(unitSpan, horizontal ? size.width : size.height);
    final tick = Paint()
      ..color = PsChrome.muted(dark)
      ..strokeWidth = 1;
    final text = TextPainter(textDirection: TextDirection.ltr);
    for (var u = 0.0; u <= unitSpan + 0.0001; u += step) {
      final px = PpiMath.toPixels(u, unit, ppi).clamp(0, docSpan.round()).toDouble();
      if (horizontal) {
        final x = view.origin.dx + px * view.fit * view.scale;
        if (x < -20 || x > size.width + 20) continue;
        canvas.drawLine(Offset(x, size.height), Offset(x, size.height - 8), tick);
        text.text = TextSpan(text: _label(u, unit), style: TextStyle(fontSize: 8, color: PsChrome.ink(dark)));
        text.layout();
        text.paint(canvas, Offset(x + 2, 1));
      } else {
        final y = view.origin.dy + px * view.fit * view.scale;
        if (y < -20 || y > size.height + 20) continue;
        canvas.drawLine(Offset(size.width, y), Offset(size.width - 8, y), tick);
        text.text = TextSpan(text: _label(u, unit), style: TextStyle(fontSize: 8, color: PsChrome.ink(dark)));
        text.layout();
        canvas.save();
        canvas.translate(1, y + 2);
        canvas.rotate(-1.5708);
        text.paint(canvas, Offset.zero);
        canvas.restore();
      }
    }
  }

  double _niceStep(double unitSpan, double pixels) {
    if (unitSpan <= 0 || pixels <= 0) {
      return 1;
    }
    final target = unitSpan / (pixels / 64).clamp(2, 40);
    const steps = <double>[0.1, 0.25, 0.5, 1, 2, 5, 10, 25, 50, 100, 250, 500, 1000];
    for (final step in steps) {
      if (step >= target) {
        return step;
      }
    }
    return 1000;
  }

  String _label(double value, MeasureUnit unit) {
    if (unit == MeasureUnit.px) {
      return value.round().toString();
    }
    return value == value.roundToDouble() ? value.round().toString() : value.toStringAsFixed(1);
  }

  @override
  bool shouldRepaint(covariant _RulerPainter oldDelegate) =>
      oldDelegate.horizontal != horizontal ||
      oldDelegate.controller.viewScale != controller.viewScale ||
      oldDelegate.controller.viewPan != controller.viewPan ||
      oldDelegate.controller.rulerUnit != controller.rulerUnit ||
      oldDelegate.controller.document.ppi != controller.document.ppi ||
      oldDelegate.controller.document.width != controller.document.width ||
      oldDelegate.controller.document.height != controller.document.height ||
      oldDelegate.controller.canvasViewSize != controller.canvasViewSize;
}
