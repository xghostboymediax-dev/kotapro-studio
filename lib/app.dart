import 'package:material_ui/material_ui.dart';

import 'core/prefs/app_prefs.dart';
import 'core/theme/kota_theme.dart';
import 'io/file_gateway.dart';
import 'state/editor_controller.dart';
import 'ui/home_screen.dart';
import 'ui/launch_gate.dart';

class KotaApp extends StatefulWidget {
  const KotaApp({super.key, this.prefs, this.files, this.showLaunchGate});

  final AppPrefs? prefs;
  final FileGateway? files;
  final bool? showLaunchGate;

  @override
  State<KotaApp> createState() => _KotaAppState();
}

class _KotaAppState extends State<KotaApp> {
  AppPrefs? _prefs;
  EditorController? _controller;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final prefs = widget.prefs ?? await AppPrefs.load();
    final controller = EditorController(prefs: prefs, files: widget.files);
    prefs.addListener(_onPrefs);
    setState(() {
      _prefs = prefs;
      _controller = controller;
    });
  }

  void _onPrefs() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _prefs?.removeListener(_onPrefs);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefs = _prefs;
    final controller = _controller;
    if (prefs == null || controller == null) {
      return const MaterialApp(home: Scaffold(body: Center(child: CircularProgressIndicator())));
    }
    return MaterialApp(
      title: prefs.limits.productName,
      debugShowCheckedModeBanner: false,
      theme: KotaTheme.of(prefs.theme, accent: prefs.accent),
      home: (widget.showLaunchGate ?? widget.prefs == null)
          ? LaunchGate(controller: controller)
          : HomeScreen(controller: controller),
    );
  }
}
