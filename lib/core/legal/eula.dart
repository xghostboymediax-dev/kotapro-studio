import 'package:flutter/services.dart';

const String kEulaAssetPath = 'assets/legal/eula.txt';

const String kEulaFallback = '''
KotaPro End User License Agreement

In short: you may use KotaPro. Do not duplicate, copy, share, or redistribute the software or the installer.

Do not copy, duplicate, share, upload, sell, rent, lend, or redistribute KotaPro, its installer, or any part of the software.
Each person or studio that uses KotaPro needs their own legitimate copy.

Paintings, photos, and projects you create with KotaPro belong to you.

If you do not agree, do not install or open KotaPro.
''';

Future<String> loadEulaText() async {
  try {
    return await rootBundle.loadString(kEulaAssetPath);
  } catch (_) {
    return kEulaFallback;
  }
}
