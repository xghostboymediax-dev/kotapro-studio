import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/prefs/app_prefs.dart';
import 'core/theme/kota_theme.dart';
import 'io/file_gateway.dart';
import 'state/editor_controller.dart';
import 'ui/home_screen.dart';
import 'ui/launch_gate.dart';

class KotaApp extends StatefulWidget {
  const KotaApp({super.key, this.prefs, this.files, this.showLaunchGate, this.initialFile});

  final AppPrefs? prefs;
  final FileGateway? files;
  final bool? showLaunchGate;
  final String? initialFile;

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
    await _openInitialFile(controller);
  }

  Future<void> _openInitialFile(EditorController controller) async {
    var path = widget.initialFile;
    path ??= await _pendingNativeFile();
    if (path == null || path.isEmpty) {
      return;
    }
    try {
      final file = File(path);
      if (await file.exists()) {
        await controller.openBytes(await file.readAsBytes(), filename: path);
      }
    } catch (_) {}
  }

  Future<String?> _pendingNativeFile() async {
    if (const bool.fromEnvironment('FLUTTER_TEST')) {
      return null;
    }
    try {
      const channel = MethodChannel('kotapro/open');
      return await channel
          .invokeMethod<String>('takePending')
          .timeout(const Duration(milliseconds: 400), onTimeout: () => null);
    } catch (_) {
      return null;
    }
  }

  void _onPrefs() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _prefs?.removeListener(_onPrefs);
    _controller?.dispose();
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
