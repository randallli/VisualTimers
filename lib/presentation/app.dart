import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/wall_clock.dart';
import '../domain/repositories/settings_repository.dart';
import '../domain/repositories/timer_catalog_repository.dart';
import '../domain/services/audio_service.dart';
import '../domain/timer/timer_engine.dart';
import 'gallery/gallery_screen.dart';
import 'settings/settings_cubit.dart';
import 'settings/settings_screen.dart';
import 'timer/rive_timer_view.dart';

class VisualTimerApp extends StatelessWidget {
  const VisualTimerApp({
    super.key,
    required this.clock,
    required this.settings,
    required this.catalog,
    required this.audio,
    this.controllerFactory,
  });

  final WallClock clock;
  final SettingsRepository settings;
  final TimerCatalogRepository catalog;
  final AudioService audio;

  /// Test-only seam: when supplied, all RiveTimerView instances bypass
  /// real .riv asset loading and use this controller. Production passes null.
  final RiveTimerControllerFactory? controllerFactory;

  @override
  Widget build(BuildContext context) {
    const engine = DefaultTimerEngine();
    Stream<DateTime> tickerSource() => Stream<DateTime>.periodic(
      const Duration(milliseconds: 100),
      (_) => clock.now(),
    );
    return BlocProvider<SettingsCubit>(
      create: (_) => SettingsCubit(settings),
      child: MaterialApp(
        title: 'VisualTimer',
        theme: ThemeData(useMaterial3: true),
        darkTheme: ThemeData.dark(useMaterial3: true),
        routes: {'/settings': (_) => const SettingsScreen()},
        home: GalleryScreen(
          catalog: catalog,
          clock: clock,
          ticker: tickerSource,
          engine: engine,
          settings: settings,
          audio: audio,
          controllerFactory: controllerFactory,
        ),
      ),
    );
  }
}
