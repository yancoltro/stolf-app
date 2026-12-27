import 'package:flutter/animation.dart';

import '../tokens.dart';
import 'vector.dart';

part 'stolf_paths.dart';

const _windColor = Color(0xFFA9C2B1);
const _sparkColor = Color(0xFFE8B93A);
const _soilColor = Color(0xFFB98252);
const _soilShadeColor = Color(0xFF8F5E38);
const _soilLightColor = Color(0xFFD7A675);
const _coneEdge = Color(0xFF4A2E18);

/// Enquadramento da ilustração no botão Registrar.
const stolfButtonViewBox = Rect.fromLTWH(24, -0.5, 72, 101);

/// Enquadramento da animação ao concluir um ponto.
const stolfStrikeViewBox = Rect.fromLTWH(10, -5, 100, 110);

/// Tempo até o app seguir para o resumo do ponto, em segundos.
const strikeSeconds = 2.4;

/// Quando o ponto aparece como salvo, em segundos.
const strikeMessageAt = 1.15;

/// Stolf no instante do golpe, usado no botão Registrar.
VectorNode stolfArt({
  Color weight = AppColors.broto,
  Color shine = AppColors.brotoLight,
}) => VectorGroup([
  VectorGroup([_wind(), _burst()], dy: -5),
  ..._ground(),
  _rod(),
  VectorGroup([
    _enlarged([_handle(), _weightArt(weight, shine), _anvilArt()]),
  ], dy: -5),
  _coneArt(),
  for (final clod in _landedClods) _clodArt(clod),
]);

/// Golpe do Stolf no instante [seconds]: o peso sobe e cai, a haste entra no
/// solo e a terra salta.
VectorNode stolfStrike(double seconds) {
  final shake = progressAt(seconds, delay: 0.5, duration: 0.3);
  final drop = progressAt(seconds, delay: 0, duration: 0.5);
  final squash = progressAt(seconds, delay: 0.5, duration: 0.35);
  final wind = progressAt(seconds, delay: 0.28, duration: 0.7);
  final burst = progressAt(seconds, delay: 0.5, duration: 0.52);
  final drive = progressAt(seconds, delay: 0.5, duration: 0.2);
  final dust = progressAt(seconds, delay: 0.52, duration: 0.55);
  final lip = progressAt(seconds, delay: 0.5, duration: 0.16);
  const driveCurve = Cubic(.2, .7, .4, 1);

  final burstScale = interpolate(burst, const [
    Keyframe(0, 0.5, Curves.easeOut),
    Keyframe(0.2, 1.15, Curves.easeOut),
    Keyframe(0.6, 1.05, Curves.easeOut),
    Keyframe(1, 1.3),
  ]);

  return VectorGroup(
    [
      VectorGroup(
        [
          VectorShape(
            ellipsePath(60, 95.5, 21, 4.6),
            fill: const Color(0xFF7A6146),
          ),
        ],
        origin: const Offset(60, 100.1),
        opacity: interpolate(dust, const [
          Keyframe(0, 0, Curves.easeOut),
          Keyframe(0.2, 0.8, Curves.easeOut),
          Keyframe(1, 0),
        ]),
        scaleX: interpolate(dust, const [
          Keyframe(0, 0.3, Curves.easeOut),
          Keyframe(1, 1.5),
        ]),
        scaleY: interpolate(dust, const [
          Keyframe(0, 0.3, Curves.easeOut),
          Keyframe(1, 1),
        ]),
      ),
      ..._ground(),
      VectorGroup([
        VectorGroup(
          [
            _rod(),
            VectorGroup([
              _enlarged([_handle(), _anvilArt()]),
              VectorGroup(
                [_wind()],
                opacity: interpolate(wind, const [
                  Keyframe(0, 0),
                  Keyframe(0.25, 1),
                  Keyframe(0.6, 1),
                  Keyframe(1, 0),
                ]),
                dy: interpolate(wind, const [
                  Keyframe(0, -8),
                  Keyframe(0.25, 0),
                  Keyframe(0.6, 0),
                  Keyframe(1, 3),
                ]),
              ),
              VectorGroup(
                [
                  _enlarged([
                    VectorGroup(
                      [_weightArt(AppColors.broto, AppColors.brotoLight)],
                      origin: const Offset(60, 46),
                      scaleX: interpolate(squash, const [
                        Keyframe(0, 1, Curves.easeOut),
                        Keyframe(0.25, 1.1, Curves.easeOut),
                        Keyframe(0.6, 0.96, Curves.easeOut),
                        Keyframe(1, 1),
                      ]),
                      scaleY: interpolate(squash, const [
                        Keyframe(0, 1, Curves.easeOut),
                        Keyframe(0.25, 0.8, Curves.easeOut),
                        Keyframe(0.6, 1.06, Curves.easeOut),
                        Keyframe(1, 1),
                      ]),
                    ),
                  ]),
                ],
                dy: interpolate(drop, const [
                  Keyframe(0, 0, Cubic(.2, .7, .3, 1)),
                  Keyframe(0.5, -11.5, Cubic(.6, 0, 1, .6)),
                  Keyframe(1, 0),
                ]),
              ),
              VectorGroup(
                [_burst()],
                origin: const Offset(60, 54.7),
                opacity: interpolate(burst, const [
                  Keyframe(0, 0, Curves.easeOut),
                  Keyframe(0.2, 1),
                  Keyframe(0.6, 1, Curves.easeOut),
                  Keyframe(1, 0),
                ]),
                scaleX: burstScale,
                scaleY: burstScale,
              ),
            ], dy: -5),
            _coneArt(),
          ],
          dy: interpolate(drive, const [
            Keyframe(0, 0, driveCurve),
            Keyframe(0.7, 13.1, driveCurve),
            Keyframe(1, 12.2),
          ]),
        ),
      ], clip: _aboveGround),
      VectorGroup(
        [const VectorShape(_lip, fill: _soilColor)],
        origin: const Offset(60, 96.8),
        opacity: interpolate(lip, const [
          Keyframe(0, 0, Curves.easeOut),
          Keyframe(0.4, 1),
        ]),
        dy: interpolate(lip, const [
          Keyframe(0, 5, Curves.easeOut),
          Keyframe(0.7, -1, Curves.easeOut),
          Keyframe(1, 0),
        ]),
        scaleY: interpolate(lip, const [
          Keyframe(0, 0.3, Curves.easeOut),
          Keyframe(0.7, 1.08, Curves.easeOut),
          Keyframe(1, 1),
        ]),
      ),
      for (final (index, clod) in _landedClods.indexed)
        _flyingClod(seconds, clod, _flights[index]),
      for (final (index, crumb) in _crumbs.indexed)
        _fallingCrumb(seconds, index, crumb),
    ],
    dx: interpolate(shake, const [
      Keyframe(0, 0),
      Keyframe(0.2, -3),
      Keyframe(0.4, 3),
      Keyframe(0.6, -2),
      Keyframe(0.8, 1),
      Keyframe(1, 0),
    ]),
    dy: interpolate(shake, const [
      Keyframe(0, 0),
      Keyframe(0.2, 1),
      Keyframe(0.4, -1),
      Keyframe(0.6, 1),
      Keyframe(0.8, 0),
    ]),
  );
}

