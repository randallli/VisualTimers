import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/settings_repository.dart';

class SettingsCubit extends Cubit<bool> {
  SettingsCubit(this._repo) : super(_repo.soundEnabled);

  final SettingsRepository _repo;

  Future<void> toggleSound(bool value) async {
    await _repo.setSoundEnabled(value);
    emit(value);
  }
}
