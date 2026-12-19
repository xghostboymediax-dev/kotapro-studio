import 'package:material_ui/material_ui.dart';

import '../brand.dart';

enum KotaThemeKind { dark, light }

class KotaTheme {
  static ThemeData dark({Color accent = KotaBrand.vermilion}) {
    final scheme = ColorScheme.dark(
      primary: accent,
      onPrimary: KotaBrand.porcelain,
      secondary: accent,
      surface: KotaBrand.graphite,
      onSurface: KotaBrand.porcelain,
      error: const Color(0xFFFF6B6B),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: KotaBrand.carbon,
      canvasColor: KotaBrand.carbon,
      dividerColor: const Color(0xFF3A3A3E),
      appBarTheme: const AppBarTheme(
        backgroundColor: KotaBrand.graphite,
        foregroundColor: KotaBrand.porcelain,
        elevation: 0,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        thumbColor: accent,
        inactiveTrackColor: const Color(0xFF3A3A3E),
      ),
      tooltipTheme: const TooltipThemeData(
        waitDuration: Duration(milliseconds: 400),
      ),
    );
  }

  static ThemeData light({Color accent = KotaBrand.vermilion}) {
    final scheme = ColorScheme.light(
      primary: accent,
      onPrimary: KotaBrand.porcelain,
      secondary: accent,
      surface: KotaBrand.lightPanel,
      onSurface: KotaBrand.lightInk,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: KotaBrand.lightCanvas,
      canvasColor: KotaBrand.lightCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: KotaBrand.lightPanel,
        foregroundColor: KotaBrand.lightInk,
        elevation: 0,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        thumbColor: accent,
      ),
    );
  }

  static ThemeData of(KotaThemeKind kind, {Color accent = KotaBrand.vermilion}) {
    return kind == KotaThemeKind.light ? light(accent: accent) : dark(accent: accent);
  }
}
