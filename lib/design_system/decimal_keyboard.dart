export 'decimal_keyboard_io.dart'
    if (dart.library.js_interop) 'decimal_keyboard_web.dart';

/// Marca, na árvore de acessibilidade, os campos que só aceitam números.
const decimalFieldIdentifier = 'campo-decimal';
