import 'package:material_ui/material_ui.dart';

import '../../state/editor_controller.dart';
import 'ps_chrome.dart';

class PsDocumentTabs extends StatelessWidget {
  const PsDocumentTabs({super.key, required this.controller, required this.onNewTab});

  final EditorController controller;
  final VoidCallback onNewTab;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: PsChrome.bar(dark),
      child: Container(
        height: 28,
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: PsChrome.border(dark)))),
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var index = 0; index < controller.sessions.length; index++)
                      Builder(
                        builder: (context) {
                          final session = controller.sessions[index];
                          final active = index == controller.activeSessionIndex;
                          final zoom = ((active ? controller.viewScale : session.viewScale) * 100);
                          final zoomLabel = zoom == zoom.roundToDouble() ? zoom.round().toString() : zoom.toStringAsFixed(2);
                          final doc = active ? controller.document : session.document;
                          final label = '${doc.name}.kdp @ $zoomLabel% (${doc.activeLayer.name}, RGB/8)';
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(4, 3, 0, 0),
                            child: Material(
                              color: active ? PsChrome.raised(dark) : PsChrome.panel(dark),
                              child: InkWell(
                                onTap: () => controller.switchDocumentTab(index),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: PsChrome.border(dark)),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(label, style: TextStyle(fontSize: 11, color: PsChrome.ink(dark))),
                                      const SizedBox(width: 6),
                                      InkWell(
                                        onTap: () => controller.closeDocumentTab(index),
                                        child: Icon(Icons.close, size: 12, color: PsChrome.muted(dark)),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: 'New document tab',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              onPressed: onNewTab,
              icon: Icon(Icons.add, size: 16, color: PsChrome.ink(dark)),
            ),
          ],
        ),
      ),
    );
  }
}
