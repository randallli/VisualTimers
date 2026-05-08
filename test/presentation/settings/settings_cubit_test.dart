import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/domain/repositories/settings_repository.dart';
import 'package:visual_timer/presentation/settings/settings_cubit.dart';

class _StubRepo implements SettingsRepository {
  bool sound = true;
  int dur = 300;
  @override
  bool get soundEnabled => sound;
  @override
  Future<void> setSoundEnabled(bool v) async => sound = v;
  @override
  int get lastDurationSec => dur;
  @override
  Future<void> setLastDurationSec(int v) async => dur = v;
}

void main() {
  blocTest<SettingsCubit, bool>(
    'initial state reflects repository value',
    build: () => SettingsCubit(_StubRepo()..sound = false),
    verify: (c) => expect(c.state, isFalse),
  );

  blocTest<SettingsCubit, bool>(
    'toggleSound flips and persists',
    build: () => SettingsCubit(_StubRepo()),
    act: (c) => c.toggleSound(false),
    expect: () => [false],
  );
}
