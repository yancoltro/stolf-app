import 'dart:js_interop';

import 'package:sembast_web/sembast_web.dart';
import 'package:web/web.dart' as web;

import 'app_repository.dart';

Future<AppRepository> openLocalRepository() async {
  final database = await databaseFactoryWeb.openDatabase('stolfapp');
  await _askForDurableStorage();
  return SembastRepository(database);
}

/// Pede ao navegador para não apagar os dados quando faltar espaço. Se ele
/// recusar, o app funciona do mesmo jeito.
Future<void> _askForDurableStorage() async {
  try {
    await web.window.navigator.storage.persist().toDart;
  } on Object {
    // Navegador antigo ou página sem permissão.
  }
}
