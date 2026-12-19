import 'package:material_ui/material_ui.dart';

import '../../core/brand.dart';
import '../../core/kp_limits.dart';
import '../../core/prefs/app_prefs.dart';
import '../../core/theme/kota_theme.dart';

class PreferencesPanel extends StatelessWidget {
  const PreferencesPanel({super.key, required this.prefs, required this.onClose});

  final AppPrefs prefs;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Preferences'),
      content: SizedBox(
        width: 480,
        child: ListView(
          shrinkWrap: true,
          children: [
            const Text('Theme'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Dark Mode'),
                  selected: prefs.theme == KotaThemeKind.dark,
                  onSelected: (_) {
                    prefs.theme = KotaThemeKind.dark;
                    prefs.persist();
                  },
                ),
                ChoiceChip(
                  label: const Text('Classic Light'),
                  selected: prefs.theme == KotaThemeKind.light,
                  onSelected: (_) {
                    prefs.theme = KotaThemeKind.light;
                    prefs.persist();
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Default mode'),
            SegmentedButton<WorkspaceMode>(
              segments: const [
                ButtonSegment(value: WorkspaceMode.simple, label: Text('Simple')),
                ButtonSegment(value: WorkspaceMode.studio, label: Text('Studio')),
              ],
              selected: {prefs.defaultMode == WorkspaceMode.photo ? WorkspaceMode.studio : prefs.defaultMode},
              onSelectionChanged: (v) {
                prefs.defaultMode = v.first;
                prefs.persist();
              },
            ),
            const SizedBox(height: 12),
            const Text('Toolbar side'),
            SegmentedButton<ToolbarSide>(
              segments: const [
                ButtonSegment(value: ToolbarSide.left, label: Text('Left')),
                ButtonSegment(value: ToolbarSide.right, label: Text('Right')),
              ],
              selected: {prefs.toolbarSide},
              onSelectionChanged: (v) {
                prefs.toolbarSide = v.first;
                prefs.persist();
              },
            ),
            const SizedBox(height: 12),
            Text('UI scale ${prefs.uiScale.toStringAsFixed(2)}'),
            Slider(
              value: prefs.uiScale,
              min: 0.8,
              max: 1.4,
              onChanged: (v) {
                prefs.uiScale = v;
                prefs.persist();
              },
            ),
            const Text('Canvas / Performance'),
            if (!kKpLite)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Lite memory-saver'),
                subtitle: const Text('Use Lite canvas, undo, and cache limits on desktop'),
                value: prefs.memorySaver,
                onChanged: (v) {
                  prefs.memorySaver = v;
                  prefs.persist();
                },
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Brush cursor'),
              value: prefs.brushCursor,
              onChanged: (v) {
                prefs.brushCursor = v;
                prefs.persist();
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Pressure sensitivity'),
              value: prefs.pressureSensitivity,
              onChanged: (v) {
                prefs.pressureSensitivity = v;
                prefs.persist();
              },
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Default save format'),
              subtitle: Text('.kdp KotaPro Document'),
            ),
            const Text('Accent'),
            Wrap(
              spacing: 8,
              children: KotaBrand.accentChoices
                  .map(
                    (c) => GestureDetector(
                      onTap: () {
                        prefs.accent = c;
                        prefs.persist();
                      },
                      child: CircleAvatar(backgroundColor: c, radius: 14),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            prefs.resetDefaults();
          },
          child: const Text('Reset Defaults'),
        ),
        TextButton(onPressed: onClose, child: const Text('Close')),
      ],
    );
  }
}
