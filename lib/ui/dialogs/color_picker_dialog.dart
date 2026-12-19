import 'package:material_ui/material_ui.dart';

import '../widgets/ps_color_picker.dart';

Future<int?> showColorPickerDialog(
  BuildContext context, {
  required int initial,
  int background = 0xFFFFFFFF,
  String title = 'Color Picker',
}) {
  return showDialog<int>(
    context: context,
    builder: (context) => _ColorPickerDialog(initial: initial, background: background, title: title),
  );
}

class _ColorPickerDialog extends StatefulWidget {
  const _ColorPickerDialog({
    required this.initial,
    required this.background,
    required this.title,
  });

  final int initial;
  final int background;
  final String title;

  @override
  State<_ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<_ColorPickerDialog> {
  late int color;

  @override
  void initState() {
    super.initState();
    color = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 320,
        height: 280,
        child: PsColorPicker(
          color: color,
          backgroundColor: widget.background,
          onChanged: (next) => setState(() => color = next),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(context, color),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
