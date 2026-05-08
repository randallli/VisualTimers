import 'package:flutter/material.dart';

import '../../domain/settings/settings_defaults.dart';

class DurationChips extends StatelessWidget {
  const DurationChips({
    super.key,
    required this.selected,
    required this.onSelected,
    this.enabled = true,
  });

  final int selected;
  final ValueChanged<int> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        for (final sec in kPresetDurationsSec)
          ChoiceChip(
            label: Text(_label(sec)),
            selected: sec == selected,
            onSelected: enabled ? (_) => onSelected(sec) : null,
          ),
      ],
    );
  }

  static String _label(int sec) {
    final minutes = sec ~/ 60;
    return '${minutes}m';
  }
}