typedef _Clod = ({
  double x,
  double y,
  double rotation,
  double scale,
  bool sharp,
});

/// Torrões que saltam ao lado da ponteira.
const _landedClods = <_Clod>[
  (x: 49.2, y: 81.2, rotation: -10, scale: 2.2, sharp: false),
  (x: 43.6, y: 77, rotation: 12, scale: 1.5, sharp: true),
  (x: 70.8, y: 80.8, rotation: 12, scale: 2.1, sharp: true),
  (x: 76.4, y: 77.2, rotation: -12, scale: 1.4, sharp: false),
];

typedef _Flight = ({Offset from, Offset to, double delay});

const _flights = <_Flight>[
  (from: Offset(10.8, 5.8), to: Offset(-12, 18.2), delay: 0.51),
  (from: Offset(16.4, 10), to: Offset(-11.2, 23.6), delay: 0.53),
  (from: Offset(-10.8, 6.2), to: Offset(12, 18.4), delay: 0.55),
  (from: Offset(-16.4, 9.8), to: Offset(11, 23.6), delay: 0.57),
];

typedef _Crumb = ({double dx, double up, double x, double scale});

const _crumbs = <_Crumb>[
  (dx: -26, up: -30, x: 57, scale: 1),
  (dx: 24, up: -34, x: 60, scale: 0.92),
  (dx: -12, up: -38, x: 63, scale: 0.84),
  (dx: 34, up: -22, x: 57, scale: 1),
  (dx: -36, up: -18, x: 60, scale: 0.92),
  (dx: 12, up: -42, x: 63, scale: 0.84),
];

VectorNode _flyingClod(double seconds, _Clod clod, _Flight flight) {
  const rise = Cubic(.1, .7, .4, 1);
  const fall = Cubic(.5, 0, .9, .6);
  final t = progressAt(seconds, delay: flight.delay, duration: 0.54);
  final scale = interpolate(t, const [
    Keyframe(0, 0.3, rise),
    Keyframe(0.45, 1),
  ]);
  return VectorGroup(
    [_clodArt(clod)],
    origin: Offset(clod.x, clod.y),
    opacity: interpolate(t, const [Keyframe(0, 0, rise), Keyframe(0.15, 1)]),
    dx: interpolate(t, [
      Keyframe(0, flight.from.dx, rise),
      const Keyframe(0.45, 0, fall),
      Keyframe(0.88, flight.to.dx),
    ]),
    dy: interpolate(t, [
      Keyframe(0, flight.from.dy, rise),
      const Keyframe(0.45, -4, fall),
      Keyframe(0.88, flight.to.dy),
      Keyframe(0.94, flight.to.dy - 1.2),
      Keyframe(1, flight.to.dy),
    ]),
    scaleX: scale,
    scaleY: scale,
  );
}

