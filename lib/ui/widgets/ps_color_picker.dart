import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

String colorToHex(int argb) {
  final rgb = argb & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

int? parseHexColor(String raw) {
  var text = raw.trim();
  if (text.startsWith('#')) text = text.substring(1);
  if (text.length == 3) {
    text = text.split('').map((c) => '$c$c').join();
  }
  if (text.length != 6) return null;
  final value = int.tryParse(text, radix: 16);
  if (value == null) return null;
  return 0xFF000000 | value;
}

({int c, int m, int y, int k}) rgbToCmyk(int argb) {
  final r = ((argb >> 16) & 0xFF) / 255;
  final g = ((argb >> 8) & 0xFF) / 255;
  final b = (argb & 0xFF) / 255;
  final k = 1 - [r, g, b].reduce((a, b) => a > b ? a : b);
  if (k >= 0.999) return (c: 0, m: 0, y: 0, k: 100);
  final c = ((1 - r - k) / (1 - k) * 100).round();
  final m = ((1 - g - k) / (1 - k) * 100).round();
  final y = ((1 - b - k) / (1 - k) * 100).round();
  return (c: c, m: m, y: y, k: (k * 100).round());
}

int cmykToRgb(int c, int m, int y, int k) {
  final kk = (k.clamp(0, 100)) / 100;
  final r = (255 * (1 - c.clamp(0, 100) / 100) * (1 - kk)).round();
  final g = (255 * (1 - m.clamp(0, 100) / 100) * (1 - kk)).round();
  final b = (255 * (1 - y.clamp(0, 100) / 100) * (1 - kk)).round();
  return 0xFF000000 | (r << 16) | (g << 8) | b;
}

class PsColorPicker extends StatefulWidget {
  const PsColorPicker({
    super.key,
    required this.color,
    required this.backgroundColor,
    required this.onChanged,
    this.onBackgroundTap,
  });

  final int color;
  final int backgroundColor;
  final ValueChanged<int> onChanged;
  final VoidCallback? onBackgroundTap;

  @override
  State<PsColorPicker> createState() => _PsColorPickerState();
}

class _PsColorPickerState extends State<PsColorPicker> {
  late final TextEditingController hex;
  String mode = 'RGB';

  @override
  void initState() {
    super.initState();
    hex = TextEditingController(text: colorToHex(widget.color));
  }

  @override
  void didUpdateWidget(covariant PsColorPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = colorToHex(widget.color);
    if (parseHexColor(hex.text) != widget.color) {
      hex.value = TextEditingValue(text: next, selection: TextSelection.collapsed(offset: next.length));
    }
  }

  @override
  void dispose() {
    hex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hsv = HSVColor.fromColor(Color(widget.color));
    final r = (widget.color >> 16) & 0xFF;
    final g = (widget.color >> 8) & 0xFF;
    final b = widget.color & 0xFF;
    final cmyk = rgbToCmyk(widget.color);
    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: HsvSquare(
                  hsv: hsv,
                  onChanged: (next) => widget.onChanged(next.toColor().toARGB32()),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 14,
                child: HueSlider(
                  hue: hsv.hue,
                  vertical: true,
                  onChanged: (hue) => widget.onChanged(hsv.withHue(hue).toColor().toARGB32()),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 28,
                child: Stack(
                  children: [
                    Positioned(
                      left: 8,
                      top: 16,
                      child: GestureDetector(
                        onTap: widget.onBackgroundTap,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: Color(widget.backgroundColor),
                            border: Border.all(color: Colors.white54),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 4,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: Color(widget.color),
                          border: Border.all(color: Colors.white70),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 22,
                child: TextField(
                  key: const ValueKey('hex-field'),
                  controller: hex,
                  style: const TextStyle(fontSize: 11),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
                    LengthLimitingTextInputFormatter(7),
                  ],
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: _applyHex,
                  onEditingComplete: () => _applyHex(hex.text),
                ),
              ),
            ),
            const SizedBox(width: 4),
            for (final label in const ['RGB', 'HSB', 'CMYK'])
              Padding(
                padding: const EdgeInsets.only(left: 2),
                child: InkWell(
                  onTap: () => setState(() => mode = label),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: mode == label ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (mode == 'RGB') ...[
          _channel('R', r.toDouble(), 255, (v) => widget.onChanged((widget.color & 0xFF00FFFF) | (v.round() << 16) | 0xFF000000)),
          _channel('G', g.toDouble(), 255, (v) => widget.onChanged((widget.color & 0xFFFF00FF) | (v.round() << 8) | 0xFF000000)),
          _channel('B', b.toDouble(), 255, (v) => widget.onChanged((widget.color & 0xFFFFFF00) | v.round() | 0xFF000000)),
        ] else if (mode == 'HSB') ...[
          _channel('H', hsv.hue, 360, (v) => widget.onChanged(hsv.withHue(v).toColor().toARGB32())),
          _channel('S', hsv.saturation * 100, 100, (v) => widget.onChanged(hsv.withSaturation(v / 100).toColor().toARGB32())),
          _channel('B', hsv.value * 100, 100, (v) => widget.onChanged(hsv.withValue(v / 100).toColor().toARGB32())),
        ] else ...[
          _channel('C', cmyk.c.toDouble(), 100, (v) => widget.onChanged(cmykToRgb(v.round(), cmyk.m, cmyk.y, cmyk.k))),
          _channel('M', cmyk.m.toDouble(), 100, (v) => widget.onChanged(cmykToRgb(cmyk.c, v.round(), cmyk.y, cmyk.k))),
          _channel('Y', cmyk.y.toDouble(), 100, (v) => widget.onChanged(cmykToRgb(cmyk.c, cmyk.m, v.round(), cmyk.k))),
          _channel('K', cmyk.k.toDouble(), 100, (v) => widget.onChanged(cmykToRgb(cmyk.c, cmyk.m, cmyk.y, v.round()))),
        ],
      ],
    );
  }

  void _applyHex(String raw) {
    final parsed = parseHexColor(raw);
    if (parsed == null) {
      hex.text = colorToHex(widget.color);
      return;
    }
    hex.text = colorToHex(parsed);
    widget.onChanged(parsed);
  }

  Widget _channel(String label, double value, double max, ValueChanged<double> onChanged) {
    return SizedBox(
      height: 18,
      child: Row(
        children: [
          SizedBox(width: 14, child: Text(label, style: const TextStyle(fontSize: 10))),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 2,
                overlayShape: SliderComponentShape.noOverlay,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4),
              ),
              child: Slider(value: value.clamp(0, max), min: 0, max: max, onChanged: onChanged),
            ),
          ),
          SizedBox(
            width: 28,
            child: Text(value.round().toString(), textAlign: TextAlign.right, style: const TextStyle(fontSize: 10)),
          ),
        ],
      ),
    );
  }
}

