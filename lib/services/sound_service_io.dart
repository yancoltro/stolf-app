import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'sound_service.dart';

SoundService createSoundService() => _PlayerSoundService();

final class _PlayerSoundService implements SoundService {
  AudioPlayer? _player;

  @override
  Future<void> playImpact() async {
    try {
      final player = _player ??= AudioPlayer();
      final sound = await rootBundle.load(impactSoundAsset);
      await player.stop();
      await player.play(BytesSource(sound.buffer.asUint8List()));
    } on Object {
      // Aparelho mudo ou sem áudio: a animação basta.
    }
  }
}
