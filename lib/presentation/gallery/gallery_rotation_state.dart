import 'package:flutter/foundation.dart';

@immutable
class GalleryRotationState {
  const GalleryRotationState({required this.visible, this.activeIndex});

  /// Sorted list of visible card indices (top-to-bottom, left-to-right == ascending index).
  final List<int> visible;
  final int? activeIndex;

  GalleryRotationState copyWith({
    List<int>? visible,
    int? activeIndex,
  }) =>
      GalleryRotationState(
        visible: visible ?? this.visible,
        activeIndex: activeIndex ?? this.activeIndex,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GalleryRotationState &&
          listEquals(other.visible, visible) &&
          other.activeIndex == activeIndex;

  @override
  int get hashCode => Object.hash(Object.hashAll(visible), activeIndex);
}
