import 'package:flutter_bloc/flutter_bloc.dart';

import 'gallery_rotation_state.dart';

class GalleryRotationCubit extends Cubit<GalleryRotationState> {
  GalleryRotationCubit() : super(const GalleryRotationState(visible: []));

  void setVisibility(int index, bool isVisible) {
    final nextVisible = [...state.visible];
    if (isVisible && !nextVisible.contains(index)) nextVisible.add(index);
    if (!isVisible) nextVisible.remove(index);
    nextVisible.sort();

    int? nextActiveIndex = state.activeIndex;
    if (nextActiveIndex != null && !nextVisible.contains(nextActiveIndex)) {
      nextActiveIndex = null;
    }
    if (nextActiveIndex == null && nextVisible.isNotEmpty) {
      nextActiveIndex = nextVisible.first;
    }

    emit(GalleryRotationState(
      visible: nextVisible,
      activeIndex: nextActiveIndex,
    ));
  }

  void advance() {
    if (state.visible.isEmpty) return;
    final currentActiveIndex = state.activeIndex;
    if (currentActiveIndex == null) {
      emit(state.copyWith(activeIndex: state.visible.first));
      return;
    }
    final currentPosition = state.visible.indexOf(currentActiveIndex);
    final nextPosition = (currentPosition + 1) % state.visible.length;
    emit(state.copyWith(activeIndex: state.visible[nextPosition]));
  }
}
