import 'package:material_ui/material_ui.dart';

class PsChrome {
  static Color bar(bool dark) => dark ? const Color(0xFF2B2B2B) : const Color(0xFFE8E4DA);
  static Color panel(bool dark) => dark ? const Color(0xFF323232) : const Color(0xFFF3F0E8);
  static Color raised(bool dark) => dark ? const Color(0xFF383838) : const Color(0xFFF7F5EF);
  static Color border(bool dark) => dark ? const Color(0xFF1E1E1E) : const Color(0xFFC8C2B4);
  static Color ink(bool dark) => dark ? const Color(0xFFE8E8E8) : const Color(0xFF1C1C1E);
  static Color muted(bool dark) => dark ? const Color(0xFFB0B0B0) : const Color(0xFF5C584E);
}
