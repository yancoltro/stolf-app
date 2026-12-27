import 'dart:async';

import 'package:google_identity_services_web/loader.dart';
import 'package:google_identity_services_web/oauth2.dart';

import 'drive_service.dart';

/// `null` sem a identificação do app no Google.
AccessTokenSource? createGoogleTokenSource(String clientId) =>
    clientId.isEmpty ? null : _BrowserTokenSource(clientId);

/// Login do Google em uma janela do navegador.
final class _BrowserTokenSource implements AccessTokenSource {
  _BrowserTokenSource(this._clientId);

  static const _loadTimeout = Duration(seconds: 20);

  final String _clientId;
  Future<void>? _library;
  String? _token;

  @override
  Future<void> prepare() async {
    try {
      await (_library ??= loadWebSdk().timeout(_loadTimeout));
    } on Object {
      // Sem internet, por exemplo. A próxima tentativa carrega de novo.
      _library = null;
      throw const DriveException('login do Google indisponível');
    }
  }

  @override
  Future<String> token() async {
    final current = _token;
    if (current != null) return current;
    await prepare();
    return _token = await _askUser();
  }

  @override
  Future<void> forget() async => _token = null;

  Future<String> _askUser() {
    final answer = Completer<String>();
    void fail(String reason) {
      if (!answer.isCompleted) answer.completeError(DriveException(reason));
    }

    oauth2
        .initTokenClient(
          TokenClientConfig(
            client_id: _clientId,
            scope: const [driveFileScope],
            prompt: 'select_account',
            callback: (response) => switch (response.access_token) {
              final token? when !answer.isCompleted => answer.complete(token),
              _ => fail(response.error ?? 'acesso não autorizado'),
            },
            error_callback: (error) => fail(error?.message ?? 'login fechado'),
          ),
        )
        .requestAccessToken();
    return answer.future;
  }
}
