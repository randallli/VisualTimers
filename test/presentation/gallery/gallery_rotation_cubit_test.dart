import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/presentation/gallery/gallery_rotation_cubit.dart';
import 'package:visual_timer/presentation/gallery/gallery_rotation_state.dart';

void main() {
  blocTest<GalleryRotationCubit, GalleryRotationState>(
    'starts with no active index',
    build: GalleryRotationCubit.new,
    verify: (c) => expect(c.state.activeIndex, isNull),
  );

  blocTest<GalleryRotationCubit, GalleryRotationState>(
    'first card to become visible becomes active',
    build: GalleryRotationCubit.new,
    act: (c) => c.setVisibility(2, true),
    verify: (c) => expect(c.state.activeIndex, 2),
  );

  blocTest<GalleryRotationCubit, GalleryRotationState>(
    'advance moves to next visible index in sorted order',
    build: GalleryRotationCubit.new,
    act: (c) {
      c.setVisibility(0, true);
      c.setVisibility(2, true);
      c.setVisibility(1, true);
      c.advance();
    },
    verify: (c) => expect(c.state.activeIndex, 1),
  );

  blocTest<GalleryRotationCubit, GalleryRotationState>(
    'advance wraps from last to first visible index',
    build: GalleryRotationCubit.new,
    act: (c) {
      c.setVisibility(0, true);
      c.setVisibility(1, true);
      c.advance(); // 0 -> 1
      c.advance(); // 1 -> 0
    },
    verify: (c) => expect(c.state.activeIndex, 0),
  );

  blocTest<GalleryRotationCubit, GalleryRotationState>(
    'when active card becomes invisible, picks another visible card',
    build: GalleryRotationCubit.new,
    act: (c) {
      c.setVisibility(0, true);
      c.setVisibility(1, true);
      c.setVisibility(0, false);
    },
    verify: (c) => expect(c.state.activeIndex, 1),
  );

  blocTest<GalleryRotationCubit, GalleryRotationState>(
    'with no visible cards, activeIndex is null',
    build: GalleryRotationCubit.new,
    act: (c) {
      c.setVisibility(0, true);
      c.setVisibility(0, false);
    },
    verify: (c) => expect(c.state.activeIndex, isNull),
  );
}
