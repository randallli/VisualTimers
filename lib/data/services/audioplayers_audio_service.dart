import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../domain/services/audio_service.dart';

typedef AudioPlayerFactory = AudioPlayer Function();

class AudioPlayersAudioService implements AudioService {
  AudioPlayersAudioService({AudioPlayerFactory? playerFactory})
    : _playerFactory = playerFactory ?? AudioPlayer.new;

  final AudioPlayerFactory _playerFactory;

  @override
  Future<void> playFinishSound() async {
    try {
      final player = _playerFactory();
      await player.play(AssetSource('audio/finish.mp3'));
    } catch (error, stack) {
      debugPrint(
        'AudioPlayersAudioService.playFinishSound failed: $error\n$stack',
      );
    }
  }
}
