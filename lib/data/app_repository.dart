import 'package:sembast/sembast.dart';

import '../state/app_state.dart';
import 'codecs.dart';
import 'state_diff.dart';

/// Onde o estado do app fica guardado.
abstract interface class AppRepository {
  /// Estado gravado, ou `null` no primeiro uso.
  Future<AppState?> load();

  Future<void> apply(List<StoreChange> changes);
}

/// Banco local: IndexedDB no navegador e arquivo nos outros aparelhos.
final class SembastRepository implements AppRepository {
  const SembastRepository(this._database);

  final Database _database;

  static StoreRef<String, Map<String, Object?>> _storeOf(StoreTable table) =>
      stringMapStoreFactory.store(table.name);

  @override
  Future<AppState?> load() async {
    final records = <StoreTable, Map<String, Json>>{};
    for (final table in StoreTable.values) {
      final found = await _storeOf(table).find(_database);
      records[table] = {for (final record in found) record.key: record.value};
    }
    return restoreState(records);
  }

  @override
  Future<void> apply(List<StoreChange> changes) => changes.isEmpty
      ? Future.value()
      : _database.transaction((transaction) async {
          for (final change in changes) {
            final record = _storeOf(change.table).record(change.key);
            switch (change) {
              case PutRecord(:final value):
                await record.put(transaction, value);
              case DeleteRecord():
                await record.delete(transaction);
            }
          }
        });
}

/// Guarda só enquanto o app está aberto. Usado quando o navegador não oferece
/// armazenamento, por exemplo em alguns modos anônimos.
final class MemoryRepository implements AppRepository {
  MemoryRepository([this._initial]);

  final AppState? _initial;
  final List<StoreChange> applied = [];

  @override
  Future<AppState?> load() async => _initial;

  @override
  Future<void> apply(List<StoreChange> changes) async =>
      applied.addAll(changes);
}
