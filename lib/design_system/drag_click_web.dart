import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

/// Acima disso, o mouse arrastou em vez de clicar.
const _dragDistance = 10;

/// O navegador emite o clique logo depois de o botão do mouse subir.
const _clickDelayMs = 50;

/// Impede que um arraste rápido com o mouse vire um clique.
///
/// O navegador emite um clique quando o botão desce e sobe sobre o mesmo
/// elemento, mesmo com um arraste no meio. Com a árvore de acessibilidade
/// ligada, o Flutter troca todo o gesto por esse clique quando ele dura menos
/// de 200 ms. Sem o clique, o Flutter recebe o arraste.
void ignoreClicksAfterDrag() {
  web.PointerEvent? down;
  web.PointerEvent? up;
  final capture = web.AddEventListenerOptions(capture: true);

  void onDown(web.PointerEvent event) {
    down = event;
    up = null;
  }

  void onUp(web.PointerEvent event) => up = event;

  void onClick(web.MouseEvent event) {
    if ((down, up) case (final from?, final to?)
        when event.timeStamp - to.timeStamp < _clickDelayMs &&
            _distance(from, to) > _dragDistance &&
            _isButton(event.target)) {
      event.stopImmediatePropagation();
    }
  }

  web.window
    ..addEventListener('pointerdown', onDown.toJS, capture)
    ..addEventListener('pointerup', onUp.toJS, capture)
    ..addEventListener('click', onClick.toJS, capture);
}

double _distance(web.PointerEvent from, web.PointerEvent to) => math.sqrt(
  math.pow(to.clientX - from.clientX, 2) +
      math.pow(to.clientY - from.clientY, 2),
);

/// Campos de texto ficam de fora: neles, arrastar seleciona.
bool _isButton(web.EventTarget? target) =>
    target.isA<web.Element>() &&
    (target! as web.Element).closest('[flt-tappable]') != null;
