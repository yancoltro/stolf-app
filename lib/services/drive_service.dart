import 'dart:convert';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../domain/export_table.dart';
import '../domain/sheet_document.dart';

/// Acesso só aos arquivos criados pelo próprio app.
const driveFileScope = 'https://www.googleapis.com/auth/drive.file';

final class DriveException implements Exception {
  const DriveException(this.message);
  final String message;

  @override
  String toString() => 'DriveException: $message';
}

/// Envio das planilhas para o Google Drive.
abstract interface class DriveService {
  /// Pede a conta e a permissão. Devolve o e-mail conectado.
  Future<String> connect();

  /// Esquece a conta, para o usuário escolher outra.
  Future<void> disconnect();

  /// Cria ou atualiza uma planilha por talhão dentro de [folderName].
  Future<void> upload(
    List<SheetDocument> documents, {
    required String folderName,
  });
}

/// De onde vem a autorização do Google.
abstract interface class AccessTokenSource {
  Future<String> token();
  Future<void> forget();
}

final class GoogleTokenSource implements AccessTokenSource {
  GoogleTokenSource(this._clientId);

  final String _clientId;
  Future<void>? _ready;
  String? _token;

  @override
  Future<String> token() async {
    final current = _token;
    if (current != null) return current;
    await (_ready ??= GoogleSignIn.instance.initialize(clientId: _clientId));
    final authorization = await GoogleSignIn.instance.authorizationClient
        .authorizeScopes(const [driveFileScope]);
    return _token = authorization.accessToken;
  }

  @override
  Future<void> forget() async {
    final current = _token;
    _token = null;
    if (current == null) return;
    await GoogleSignIn.instance.authorizationClient.clearAuthorizationToken(
      accessToken: current,
    );
  }
}

typedef _Json = Map<String, Object?>;

/// Cliente das APIs REST do Drive (v3) e do Sheets (v4).
final class GoogleDriveService implements DriveService {
  const GoogleDriveService({required this._client, required this._tokens});

  final http.Client _client;
  final AccessTokenSource _tokens;

  static const _folderType = 'application/vnd.google-apps.folder';
  static const _sheetType = 'application/vnd.google-apps.spreadsheet';

  /// Propriedade que liga a planilha ao talhão, mesmo se ela for renomeada.
  static const _fieldKey = 'stolfField';

  @override
  Future<String> connect() async {
    final about = await _send(
      'GET',
      Uri.https('www.googleapis.com', '/drive/v3/about', {
        'fields': 'user(emailAddress)',
      }),
    );
    return switch (about) {
      {'user': {'emailAddress': final String email}} => email,
      _ => '',
    };
  }

  @override
  Future<void> disconnect() => _tokens.forget();

  @override
  Future<void> upload(
    List<SheetDocument> documents, {
    required String folderName,
  }) async {
    final folderId = await _ensureFolder(folderName);
    for (final document in documents) {
      await _syncSheet(document, folderId);
    }
  }

  Future<String> _ensureFolder(String name) async {
    final found = await _findFiles(
      "mimeType = '$_folderType' and name = '${_quoted(name)}' "
      "and 'root' in parents and trashed = false",
    );
    return found.isNotEmpty
        ? found.first.id
        : _createFile({'name': name, 'mimeType': _folderType});
  }

  Future<void> _syncSheet(SheetDocument document, String folderId) async {
    final found = await _findFiles(
      "appProperties has { key='$_fieldKey' and "
      "value='${_quoted(document.fieldId)}' } and trashed = false",
    );
    final existing = found.firstOrNull;
    final fileId =
        existing?.id ??
        await _createFile({
          'name': document.title,
          'mimeType': _sheetType,
          'parents': [folderId],
          'appProperties': {_fieldKey: document.fieldId},
        });
    if (existing != null && !existing.parents.contains(folderId)) {
      await _send(
        'PATCH',
        Uri.https('www.googleapis.com', '/drive/v3/files/$fileId', {
          'addParents': folderId,
          'removeParents': existing.parents.join(','),
        }),
        const {},
      );
    }
    await _ensureTabs(fileId, document, removeOthers: existing == null);
    await _writeTabs(fileId, document);
  }

