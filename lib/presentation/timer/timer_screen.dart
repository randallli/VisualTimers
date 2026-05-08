import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/wall_clock.dart';
import '../../domain/entities/timer_spec.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/services/audio_service.dart';
import '../../domain/timer/timer_engine.dart';
import '../../domain/timer/timer_event.dart';
import '../../domain/timer/timer_side_effect.dart';
import '../../domain/timer/timer_state.dart';
import 'duration_chips.dart';
import 'rive_timer_view.dart';
import 'timer_bloc.dart';

class TimerScreen extends StatefulWidget {
  const TimerScreen({
    super.key,
    required this.spec,
    required this.clock,
    required this.ticker,
    required this.engine,
    required this.settings,
    required this.audio,
    this.controllerFactory,
  });

  final TimerSpec spec;
  final WallClock clock;
  final Ticker ticker;
  final TimerEngine engine;
  final SettingsRepository settings;
  final AudioService audio;
  final RiveTimerControllerFactory? controllerFactory;

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> with WidgetsBindingObserver {
  late final TimerBloc _bloc;
  // StreamController.broadcast().stream returns a fresh wrapper on each access.
  // Cache once so RiveTimerView sees a stable identity across rebuilds and
  // doesn't tear down its subscription (which could drop a FinishReached
  // emitted in the gap).
  late final Stream<TimerSideEffect> _sideEffects;
  StreamSubscription<TimerSideEffect>? _sideEffectsSub;

  @override
  void initState() {
    super.initState();
    _bloc = TimerBloc(
      engine: widget.engine,
      clock: widget.clock,
      ticker: widget.ticker,
      initialDurationSec: widget.settings.lastDurationSec,
    );
    _sideEffects = _bloc.sideEffects;
    _sideEffectsSub = _sideEffects.listen(_onSideEffect);
    WidgetsBinding.instance.addObserver(this);
  }

  void _onSideEffect(TimerSideEffect effect) {
    switch (effect) {
      case FinishReached():
        if (widget.settings.soundEnabled) {
          widget.audio.playFinishSound();
        }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _bloc.add(AppResumed(widget.clock.now()));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sideEffectsSub?.cancel();
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TimerBloc>.value(
      value: _bloc,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.spec.name)),
        body: BlocBuilder<TimerBloc, TimerState>(
          builder: (context, state) {
            return Column(
              children: [
                Expanded(
                  child: RiveTimerView(
                    state: state,
                    sideEffects: _sideEffects,
                    assetPath: widget.spec.rivAssetPath,
                    artboard: widget.spec.artboard,
                    controllerFactory: widget.controllerFactory,
                  ),
                ),
                _Readout(state: state),
                if (state is Idle)
                  DurationChips(
                    selected: state.durationSec,
                    onSelected: (sec) {
                      _bloc.add(DurationSelected(sec));
                      widget.settings.setLastDurationSec(sec);
                    },
                  ),
                _Controls(bloc: _bloc, state: state, clock: widget.clock),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Readout extends StatelessWidget {
  const _Readout({required this.state});

  final TimerState state;

  @override
  Widget build(BuildContext context) {
    final text = switch (state) {
      Idle(:final durationSec) => _fmt(durationSec * 1000),
      Running(:final remainingMs) when remainingMs >= 0 => _fmt(remainingMs),
      Running(:final remainingMs) => '+${_fmt(-remainingMs)}',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(text, style: Theme.of(context).textTheme.headlineMedium),
    );
  }

  static String _fmt(int ms) {
    final totalSec = (ms / 1000).round();
    final minutes = totalSec ~/ 60;
    final seconds = totalSec % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.bloc, required this.state, required this.clock});

  final TimerBloc bloc;
  final TimerState state;
  final WallClock clock;

  @override
  Widget build(BuildContext context) {
    final current = state;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          if (current is Idle)
            ElevatedButton(
              onPressed: () => bloc.add(Started(
                durationSec: current.durationSec,
                startedAt: clock.now(),
              )),
              child: const Text('Start'),
            ),
          if (current is Running) ...[
            ElevatedButton(
              onPressed: () => bloc.add(
                current.isPaused ? Resumed(clock.now()) : Paused(clock.now()),
              ),
              child: Text(current.isPaused ? 'Resume' : 'Pause'),
            ),
            ElevatedButton(
              onPressed: () => bloc.add(const ResetRequested()),
              child: const Text('Reset'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        ],
      ),
    );
  }
}
