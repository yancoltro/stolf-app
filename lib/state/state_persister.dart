import 'package:flutter/foundation.dart';

import '../data/app_repository.dart';
import '../data/state_diff.dart';
import 'app_state.dart';
import 'app_store.dart';

/// Como está a gravação dos dados.
enum SaveStatus { saved, saving, failed }

/// Grava cada mudança do estado, uma gravação por vez.
///
/// Enquanto uma gravação está em andamento, as mudanças seguintes se acumulam
/// em uma só: arrastar a haste não gera uma fila de gravações.
final class StatePersister {
  StatePersister({
    required this._store,
    required this._repository,
    AppState? alreadySaved,
  }) : _saved = alreadySaved {
    _store.addListener(_schedule);
    _schedule();
  }

  final AppStore _store;
  final AppRepository _repository;
  final ValueNotifier<SaveStatus> _status = ValueNotifier(SaveStatus.saved);
  AppState? _saved;
  Future<void>? _running;

  ValueListenable<SaveStatus> get status => _status;

  /// Termina quando não houver mais nada a gravar.
  Future<void> get idle => _running ?? Future.value();

  /// Tenta gravar de novo depois de uma falha.
  void retry() => _schedule();

  void _schedule() => _running ??= _drain().whenComplete(() => _running = null);

  Future<void> _drain() async {
    while (!identical(_saved, _store.value)) {
      final target = _store.value;
      _status.value = SaveStatus.saving;
      try {
        await _repository.apply(diffStates(_saved, target));
        _saved = target;
      } on Object {
        // O que falhou continua pendente: a próxima mudança tenta de novo.
        _status.value = SaveStatus.failed;
        return;
      }
    }
    _status.value = SaveStatus.saved;
  }

  void dispose() {
    _store.removeListener(_schedule);
    _status.dispose();
  }
}
