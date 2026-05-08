import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'settings_cubit.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: BlocBuilder<SettingsCubit, bool>(
        builder: (context, soundEnabled) => SwitchListTile(
          title: const Text('Sound on finish'),
          value: soundEnabled,
          onChanged: (v) => context.read<SettingsCubit>().toggleSound(v),
        ),
      ),
    );
  }
}
