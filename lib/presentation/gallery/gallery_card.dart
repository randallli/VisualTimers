import 'dart:async';

import 'package:flutter/material.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../domain/entities/timer_spec.dart';
import '../../domain/timer/timer_side_effect.dart';
import '../../domain/timer/timer_state.dart';
import '../timer/rive_timer_view.dart';
import 'preview_cycle.dart';

class GalleryCard extends StatefulWidget {
  const GalleryCard({
    super.key,
    required this.index,
    required this.spec,
    required this.isActive,
    required this.onVisibilityChanged,
    required this.onCycleComplete,
    required this.onTap,
    this.controllerFactory,
    this.cycleFactory,
  });

  final int index;
  final TimerSpec spec;
  final bool isActive;
  final void Function(int index, bool isVisible) onVisibilityChanged;
  final VoidCallback onCycleComplete;
  final VoidCallback onTap;
  final RiveTimerControllerFactory? controllerFactory;

  /// Test seam: builds the [PreviewCycle] used while this card is active.
  /// Defaults to `PreviewCycle.new` in production.
  final PreviewCycle Function()? cycleFactory;

  @override
  State<GalleryCard> createState() => _GalleryCardState();
}

class _GalleryCardState extends State<GalleryCard> {
  final _sideEffects = StreamController<TimerSideEffect>.broadcast();
  TimerState _timerState = const Idle(60);
  StreamSubscription<TimerState>? _cycleSubscription;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) _startCycle();
  }

  @override
  void didUpdateWidget(covariant GalleryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) _startCycle();
    if (!widget.isActive && oldWidget.isActive) _stopCycle();
  }

  void _startCycle() {
    _cycleSubscription?.cancel();
    final previewCycle = (widget.cycleFactory ?? PreviewCycle.new)();
    var hasFiredFinish = false;
    _cycleSubscription = previewCycle.states().listen(
      (timerState) {
        setState(() => _timerState = timerState);
        if (!hasFiredFinish &&
            timerState is Running &&
            timerState.finishFired) {
          hasFiredFinish = true;
          _sideEffects.add(const FinishReached());
        }
      },
      onDone: () {
        setState(() => _timerState = const Idle(60));
        widget.onCycleComplete();
      },
    );
  }

  void _stopCycle() {
    _cycleSubscription?.cancel();
    _cycleSubscription = null;
    setState(() => _timerState = const Idle(60));
  }

  @override
  void dispose() {
    _cycleSubscription?.cancel();
    _sideEffects.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: Key('gallery-card-${widget.index}'),
      onVisibilityChanged: (info) =>
          widget.onVisibilityChanged(widget.index, info.visibleFraction >= 0.5),
      child: AspectRatio(
        aspectRatio: 1,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: Column(
              children: [
                Expanded(
                  child: RiveTimerView(
                    state: _timerState,
                    sideEffects: _sideEffects.stream,
                    assetPath: widget.spec.rivAssetPath,
                    artboard: widget.spec.artboard,
                    controllerFactory: widget.controllerFactory,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(widget.spec.name),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
