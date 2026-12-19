import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main(List<String> args) {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(KotaApp(initialFile: _firstFileArg(args)));
}

String? _firstFileArg(List<String> args) {
  for (final arg in args) {
    if (arg.startsWith('-')) {
      continue;
    }
    return arg;
  }
  return null;
}
