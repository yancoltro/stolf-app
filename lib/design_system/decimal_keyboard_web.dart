import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'decimal_keyboard.dart';

/// Faz o celular abrir o teclado numérico nos campos marcados com
/// [decimalFieldIdentifier].
///
/// Com a árvore de acessibilidade ligada, o Flutter na web ignora o
/// `keyboardType` do campo e apaga o `inputmode` a cada atualização. Aqui ele é
/// reposto na mesma hora, antes de o navegador desenhar a tela, para o teclado
/// já abrir certo e não trocar durante a digitação.
void keepDecimalKeyboard() {
  web.MutationObserver(
    ((
      JSArray<web.MutationRecord> _,
      web.MutationObserver _,
    ) => _restoreInputMode()).toJS,
  ).observe(
    web.document,
    web.MutationObserverInit(
      subtree: true,
      childList: true,
      attributes: true,
      attributeFilter: ['inputmode'.toJS, 'flt-semantics-identifier'.toJS].toJS,
    ),
  );
}

void _restoreInputMode() {
  final fields = web.document.querySelectorAll(
    '[flt-semantics-identifier="$decimalFieldIdentifier"]'
    ' > input:not([inputmode="decimal"])',
  );
  for (var index = 0; index < fields.length; index++) {
    (fields.item(index)! as web.Element).setAttribute('inputmode', 'decimal');
  }
}
