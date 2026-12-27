export 'sound_service_io.dart'
    if (dart.library.js_interop) 'sound_service_web.dart';

abstract interface class SoundService {
  /// Som do golpe ao concluir um ponto. Deve ser chamado no próprio toque:
  /// navegadores só liberam áudio em resposta a uma ação do usuário.
  Future<void> playImpact();
}

const impactSoundAsset = 'assets/audio/golpe.wav';