  /// Cria as abas que faltam. Abas feitas pelo usuário não são tocadas; só a
  /// aba vazia de uma planilha recém-criada é removida.
  Future<void> _ensureTabs(
    String fileId,
    SheetDocument document, {
    required bool removeOthers,
  }) async {
    final sheet = await _send(
      'GET',
      _sheets(fileId, '', {'fields': 'sheets.properties(sheetId,title)'}),
    );
    final current = {
      for (final item in (sheet['sheets'] as List<Object?>? ?? const []))
        if (item case {
          'properties': {'sheetId': final int id, 'title': final String title},
        })
          title: id,
    };
    final wanted = {for (final tab in document.tabs) tab.title};
    final requests = [
      for (final title in wanted)
        if (!current.containsKey(title))
          {
            'addSheet': {
              'properties': {'title': title},
            },
          },
      if (removeOthers)
        for (final MapEntry(:key, :value) in current.entries)
          if (!wanted.contains(key))
            {
              'deleteSheet': {'sheetId': value},
            },
    ];
    if (requests.isEmpty) return;
    await _send('POST', _sheets(fileId, ':batchUpdate'), {
      'requests': requests,
    });
  }

  Future<void> _writeTabs(String fileId, SheetDocument document) async {
    final ranges = [for (final tab in document.tabs) _range(tab.title)];
    await _send('POST', _sheets(fileId, '/values:batchClear'), {
      'ranges': ranges,
    });
    await _send('POST', _sheets(fileId, '/values:batchUpdate'), {
      'valueInputOption': 'RAW',
      'data': [
        for (final (index, tab) in document.tabs.indexed)
          {
            'range': ranges[index],
            'values': [
              tab.table.header,
              for (final row in tab.table.rows) row.map(_cellValue).toList(),
            ],
          },
      ],
    });
  }

  Future<List<({String id, List<String> parents})>> _findFiles(
    String query,
  ) async {
    final result = await _send(
      'GET',
      Uri.https('www.googleapis.com', '/drive/v3/files', {
        'q': query,
        'fields': 'files(id,parents)',
        'orderBy': 'createdTime',
      }),
    );
    return [
      for (final file in (result['files'] as List<Object?>? ?? const []))
        if (file case {'id': final String id})
          (
            id: id,
            parents: switch (file) {
              {'parents': final List<Object?> parents} =>
                parents.whereType<String>().toList(),
              _ => const <String>[],
            },
          ),
    ];
  }

  Future<String> _createFile(_Json metadata) async {
    final created = await _send(
      'POST',
      Uri.https('www.googleapis.com', '/drive/v3/files', {'fields': 'id'}),
      metadata,
    );
    return switch (created['id']) {
      final String id => id,
      _ => throw const DriveException('Resposta sem o id do arquivo'),
    };
  }

  Future<_Json> _send(String method, Uri uri, [_Json? body]) async {
    final request = http.Request(method, uri)
      ..headers['Authorization'] = 'Bearer ${await _tokens.token()}';
    if (body != null) {
      request
        ..headers['Content-Type'] = 'application/json; charset=utf-8'
        ..body = jsonEncode(body);
    }
    final response = await http.Response.fromStream(
      await _client.send(request),
    );
    if (response.statusCode == 401) await _tokens.forget();
    if (response.statusCode ~/ 100 != 2) {
      throw DriveException('HTTP ${response.statusCode}');
    }
    return response.body.isEmpty
        ? const {}
        : jsonDecode(utf8.decode(response.bodyBytes)) as _Json;
  }

  static Uri _sheets(String id, String path, [Map<String, String>? query]) =>
      Uri.parse('https://sheets.googleapis.com/v4/spreadsheets/$id$path')
          .replace(queryParameters: query);

  static String _range(String tab) => "'${tab.replaceAll("'", "''")}'";

  static String _quoted(String text) =>
      text.replaceAll(r'\', r'\\').replaceAll("'", r"\'");

  static Object _cellValue(Cell cell) => switch (cell) {
    TextCell(:final text) => text,
    NumberCell(:final value, :final digits) => num.parse(
      value.toStringAsFixed(digits),
    ),
    EmptyCell() => '',
  };
}
