import 'package:material_ui/material_ui.dart';

class CompactDockTab {
  const CompactDockTab({
    required this.id,
    required this.icon,
    required this.label,
  });

  final int id;
  final IconData icon;
  final String label;
}

class CompactDockTabBar extends StatelessWidget {
  const CompactDockTabBar({
    super.key,
    required this.tabs,
    required this.selectedId,
    required this.onSelected,
  });

  final List<CompactDockTab> tabs;
  final int selectedId;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final idle = dark ? const Color(0xFF2C2C30) : const Color(0xFFE8E4DA);
    final active = Theme.of(context).colorScheme.primary.withValues(alpha: 0.22);
    final border = dark ? const Color(0xFF45454C) : const Color(0xFFC8C2B4);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: tabs.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisExtent: 34,
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
        ),
        itemBuilder: (context, index) {
          final tab = tabs[index];
          final selected = tab.id == selectedId;
          return Tooltip(
            message: tab.label,
            child: Material(
              color: selected ? active : idle,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
                side: BorderSide(color: selected ? Theme.of(context).colorScheme.primary : border),
              ),
              child: InkWell(
                onTap: () => onSelected(tab.id),
                borderRadius: BorderRadius.circular(4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(tab.icon, size: 14),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        tab.label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class CompactIconAction extends StatelessWidget {
  const CompactIconAction({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.label,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          child: label == null
              ? Icon(icon, size: 16)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 14),
                    const SizedBox(width: 3),
                    Text(label!, style: const TextStyle(fontSize: 11)),
                  ],
                ),
        ),
      ),
    );
  }
}

class CompactSliderRow extends StatelessWidget {
  const CompactSliderRow({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 26,
      child: Row(
        children: [
          SizedBox(
            width: 68,
            child: Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                overlayShape: SliderComponentShape.noOverlay,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CompactSection extends StatelessWidget {
  const CompactSection({
    super.key,
    required this.title,
    required this.child,
    this.initiallyExpanded = true,
  });

  final String title;
  final Widget child;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        dense: true,
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 8),
        childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
        visualDensity: VisualDensity.compact,
        title: Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        children: [child],
      ),
    );
  }
}

class CompactToggleChip extends StatelessWidget {
  const CompactToggleChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.tooltip,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final chip = FilterChip(
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      label: Text(label, style: const TextStyle(fontSize: 11)),
      selected: selected,
      onSelected: onSelected,
    );
    return tooltip == null ? chip : Tooltip(message: tooltip!, child: chip);
  }
}
