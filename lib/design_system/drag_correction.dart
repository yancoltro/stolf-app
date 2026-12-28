import 'package:flutter/gestures.dart' show kTouchSlop;

// Correções para arrastes em um aparelho lento, em que as posições do dedo
// chegam poucas e em intervalos irregulares.

/// Velocidade ao soltar um arraste, só quando ela concorda com o último
/// movimento do dedo.
///
/// O Flutter estima a velocidade pelas últimas posições. Com intervalos
/// irregulares, a estimativa pode sair com o sentido trocado, como se o dedo
/// tivesse voltado.
double trustedVelocity({required double estimated, required double lastMove}) =>
    estimated * lastMove > 0 ? estimated : 0;

/// Parte do percurso que ficou de fora quando o arraste começou.
///
/// O Flutter não conta o movimento que serviu para reconhecer o gesto. Ele
/// costuma ser curto, mas em uma travada pode trazer o percurso quase todo.
/// Um trecho de até [kTouchSlop] continua de fora, para o começo ser suave.
double skippedMove({required double downAt, required double startedAt}) {
  final skipped = startedAt - downAt;
  return skipped.abs() <= kTouchSlop ? 0 : skipped - skipped.sign * kTouchSlop;
}
