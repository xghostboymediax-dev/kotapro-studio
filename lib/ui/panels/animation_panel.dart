import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../state/editor_controller.dart';

class AnimationPanel extends StatefulWidget {
  const AnimationPanel({super.key, required this.controller});

  final EditorController controller;

  @override
  State<AnimationPanel> createState() => _AnimationPanelState();
}

class _AnimationPanelState extends State<AnimationPanel> {
  Timer? _timer;

  EditorController get c => widget.controller;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _togglePlay() {
    if (c.playing) {
      _timer?.cancel();
      c.playing = false;
      setState(() {});
      return;
    }
    if (c.document.frames.isEmpty) {
      c.addFrame();
    }
    c.playing = true;
    _timer = Timer.periodic(Duration(milliseconds: (1000 / c.document.fps).round()), (_) {
      if (c.document.frames.isEmpty) return;
      final next = (c.document.currentFrame + 1) % c.document.frames.length;
      c.selectFrame(next);
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            spacing: 4,
            children: [
              IconButton(onPressed: c.addFrame, icon: const Icon(Icons.add), tooltip: 'Add frame'),
              IconButton(onPressed: c.duplicateFrame, icon: const Icon(Icons.copy), tooltip: 'Duplicate frame'),
              IconButton(onPressed: c.deleteFrame, icon: const Icon(Icons.delete_outline), tooltip: 'Delete frame'),
              IconButton(
                onPressed: _togglePlay,
                icon: Icon(c.playing ? Icons.pause : Icons.play_arrow),
                tooltip: 'Play',
              ),
              FilterChip(
                label: const Text('Onion skin'),
                selected: c.onionSkin,
                onSelected: (v) {
                  c.onionSkin = v;
                  c.touch();
                },
              ),
            ],
          ),
        ),
        Row(
          children: [
            const SizedBox(width: 12),
            const Text('FPS'),
            Expanded(
              child: Slider(
                value: c.document.fps.toDouble(),
                min: 1,
                max: 30,
                divisions: 29,
                label: '${c.document.fps}',
                onChanged: (v) {
                  c.document.fps = v.round();
                  c.touch();
                },
              ),
            ),
          ],
        ),
        if (c.document.frames.isNotEmpty)
          Row(
            children: [
              const SizedBox(width: 12),
              const Text('Hold'),
              Expanded(
                child: Slider(
                  value: c.document.frames[c.document.currentFrame].hold.toDouble(),
                  min: 1,
                  max: 12,
                  divisions: 11,
                  onChanged: (v) => c.setFrameHold(v.round()),
                ),
              ),
            ],
          ),
        Expanded(
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: c.document.frames.length,
            itemBuilder: (context, index) {
              final selected = index == c.document.currentFrame;
              Color tint = const Color(0xFF232325);
              if (c.onionSkin && index == c.document.currentFrame - 1) {
                tint = const Color(0xFF3B2A2A);
              } else if (c.onionSkin && index == c.document.currentFrame + 1) {
                tint = const Color(0xFF2A332A);
              }
              return GestureDetector(
                onTap: () => c.selectFrame(index),
                child: Container(
                  width: 72,
                  margin: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: tint,
                    border: Border.all(color: selected ? const Color(0xFFFF603B) : const Color(0xFF3A3A3E)),
                  ),
                  child: Center(child: Text('${index + 1}')),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            spacing: 8,
            children: [
              OutlinedButton(onPressed: c.exportGif, child: const Text('Export GIF')),
              OutlinedButton(onPressed: c.exportPngSequence, child: const Text('PNG sequence')),
            ],
          ),
        ),
      ],
    );
  }
}
