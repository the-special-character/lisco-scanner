import 'package:flutter/material.dart';

enum SaveType { lead, contact }

class SaveTypeSelector extends StatelessWidget {
  const SaveTypeSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final SaveType value;
  final ValueChanged<SaveType> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<SaveType>(
      segments: const [
        ButtonSegment(value: SaveType.lead, label: Text('Lead')),
        ButtonSegment(value: SaveType.contact, label: Text('Contact')),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

