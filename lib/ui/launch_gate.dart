import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';
import '../core/kp_limits.dart';
import '../core/legal/eula.dart';
import '../core/prefs/app_prefs.dart';
import '../state/editor_controller.dart';
import 'home_screen.dart';

class LaunchGate extends StatefulWidget {
  const LaunchGate({super.key, required this.controller});

  final EditorController controller;

  @override
  State<LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<LaunchGate> {
  bool _splashDone = false;
  String? _eula;

  AppPrefs get _prefs => widget.controller.prefs;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final eula = await loadEulaText();
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    setState(() {
      _eula = eula;
      _splashDone = true;
    });
  }

  Future<void> _accept() async {
    _prefs.eulaAccepted = true;
    await _prefs.persist();
  }

  @override
  Widget build(BuildContext context) {
    if (!_splashDone) {
      return const _SplashScreen();
    }
    if (!_prefs.eulaAccepted) {
      return _LicenseScreen(
        text: _eula ?? kEulaFallback,
        onAccept: _accept,
      );
    }
    return HomeScreen(controller: widget.controller);
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    final name = TrackLimits.current.productName.toUpperCase();
    return Scaffold(
      backgroundColor: KotaBrand.carbon,
      body: Stack(
        children: [
          const Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: ColoredBox(color: KotaBrand.vermilion, child: SizedBox(width: 6)),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const KotaMark(size: 108),
                const SizedBox(height: 28),
                Text(
                  name,
                  style: const TextStyle(
                    color: KotaBrand.porcelain,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 4.2,
                  ),
                ),
                const SizedBox(height: 10),
                Container(width: 72, height: 2, color: KotaBrand.vermilion),
                const SizedBox(height: 12),
                Text(
                  kKpLite ? 'TABLET EDITION' : 'PAINT  ·  PHOTO  ·  MOTION',
                  style: const TextStyle(
                    color: KotaBrand.porcelainMuted,
                    fontSize: 12,
                    letterSpacing: 2.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LicenseScreen extends StatefulWidget {
  const _LicenseScreen({required this.text, required this.onAccept});

  final String text;
  final Future<void> Function() onAccept;

  @override
  State<_LicenseScreen> createState() => _LicenseScreenState();
}

class _LicenseScreenState extends State<_LicenseScreen> {
  bool _agreed = false;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KotaBrand.carbon,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      KotaMark(size: 42),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'License agreement',
                              style: TextStyle(
                                color: KotaBrand.porcelain,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Read this before you use KotaPro.',
                              style: TextStyle(color: KotaBrand.porcelainMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    color: KotaBrand.graphite,
                    child: const Text(
                      'Do not duplicate, copy, share, or redistribute KotaPro or its installer.',
                      style: TextStyle(
                        color: KotaBrand.vermilion,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFF121214),
                        border: Border.all(color: const Color(0xFF3A3A3E)),
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          widget.text,
                          style: const TextStyle(
                            color: KotaBrand.porcelain,
                            height: 1.45,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    value: _agreed,
                    onChanged: (value) => setState(() => _agreed = value ?? false),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: KotaBrand.vermilion,
                    title: const Text(
                      'I have read and agree to the license agreement.',
                      style: TextStyle(color: KotaBrand.porcelain),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton(
                        onPressed: () => SystemNavigator.pop(),
                        child: const Text('Decline'),
                      ),
                      const Spacer(),
                      FilledButton(
                        onPressed: !_agreed || _saving
                            ? null
                            : () async {
                                setState(() => _saving = true);
                                await widget.onAccept();
                              },
                        child: const Text('Accept and continue'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
