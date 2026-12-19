import 'package:material_ui/material_ui.dart';

class PsCascadeEntry {
  const PsCascadeEntry.item({
    required this.id,
    required this.label,
    required this.icon,
    this.shortcut,
    this.enabled = true,
  })  : children = const <PsCascadeEntry>[],
        divider = false;

  const PsCascadeEntry.submenu({
    required this.label,
    required this.icon,
    required this.children,
  })  : id = '',
        shortcut = null,
        enabled = true,
        divider = false;

  const PsCascadeEntry.divider()
      : id = '',
        label = '',
        icon = Icons.remove,
        shortcut = null,
        enabled = true,
        children = const <PsCascadeEntry>[],
        divider = true;

  final String id;
  final String label;
  final IconData icon;
  final String? shortcut;
  final bool enabled;
  final List<PsCascadeEntry> children;
  final bool divider;

  bool get isSubmenu => children.isNotEmpty;
}

Future<String?> showPsCascadeMenu({
  required BuildContext context,
  required Offset globalPosition,
  required List<PsCascadeEntry> entries,
}) {
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss menu',
    barrierColor: Colors.transparent,
    pageBuilder: (context, _, _) {
      return _CascadeMenuHost(globalPosition: globalPosition, entries: entries);
    },
  );
}

class _CascadeMenuHost extends StatefulWidget {
  const _CascadeMenuHost({required this.globalPosition, required this.entries});

  final Offset globalPosition;
  final List<PsCascadeEntry> entries;

  @override
  State<_CascadeMenuHost> createState() => _CascadeMenuHostState();
}

class _CascadeMenuHostState extends State<_CascadeMenuHost> {
  int? openIndex;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    const width = 268.0;
    final maxHeight = (size.height - 16).clamp(180.0, 560.0);
    final left = widget.globalPosition.dx.clamp(8.0, (size.width - width - 8).clamp(8.0, size.width));
    final top = widget.globalPosition.dy.clamp(8.0, (size.height - maxHeight - 8).clamp(8.0, size.height));
    final openRight = left + width + 240 < size.width;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => Navigator.pop(context),
              onSecondaryTap: () => Navigator.pop(context),
            ),
          ),
          Positioned(
            left: left,
            top: top,
            child: _MenuPanel(
              entries: widget.entries,
              width: width,
              maxHeight: maxHeight,
              openIndex: openIndex,
              onHover: (index) => setState(() => openIndex = index),
              onSelect: (id) => Navigator.pop(context, id),
            ),
          ),
          if (openIndex != null && widget.entries[openIndex!].isSubmenu)
            Positioned(
              left: openRight ? left + width - 2 : (left - 240).clamp(8.0, size.width - 240),
              top: (top + openIndex! * 30).clamp(8.0, size.height - 180),
              child: _MenuPanel(
                entries: widget.entries[openIndex!].children,
                width: 240,
                maxHeight: maxHeight,
                openIndex: null,
                onHover: (_) {},
                onSelect: (id) => Navigator.pop(context, id),
              ),
            ),
        ],
      ),
    );
  }
}

class _MenuPanel extends StatelessWidget {
  const _MenuPanel({
    required this.entries,
    required this.width,
    required this.maxHeight,
    required this.openIndex,
    required this.onHover,
    required this.onSelect,
  });

  final List<PsCascadeEntry> entries;
  final double width;
  final double maxHeight;
  final int? openIndex;
  final ValueChanged<int?> onHover;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      elevation: 10,
      color: dark ? const Color(0xFF2B2B2E) : const Color(0xFFF4F1EA),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: dark ? const Color(0xFF4A4A50) : const Color(0xFFC8C2B4)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight, minWidth: width, maxWidth: width),
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 4),
          shrinkWrap: true,
          itemCount: entries.length,
          itemBuilder: (context, index) {
            final entry = entries[index];
            if (entry.divider) {
              return const Divider(height: 8);
            }
            final selected = openIndex == index;
            return MouseRegion(
              onEnter: (_) => onHover(entry.isSubmenu ? index : null),
              child: InkWell(
                onTap: entry.enabled
                    ? () {
                        if (entry.isSubmenu) {
                          onHover(index);
                        } else {
                          onSelect(entry.id);
                        }
                      }
                    : null,
                child: Container(
                  height: 30,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  color: selected ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.16) : null,
                  child: Row(
                    children: [
                      Icon(entry.icon, size: 15, color: entry.enabled ? null : Theme.of(context).disabledColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          entry.label,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: entry.enabled ? null : Theme.of(context).disabledColor,
                          ),
                        ),
                      ),
                      if (entry.shortcut != null)
                        Text(entry.shortcut!, style: const TextStyle(fontSize: 10, color: Color(0xFF9A968C))),
                      if (entry.isSubmenu) const Icon(Icons.chevron_right, size: 16),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
