import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:http/retry.dart';

import '../domain/map_source.dart';

/// Imagens do mapa. Só pede algo à internet quando um mapa está aberto.
abstract interface class MapTileService {
  /// Fundos que podem ser escolhidos.
  List<MapBackground> get backgrounds;

  /// Fonte do fundo preferido, ou a alternativa disponível.
  MapSource sourceFor(MapBackground preferred);

  /// Uma sessão por mapa aberto.
  MapTileSession open();
}

abstract interface class MapTileSession {
  TileProvider get provider;

  /// Verdadeiro enquanto as imagens não chegam, por falta de internet ou
  /// recusa do fornecedor.
  ValueListenable<bool> get failing;

  void close();
}

final class NetworkMapTiles implements MapTileService {
  const NetworkMapTiles({required this.arcgisKey, this.createClient});

  /// Chave pública da Esri. Sem ela, só há o mapa de ruas.
  final String arcgisKey;
  final http.Client Function()? createClient;

  @override
  List<MapBackground> get backgrounds =>
      availableBackgrounds(arcgisKey: arcgisKey);

  @override
  MapSource sourceFor(MapBackground preferred) =>
      _sourceFor(preferred, arcgisKey);

  @override
  MapTileSession open() => _NetworkSession(
    RetryClient(createClient == null ? http.Client() : createClient!()),
  );
}

MapSource _sourceFor(MapBackground preferred, String arcgisKey) =>
    sourceFor(preferred, arcgisKey: arcgisKey);

final class _NetworkSession implements MapTileSession {
  _NetworkSession(http.Client client) : _client = ObservedClient(client);

  final ObservedClient _client;

  @override
  late final TileProvider provider = NetworkTileProvider(httpClient: _client);

  @override
  ValueListenable<bool> get failing => _client.failing;

  @override
  void close() => _client.close();
}

/// Cliente que percebe quando os pedidos param de dar certo. Uma falha isolada
/// não conta: o mapa continua útil com um quadro a menos.
final class ObservedClient extends http.BaseClient {
  ObservedClient(this._inner);

  static const tolerance = 3;

  final http.Client _inner;
  final ValueNotifier<bool> _failing = ValueNotifier(false);
  int _failures = 0;
  bool _closed = false;

  ValueListenable<bool> get failing => _failing;

  void _record({required bool success}) {
    if (_closed) return;
    _failures = success ? 0 : _failures + 1;
    _failing.value = _failures >= tolerance;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    try {
      final response = await _inner.send(request);
      _record(success: response.statusCode < 400);
      return response;
    } on http.RequestAbortedException {
      // O mapa saiu de cima daquele quadro: não é uma falha.
      rethrow;
    } on Object {
      _record(success: false);
      rethrow;
    }
  }

  @override
  void close() {
    _closed = true;
    _inner.close();
    _failing.dispose();
  }
}
