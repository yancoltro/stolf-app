import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import 'sound_service.dart';

SoundService createSoundService() => _WebAudioSoundService();

/// Toca pelo Web Audio, que não atrasa o som em relação à animação.
final class _WebAudioSoundService implements SoundService {
  web.AudioContext? _context;
  web.AudioBuffer? _sound;

  @override
  Future<void> playImpact() async {
    try {
      final context = _context ??= web.AudioContext();
      // Antes de qualquer espera, para ainda valer como resposta ao toque.
      final resumed = context.resume().toDart;
      final sound = _sound ??= await _decode(context);
      await resumed;
      context.createBufferSource()
        ..buffer = sound
        ..connect(context.destination)
        ..start();
    } on Object {
      // Navegador sem áudio: a animação basta.
    }
  }

  static Future<web.AudioBuffer> _decode(web.AudioContext context) async {
    final bytes = await rootBundle.load(impactSoundAsset);
    // A decodificação consome o buffer: vai uma cópia.
    final copy = Uint8List.fromList(bytes.buffer.asUint8List());
    return context.decodeAudioData(copy.buffer.toJS).toDart;
  }
}
