import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/wall_clock.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/repositories/timer_catalog_repository.dart';
import '../../domain/services/audio_service.dart';
import '../../domain/timer/timer_engine.dart';
import '../timer/rive_timer_view.dart';
import '../timer/timer_bloc.dart' show Ticker;
import '../timer/timer_screen.dart';
import 'gallery_card.dart';
import 'gallery_rotation_cubit.dart';
import 'gallery_rotation_state.dart';

class GalleryScreen extends StatelessWidget {
  const GalleryScreen({
    super.key,
    required this.catalog,
    required this.clock,
    required this.ticker,
    required this.engine,
    required this.settings,
    required this.audio,
    this.controllerFactory,
  });

  final TimerCatalogRepository catalog;
  final WallClock clock;
  final Ticker ticker;
  final TimerEngine engine;
  final SettingsRepository settings;
  final AudioService audio;
  final RiveTimerControllerFactory? controllerFactory;

  @override
  Widget build(BuildContext context) {
    final specs = catalog.all();
    return BlocProvider<GalleryRotationCubit>(
      create: (_) => GalleryRotationCubit(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('VisualTimer'),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () => Navigator.of(context).pushNamed('/settings'),
            ),
          ],
        ),
        body: BlocBuilder<GalleryRotationCubit, GalleryRotationState>(
          builder: (context, rotationState) => GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 1,
            ),
            itemCount: specs.length,
            itemBuilder: (context, index) => GalleryCard(
              index: index,
              spec: specs[index],
              isActive: rotationState.activeIndex == index,
              controllerFactory: controllerFactory,
              onVisibilityChanged: (cardIndex, isVisible) => context
                  .read<GalleryRotationCubit>()
                  .setVisibility(cardIndex, isVisible),
              onCycleComplete: () =>
                  context.read<GalleryRotationCubit>().advance(),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TimerScreen(
                    spec: specs[index],
                    clock: clock,
                    ticker: ticker,
                    engine: engine,
                    settings: settings,
                    audio: audio,
                    controllerFactory: controllerFactory,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