class HsvSquare extends StatelessWidget {
  const HsvSquare({super.key, required this.hsv, required this.onChanged});

  final HSVColor hsv;
  final ValueChanged<HSVColor> onChanged;

  void _update(Offset local, Size size) {
    final s = (local.dx / size.width).clamp(0.0, 1.0);
    final v = (1 - local.dy / size.height).clamp(0.0, 1.0);
    onChanged(hsv.withSaturation(s).withValue(v));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return GestureDetector(
          onPanDown: (d) => _update(d.localPosition, size),
          onPanUpdate: (d) => _update(d.localPosition, size),
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _HsvSquarePainter(hsv),
              child: const SizedBox.expand(),
            ),
          ),
        );
      },
    );
  }
}

class HueSlider extends StatelessWidget {
  const HueSlider({super.key, required this.hue, required this.onChanged, this.vertical = false});

  final double hue;
  final ValueChanged<double> onChanged;
  final bool vertical;

  void _update(Offset local, Size size) {
    final t = vertical ? (local.dy / size.height) : (local.dx / size.width);
    onChanged((t.clamp(0.0, 1.0)) * 360);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(
          constraints.maxWidth.isFinite ? constraints.maxWidth : 18,
          constraints.maxHeight.isFinite ? constraints.maxHeight : 18,
        );
        return GestureDetector(
          onPanDown: (d) => _update(d.localPosition, size),
          onPanUpdate: (d) => _update(d.localPosition, size),
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _HuePainter(vertical: vertical),
              child: SizedBox(width: vertical ? 14 : double.infinity, height: vertical ? double.infinity : 14),
            ),
          ),
        );
      },
    );
  }
}