VectorNode _fallingCrumb(double seconds, int index, _Crumb crumb) {
  const curve = Cubic(.2, .7, .4, 1);
  final t = progressAt(seconds, delay: 0.52 + index * 0.02, duration: 0.5);
  return VectorGroup(
    [
      _clodArt((
        x: crumb.x,
        y: 85,
        rotation: index * 30,
        scale: crumb.scale,
        sharp: index.isOdd,
      )),
    ],
    origin: Offset(crumb.x, 85),
    opacity: interpolate(t, const [
      Keyframe(0, 0, curve),
      Keyframe(0.1, 1, curve),
      Keyframe(1, 0),
    ]),
    dx: interpolate(t, [
      const Keyframe(0, 0, curve),
      Keyframe(0.45, crumb.dx * 0.55, curve),
      Keyframe(1, crumb.dx),
    ]),
    dy: interpolate(t, [
      const Keyframe(0, 0, curve),
      Keyframe(0.45, crumb.up, curve),
      const Keyframe(1, 12),
    ]),
    rotation: interpolate(t, const [
      Keyframe(0, 0, curve),
      Keyframe(0.45, 120, curve),
      Keyframe(1, 260),
    ]),
  );
}

VectorNode _clodArt(_Clod clod) {
  final outline = clod.sharp ? _clodSharp : _clodRound;
  return VectorGroup(
    [
      VectorShape(outline, fill: _soilColor),
      VectorGroup(const [
        VectorShape(_clodShade, fill: _soilShadeColor),
        VectorShape(_clodLight, fill: _soilLightColor),
      ], clip: outline),
    ],
    dx: clod.x,
    dy: clod.y,
    rotation: clod.rotation,
    scaleX: clod.scale,
    scaleY: clod.scale,
  );
}

/// Repete o desenho espelhado no eixo da haste.
List<VectorNode> _mirrored(List<VectorNode> nodes) => [
  ...nodes,
  VectorGroup(nodes, origin: const Offset(60, 0), scaleX: -1),
];

VectorNode _wind() => VectorGroup(
  _mirrored(const [
    VectorShape(_windOuter, fill: _windColor),
    VectorShape(_windInner, fill: _windColor),
  ]),
);

VectorNode _burst() => VectorGroup(
  _mirrored(const [
    VectorShape(_burstTop, fill: _sparkColor),
    VectorShape(_burstMiddle, fill: _sparkColor),
    VectorShape(_burstBottom, fill: _sparkColor),
  ]),
);

List<VectorNode> _ground() => const [
  VectorShape(_soil, fill: _soilColor),
  VectorShape(_soilShade, fill: _soilShadeColor),
  VectorShape(_soilLight, fill: _soilLightColor),
  VectorShape(_hole, fill: Color(0xFF3A2413)),
];

/// Haste com as marcas da régua.
VectorNode _rod() => VectorGroup([
  VectorShape(rectPath(58.25, 50, 3.5, 30), fill: AppColors.palha),
  for (final (y, length) in const [
    (58.0, 4.4),
    (61.8, 2.7),
    (65.6, 4.4),
    (69.4, 2.7),
    (73.2, 4.4),
  ])
    VectorShape(
      'M58.25 $y h${-length}',
      stroke: AppColors.palha,
      strokeWidth: 1.25,
    ),
]);

/// Peso, manopla e batente são desenhados 26% maiores.
VectorNode _enlarged(List<VectorNode> nodes) =>
    VectorGroup(nodes, dx: -15.6, dy: -4.99, scaleX: 1.26, scaleY: 1.26);

VectorNode _handle() => VectorGroup([
  VectorShape(ellipsePath(60, 11.4, 3.7, 4.14), fill: AppColors.palha),
  VectorShape(rectPath(58.85, 13, 2.3, 34), fill: AppColors.palha),
]);

VectorNode _narrowed(List<VectorNode> nodes) =>
    VectorGroup(nodes, dx: 12, scaleX: 0.8);

VectorNode _weightArt(Color weight, Color shine) => _narrowed([
  VectorShape(_weight, fill: weight),
  VectorShape(_weightShine, stroke: shine, strokeWidth: 1.6),
]);

VectorNode _anvilArt() =>
    _narrowed(const [VectorShape(_anvil, fill: AppColors.palha)]);

/// O contorno fica por baixo do preenchimento, como no design.
VectorNode _coneArt() => const VectorGroup([
  VectorShape(_cone, stroke: _coneEdge, strokeWidth: 0.9),
  VectorShape(_cone, fill: AppColors.palha),
]);
