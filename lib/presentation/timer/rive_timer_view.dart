import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:rive/rive.dart' as rive;

import '../../core/rive_contract.dart';
import '../../domain/timer/timer_side_effect.dart';
import '../../domain/timer/timer_state.dart';
import 'rive_timer_controller.dart';

typedef RiveTimerControllerFactory = RiveTimerController Function();

/// Drives a Rive state machine from a [TimerState] and a
/// [Stream<TimerSideEffect>]. Owns no business logic — it is a thin adapter
/// between the domain types and the bound ViewModel's properties/triggers,
/// used identically by `TimerScreen` and `GalleryCard`.
///
/// Test seam: when [controllerFactory] is non-null, the widget bypasses the
/// real Rive widget tree (it cannot decode a real `.riv` in unit tests) and
/// drives the fake controller directly. Production callers leave it null;
/// the widget then loads the asset, auto-binds the default ViewModel, and
/// constructs a [_DefaultRiveTimerController] once the VMI is available.
class RiveTimerView extends StatefulWidget {
  const RiveTimerView({
    super.key,
    required this.state,
    required this.sideEffects,
    required this.assetPath,
    this.artboard,
    this.controllerFactory,
  });

  final TimerState state;
  final Stream<TimerSideEffect> sideEffects;
  final String assetPath;
  final String? artboard;

  /// Test-only seam. When null, builds a real Rive view.
  final RiveTimerControllerFactory? controllerFactory;

  @override
  State<RiveTimerView> createState() => _RiveTimerViewState();
}

class _RiveTimerViewState extends State<RiveTimerView> {
  RiveTimerController? _controller;
  StreamSubscription<TimerSideEffect>? _sub;
  // Latch the most recent FinishReached arrival so it isn't lost while the
  // Rive file is still loading. Replayed once the controller is available.
  // Bool, not a counter: TimerEngine guarantees at most one FinishReached per run.
  bool _pendingFinish = false;
  // Tracks whether the current Idle visit has already fired its reset
  // trigger. Reset only fires on the Running→Idle transition (or on initial
  // Idle once the controller exists), not on every rebuild.
  bool _wasIdle = false;

  rive.FileLoader? _fileLoader; // null in test mode

  @override
  void initState() {
    super.initState();
    _sub = widget.sideEffects.listen(_onSideEffect);
    if (widget.controllerFactory != null) {
      _controller = widget.controllerFactory!();
      _apply();
    } else {
      _fileLoader = rive.FileLoader.fromAsset(
        widget.assetPath,
        riveFactory: rive.Factory.flutter,
      );
    }
  }

  @override
  void didUpdateWidget(covariant RiveTimerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sideEffects != widget.sideEffects) {
      _sub?.cancel();
      _sub = widget.sideEffects.listen(_onSideEffect);
    }
    if (oldWidget.assetPath != widget.assetPath &&
        widget.controllerFactory == null) {
      _fileLoader = rive.FileLoader.fromAsset(
        widget.assetPath,
        riveFactory: rive.Factory.flutter,
      );
      _controller = null;
      _wasIdle = false;
      // Drop any latched finish — it belonged to the previous asset.
      _pendingFinish = false;
    }
    _apply();
  }

  void _onSideEffect(TimerSideEffect effect) {
    final controller = _controller;
    switch (effect) {
      case FinishReached():
        if (controller == null) {
          // Rive file still loading — latch and replay on load.
          _pendingFinish = true;
        } else {
          controller.fireFinish();
        }
    }
  }

  void _apply() {
    final controller = _controller;
    if (controller == null) return;
    final state = widget.state;
    switch (state) {
      case Idle():
        controller.setProgress(0.0);
        controller.setOvertime(0.0);
        controller.setPaused(false);
        if (!_wasIdle) {
          controller.fireReset();
          _wasIdle = true;
        }
      case Running():
        controller.setProgress(state.progress);
        controller.setOvertime(state.overtimeSec.toDouble());
        controller.setPaused(state.isPaused);
        _wasIdle = false;
    }
    if (_pendingFinish) {
      _pendingFinish = false;
      controller.fireFinish();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.controllerFactory != null) {
      // Test mode — controller is wired in initState; render a placeholder.
      return const SizedBox.expand();
    }
    return rive.RiveWidgetBuilder(
      fileLoader: _fileLoader!,
      stateMachineSelector: const rive.StateMachineNamed(kStateMachineName),
      artboardSelector: widget.artboard != null
          ? rive.ArtboardNamed(widget.artboard!)
          : const rive.ArtboardDefault(),
      dataBind: rive.DataBind.auto(),
      onLoaded: _onLoaded,
      builder: (context, state) => switch (state) {
        rive.RiveLoaded(:final controller) =>
          rive.RiveWidget(controller: controller),
        rive.RiveLoading() => const SizedBox.expand(),
        rive.RiveFailed() => const SizedBox.expand(),
      },
    );
  }

  void _onLoaded(rive.RiveLoaded loaded) {
    // viewModelInstance is non-null when dataBind is supplied to the builder;
    // RiveWidgetBuilder threw RiveDataBindException on load if not.
    _controller = _DefaultRiveTimerController(loaded.viewModelInstance!);
    // Replay current state into the freshly-bound properties.
    // Note on ordering: if the latched state is Idle and a finish was
    // latched during async load, _apply() fires `reset` first (initial Idle
    // visit), then replays `finish`. The state machine briefly visits
    // prestart_idle before finish — acceptable for v1.
    _apply();
  }
}

/// Production [RiveTimerController]. Looks up the named properties once per
/// VMI binding; no-ops if a name is missing (which would indicate a `.riv`
/// whose default ViewModel doesn't conform to the contract — caught at
/// runtime by Chunk 8 integration tests, not unit tests).
class _DefaultRiveTimerController implements RiveTimerController {
  _DefaultRiveTimerController(rive.ViewModelInstance vmi)
      : _progress = vmi.number(kVmPropertyProgress),
        _overtime = vmi.number(kVmPropertyOvertime),
        _paused = vmi.boolean(kVmPropertyPaused),
        _finish = vmi.trigger(kVmTriggerFinish),
        _reset = vmi.trigger(kVmTriggerReset);

  final rive.ViewModelInstanceNumber? _progress;
  final rive.ViewModelInstanceNumber? _overtime;
  final rive.ViewModelInstanceBoolean? _paused;
  final rive.ViewModelInstanceTrigger? _finish;
  final rive.ViewModelInstanceTrigger? _reset;

  @override
  void setProgress(double value) {
    final progress = _progress;
    if (progress != null) progress.value = value;
  }

  @override
  void setOvertime(double value) {
    final overtime = _overtime;
    if (overtime != null) overtime.value = value;
  }

  @override
  void setPaused(bool value) {
    final paused = _paused;
    if (paused != null) paused.value = value;
  }

  @override
  void fireFinish() => _finish?.trigger();

  @override
  void fireReset() => _reset?.trigger();
}