class _HsvSquarePainter extends CustomPainter {
  _HsvSquarePainter(this.hsv);
  final HSVColor hsv;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final hue = HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor();
    canvas.drawRect(
      rect,
      Paint()..shader = LinearGradient(colors: [Colors.white, hue]).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black],
        ).createShader(rect),
    );
    final dx = hsv.saturation * size.width;
    final dy = (1 - hsv.value) * size.height;
    canvas.drawCircle(
      Offset(dx, dy),
      4,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(covariant _HsvSquarePainter oldDelegate) => oldDelegate.hsv != hsv;
}

class _HuePainter extends CustomPainter {
  _HuePainter({required this.vertical});
  final bool vertical;

  @override
  void paint(Canvas canvas, Size size) {
    const colors = [
      Color(0xFFFF0000),
      Color(0xFFFFFF00),
      Color(0xFF00FF00),
      Color(0xFF00FFFF),
      Color(0xFF0000FF),
      Color(0xFFFF00FF),
      Color(0xFFFF0000),
    ];
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
          end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
          colors: colors,
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _HuePainter oldDelegate) => oldDelegate.vertical != vertical;
}

const kPhotoshopSwatches = <int>[
  0xFF000000, 0xFFFFFFFF, 0xFFFF0000, 0xFF00FF00, 0xFF0000FF, 0xFF00FFFF, 0xFFFF00FF, 0xFFFFFF00,
  0xFFFF0000, 0xFFFF3300, 0xFFFF6600, 0xFFFF9900, 0xFFFFCC00, 0xFFFFFF00, 0xFFCCFF00, 0xFF99FF00,
  0xFF66FF00, 0xFF33FF00, 0xFF00FF00, 0xFF00FF33, 0xFF00FF66, 0xFF00FF99, 0xFF00FFCC, 0xFF00FFFF,
  0xFF00CCFF, 0xFF0099FF, 0xFF0066FF, 0xFF0033FF, 0xFF0000FF, 0xFF3300FF, 0xFF6600FF, 0xFF9900FF,
  0xFFCC00FF, 0xFFFF00FF, 0xFFFF00CC, 0xFFFF0099, 0xFFFF0066, 0xFFFF0033,
  0xFF000000, 0xFF111111, 0xFF222222, 0xFF333333, 0xFF444444, 0xFF555555, 0xFF666666, 0xFF777777,
  0xFF888888, 0xFF999999, 0xFFAAAAAA, 0xFFBBBBBB, 0xFFCCCCCC, 0xFFDDDDDD, 0xFFEEEEEE, 0xFFFFFFFF,
  0xFFFFCCCC, 0xFFFFE5CC, 0xFFFFFFCC, 0xFFE5FFCC, 0xFFCCFFCC, 0xFFCCFFE5, 0xFFCCFFFF, 0xFFCCE5FF,
  0xFFCCCCFF, 0xFFE5CCFF, 0xFFFFCCFF, 0xFFFFCCE5,
  0xFF5C3317, 0xFF8B5A2B, 0xFFC68642, 0xFFE0AC69, 0xFFF1C27D, 0xFFFFDBAC, 0xFF8D5524, 0xFFC68642,
  0xFF39FF14, 0xFFFF073A, 0xFF0FF0FC, 0xFFFFF01F, 0xFFFF6EC7, 0xFFBC13FE, 0xFFFF5F1F, 0xFF7CFC00,
];
