import 'package:material_ui/material_ui.dart';

import '../../brushes/brush_library.dart';
import '../../state/editor_controller.dart';
import '../widgets/compact_controls.dart';

class BrushesPanel extends StatefulWidget {
  const BrushesPanel({super.key, required this.controller, this.compact = false});

  final EditorController controller;
  final bool compact;

  @override
  State<BrushesPanel> createState() => _BrushesPanelState();
}

class _BrushesPanelState extends State<BrushesPanel> {
  String query = '';
  String? category;
  bool favoritesOnly = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final results = BrushLibrary.search(
      query,
      category: category,
      favoritesOnly: favoritesOnly ? c.prefs.favoriteBrushIds : null,
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 2),
          child: TextField(
            style: const TextStyle(fontSize: 12),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search, size: 16),
              hintText: 'Search brushes',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            ),
            onChanged: (v) => setState(() => query = v),
          ),
        ),
        SizedBox(
          height: 32,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            children: [
              CompactToggleChip(
                label: 'Favs',
                tooltip: 'Favorites',
                selected: favoritesOnly,
                onSelected: (v) => setState(() => favoritesOnly = v),
              ),
              const SizedBox(width: 4),
              CompactToggleChip(
                label: 'All',
                selected: category == null,
                onSelected: (_) => setState(() => category = null),
              ),
              ...BrushLibrary.categories.map(
                (name) => Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: CompactToggleChip(
                    label: name,
                    selected: category == name,
                    onSelected: (_) => setState(() => category = name),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: results.length,
            itemExtent: 28,
            itemBuilder: (context, index) {
              final preset = results[index];
              final fav = c.prefs.favoriteBrushIds.contains(preset.id);
              final selected = c.selectedBrushId == preset.id;
              return Material(
                color: selected ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.16) : Colors.transparent,
                child: InkWell(
                  onTap: () => c.selectBrush(preset),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            preset.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        Text(preset.category, style: const TextStyle(fontSize: 10)),
                        CompactIconAction(
                          tooltip: fav ? 'Unfavorite' : 'Favorite',
                          icon: fav ? Icons.star : Icons.star_border,
                          onPressed: () {
                            c.prefs.toggleFavorite(preset.id);
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (!widget.compact)
          CompactSection(
            title: 'Brush settings',
            child: Column(
              children: [
                CompactSliderRow(label: 'Size', value: c.brush.size, min: 1, max: 128, onChanged: (v) { c.brush.size = v; c.touch(); }),
                CompactSliderRow(label: 'Opacity', value: c.brush.opacity, min: 0.05, max: 1, onChanged: (v) { c.brush.opacity = v; c.touch(); }),
                CompactSliderRow(label: 'Flow', value: c.brush.flow, min: 0.05, max: 1, onChanged: (v) { c.brush.flow = v; c.touch(); }),
                CompactSliderRow(label: 'Hardness', value: c.brush.hardness, min: 0, max: 1, onChanged: (v) { c.brush.hardness = v; c.touch(); }),
                CompactSliderRow(label: 'Spacing', value: c.brush.spacing, min: 0.04, max: 1.5, onChanged: (v) { c.brush.spacing = v; c.touch(); }),
                CompactSliderRow(label: 'Scatter', value: c.brush.scatter, min: 0, max: 1, onChanged: (v) { c.brush.scatter = v; c.touch(); }),
                CompactSliderRow(label: 'Stabilize', value: c.brush.stabilizer, min: 0, max: 0.9, onChanged: (v) { c.brush.stabilizer = v; c.touch(); }),
              ],
            ),
          ),
      ],
    );
  }
}
