import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Desktop drag-and-drop wrapper. No-ops in widget tests and on platforms
/// without a drop plugin.
class FileDropRegion extends StatefulWidget {
  const FileDropRegion({
    super.key,
    required this.child,
    required this.onDrop,
  });

  final Widget child;
  final Future<void> Function(Uint8List bytes, String name) onDrop;

  @override
  State<FileDropRegion> createState() => _FileDropRegionState();
}

class _FileDropRegionState extends State<FileDropRegion> {
  bool _hover = false;

  bool get _enabled {
    if (kIsWeb) {
      return false;
    }
    if (const bool.fromEnvironment('FLUTTER_TEST')) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux;
  }

  @override
  Widget build(BuildContext context) {
    if (!_enabled) {
      return widget.child;
    }
    return DropTarget(
      onDragEntered: (_) => setState(() => _hover = true),
      onDragExited: (_) => setState(() => _hover = false),
      onDragDone: (detail) async {
        setState(() => _hover = false);
        for (final file in detail.files) {
          final bytes = await file.readAsBytes();
          await widget.onDrop(bytes, file.name);
        }
      },
      child: Stack(
        children: [
          widget.child,
          if (_hover)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x66FF603B),
                child: Center(
                  child: Text(
                    'Drop to open or import',
                    style: TextStyle(color: Colors.white, fontSize: 22),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
