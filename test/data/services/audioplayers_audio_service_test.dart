import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:visual_timer/data/services/audioplayers_audio_service.dart';

class _MockPlayer extends Mock implements AudioPlayer {}

class _FakeSource extends Fake implements Source {}

void main() {
  setUpAll(() => registerFallbackValue(_FakeSource()));

  test('playFinishSound delegates to AudioPlayer.play with AssetSource', () async {
    final player = _MockPlayer();
    when(() => player.play(any())).thenAnswer((_) async {});
    final svc = AudioPlayersAudioService(playerFactory: () => player);
    await svc.playFinishSound();
    final captured =
        verify(() => player.play(captureAny())).captured.single as AssetSource;
    expect(captured.path, 'audio/finish.mp3');
  });

  test('swallows errors from underlying player', () async {
    final player = _MockPlayer();
    when(() => player.play(any())).thenThrow(StateError('boom'));
    final svc = AudioPlayersAudioService(playerFactory: () => player);
    // Must not throw.
    await svc.playFinishSound();
  });
}
