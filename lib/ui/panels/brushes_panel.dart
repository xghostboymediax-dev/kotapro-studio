import 'package:material_ui/material_ui.dart';

import '../../brushes/brush_library.dart';
import '../../state/editor_controller.dart';

class BrushesPanel extends StatefulWidget {
  const BrushesPanel({super.key, required this.controller});

  final EditorController controller;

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
          padding: const EdgeInsets.all(8),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search 300 brushes',
              isDense: true,
            ),
            onChanged: (v) => setState(() => query = v),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FilterChip(
                  label: const Text('Favorites'),
                  selected: favoritesOnly,
                  onSelected: (v) => setState(() => favoritesOnly = v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FilterChip(
                  label: const Text('All'),
                  selected: category == null,
                  onSelected: (_) => setState(() => category = null),
                ),
              ),
              ...BrushLibrary.categories.map(
                (name) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    label: Text(name),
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
            itemBuilder: (context, index) {
              final preset = results[index];
              final fav = c.prefs.favoriteBrushIds.contains(preset.id);
              return ListTile(
                dense: true,
                selected: c.selectedBrushId == preset.id,
                title: Text(preset.name, overflow: TextOverflow.ellipsis),
                subtitle: Text(preset.category, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  icon: Icon(fav ? Icons.star : Icons.star_border),
                  onPressed: () {
                    c.prefs.toggleFavorite(preset.id);
                    setState(() {});
                  },
                ),
                onTap: () => c.selectBrush(preset),
              );
            },
          ),
        ),
        _customizer(c),
      ],
    );
  }

  Widget _customizer(EditorController c) {
    Widget row(String label, double value, double min, double max, ValueChanged<double> set) {
      return Row(
        children: [
          SizedBox(width: 78, child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: (v) {
                set(v);
                c.touch();
              },
            ),
          ),
        ],
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 220),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            row('Size', c.brush.size, 1, 128, (v) => c.brush.size = v),
            row('Opacity', c.brush.opacity, 0.05, 1, (v) => c.brush.opacity = v),
            row('Flow', c.brush.flow, 0.05, 1, (v) => c.brush.flow = v),
            row('Hardness', c.brush.hardness, 0, 1, (v) => c.brush.hardness = v),
            row('Spacing', c.brush.spacing, 0.04, 1.5, (v) => c.brush.spacing = v),
            row('Scatter', c.brush.scatter, 0, 1, (v) => c.brush.scatter = v),
            row('Stabilize', c.brush.stabilizer, 0, 0.9, (v) => c.brush.stabilizer = v),
          ],
        ),
      ),
    );
  }
}
