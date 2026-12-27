// Gera o som do golpe: o vento da queda, a bigorna e a terra assentando.
//
//   dart run tool/generate_sound.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const _sampleRate = 22050;
const _seconds = 1.7;
const _impactAt = 0.52;
const _masterGain = 0.55;

typedef _Signal = double Function(double seconds);

void main() {
  final random = math.Random(1983);
  final layers = [_wind(random), _anvil(), _click(random), ..._soil(random)];
  final samples = [
    for (var i = 0; i < (_seconds * _sampleRate).round(); i++)
      _masterGain *
          layers.fold(0.0, (sum, layer) => sum + layer(i / _sampleRate)),
  ];
  final peak = samples.fold(0.0, (max, value) => math.max(max, value.abs()));
  final scale = peak > 0.95 ? 0.95 / peak : 1.0;
  File('assets/audio/golpe.wav')
    ..createSync(recursive: true)
    ..writeAsBytesSync(_wav([for (final value in samples) value * scale]));
}

/// Interpolação exponencial entre dois valores positivos.
double _ramp(double from, double to, double progress) =>
    from * math.pow(to / from, progress.clamp(0, 1)).toDouble();

/// Ruído que sobe de tom enquanto o peso cai.
_Signal _wind(math.Random random) {
  final filter = _BandPass(quality: 1.2);
  return (time) {
    final t = time - 0.02;
    if (t < 0 || t > 0.5) return 0;
    final gain = t < 0.35
        ? _ramp(0.0001, 0.5, t / 0.35)
        : _ramp(0.5, 0.0001, (t - 0.35) / 0.15);
    return gain *
        filter.next(_noise(random), frequency: _ramp(350, 2200, t / 0.48));
  };
}

/// Parciais metálicos com decaimento.
_Signal _anvil() {
  const partials = [
    (frequency: 523.0, gain: 0.35, decay: 1.1, triangle: false),
    (frequency: 1347.0, gain: 0.22, decay: 0.8, triangle: false),
    (frequency: 2211.0, gain: 0.14, decay: 0.55, triangle: false),
    (frequency: 3406.0, gain: 0.08, decay: 0.35, triangle: false),
    (frequency: 180.0, gain: 0.40, decay: 0.25, triangle: true),
  ];
  return (time) {
    final t = time - _impactAt;
    if (t < 0) return 0;
    return partials.fold(0, (sum, partial) {
      if (t > partial.decay) return sum;
      final gain = t < 0.004
          ? _ramp(0.0001, partial.gain, t / 0.004)
          : _ramp(partial.gain, 0.0001, (t - 0.004) / (partial.decay - 0.004));
      final wave = math.sin(2 * math.pi * partial.frequency * t);
      return sum +
          gain * (partial.triangle ? 2 / math.pi * math.asin(wave) : wave);
    });
  };
}

_Signal _click(math.Random random) => (time) {
  final t = time - _impactAt;
  return t < 0 || t > 0.05 ? 0 : _ramp(0.6, 0.0001, t / 0.05) * _noise(random);
};

/// Estalos abafados de terra caindo.
List<_Signal> _soil(math.Random random) => [
  for (var k = 0; k < 9; k++)
    () {
      final start = _impactAt + 0.12 + k * 0.07 + random.nextDouble() * 0.05;
      final smoothing =
          1 -
          math.exp(
            -2 * math.pi * (900 + random.nextDouble() * 900) / _sampleRate,
          );
      final gain = 0.28 * (1 - k / 11);
      var level = 0.0;
      return (double time) {
        final t = time - start;
        if (t < 0 || t > 0.04) return 0.0;
        level += smoothing * (_noise(random) - level);
        return _ramp(gain, 0.0001, t / 0.04) * level;
      };
    }(),
];

double _noise(math.Random random) => random.nextDouble() * 2 - 1;

/// Filtro passa-banda com frequência variável.
final class _BandPass {
  _BandPass({required this.quality});

  final double quality;
  double _x1 = 0, _x2 = 0, _y1 = 0, _y2 = 0;

  double next(double x, {required double frequency}) {
    final w = 2 * math.pi * frequency / _sampleRate;
    final alpha = math.sin(w) / (2 * quality);
    final y =
        (alpha * (x - _x2) + 2 * math.cos(w) * _y1 - (1 - alpha) * _y2) /
        (1 + alpha);
    _x2 = _x1;
    _x1 = x;
    _y2 = _y1;
    return _y1 = y;
  }
}

/// WAV mono de 16 bits.
Uint8List _wav(List<double> samples) {
  final dataLength = samples.length * 2;
  final bytes = ByteData(44 + dataLength);
  void text(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      bytes.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  text(0, 'RIFF');
  bytes.setUint32(4, 36 + dataLength, Endian.little);
  text(8, 'WAVEfmt ');
  bytes
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, _sampleRate, Endian.little)
    ..setUint32(28, _sampleRate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  bytes.setUint32(40, dataLength, Endian.little);
  for (final (index, sample) in samples.indexed) {
    bytes.setInt16(
      44 + index * 2,
      (sample.clamp(-1, 1) * 32767).round(),
      Endian.little,
    );
  }
  return bytes.buffer.asUint8List();
}
