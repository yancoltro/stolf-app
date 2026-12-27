import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stolf_app/domain/export_table.dart';
import 'package:stolf_app/domain/sheet_document.dart';
import 'package:stolf_app/services/drive_service.dart';

final class FakeTokens implements AccessTokenSource {
  int forgotten = 0;

  @override
  Future<void> prepare() async {}

  @override
  Future<String> token() async => 'chave';

  @override
  Future<void> forget() async => forgotten++;
}

/// Google Drive e Sheets de mentira, só com o que o app usa.
final class FakeGoogle {
  FakeGoogle({this.existing = false, this.status = 200});

  final bool existing;
  final int status;
  final List<({String method, Uri uri, Object? body})> calls = [];

  Future<http.Response> handle(http.Request request) async {
    final body = request.body.isEmpty ? null : jsonDecode(request.body);
    calls.add((method: request.method, uri: request.url, body: body));
    expect(request.headers['Authorization'], 'Bearer chave');
    return http.Response.bytes(
      utf8.encode(jsonEncode(_reply(request, body))),
      status,
    );
  }

  Object _reply(http.Request request, Object? body) {
    final path = request.url.path;
    if (path.endsWith('/about')) {
      return {
        'user': {'emailAddress': 'produtor@example.com'},
      };
    }
    if (path.endsWith('/files') && request.method == 'GET') {
      final isFolder = request.url.queryParameters['q']!.contains('folder');
      return {
        'files': [
          if (existing)
            {
              'id': isFolder ? 'pasta' : 'planilha',
              'parents': isFolder ? ['raiz'] : ['pasta'],
            },
        ],
      };
    }
    if (path.endsWith('/files')) {
      final type = (body as Map)['mimeType'] as String;
      return {'id': type.endsWith('folder') ? 'pasta' : 'planilha'};
    }
    if (request.method == 'GET') {
      return {
        'sheets': [
          {
            'properties': {
              'sheetId': 0,
              'title': existing ? 'Minhas contas' : 'Página1',
            },
          },
        ],
      };
    }
    return const <String, Object?>{};
  }

  Iterable<Object?> bodiesOf(String suffix) => calls
      .where((call) => call.uri.path.endsWith(suffix))
      .map((call) => call.body);
}

void main() {
  const document = SheetDocument(
    fieldId: 'talhao-1',
    title: 'Talhão 3',
    tabs: [
      SheetTab(
        title: '14 dez 2026',
        pointCount: 1,
        table: ExportTable(
          header: ['ponto', 'lat', 'R_MPa'],
          rows: [
            [TextCell('P-01'), EmptyCell(), NumberCell(5.456, digits: 2)],
          ],
        ),
      ),
    ],
  );

  (GoogleDriveService, FakeGoogle, FakeTokens) service({
    bool existing = false,
    int status = 200,
  }) {
    final google = FakeGoogle(existing: existing, status: status);
    final tokens = FakeTokens();
    return (
      GoogleDriveService(client: MockClient(google.handle), tokens: tokens),
      google,
      tokens,
    );
  }

  test('conectar devolve o e-mail da conta', () async {
    final (drive, _, _) = service();
    expect(await drive.connect(), 'produtor@example.com');
  });

  test('primeiro envio cria a pasta, a planilha e a aba', () async {
    final (drive, google, _) = service();
    await drive.upload([document], folderName: 'stolfapp');

    final created = google.calls
        .where((c) => c.method == 'POST' && c.uri.path.endsWith('/files'))
        .map((c) => (c.body! as Map)['name']);
    expect(created, ['stolfapp', 'Talhão 3']);

    final requests =
        (google.bodiesOf(':batchUpdate').first! as Map)['requests'] as List;
    expect(requests.map((r) => (r as Map).keys.single), [
      'addSheet',
      'deleteSheet',
    ]);
  });

  test(
    'novo envio atualiza a mesma planilha sem apagar abas do usuário',
    () async {
      final (drive, google, _) = service(existing: true);
      await drive.upload([document], folderName: 'stolfapp');

      expect(
        google.calls.where(
          (c) => c.method == 'POST' && c.uri.path.endsWith('/files'),
        ),
        isEmpty,
      );
      final requests =
          (google.bodiesOf(':batchUpdate').first! as Map)['requests'] as List;
      expect(requests.map((r) => (r as Map).keys.single), ['addSheet']);
    },
  );

  test('números vão como números e vazios como vazios', () async {
    final (drive, google, _) = service();
    await drive.upload([document], folderName: 'stolfapp');
    final body = google.bodiesOf('values:batchUpdate').single! as Map;
    expect(body['valueInputOption'], 'RAW');
    expect((body['data'] as List).single, {
      'range': "'14 dez 2026'",
      'values': [
        ['ponto', 'lat', 'R_MPa'],
        ['P-01', '', 5.46],
      ],
    });
  });

  test('nome de pasta com aspas não quebra a busca', () async {
    final (drive, google, _) = service();
    await drive.upload([document], folderName: "D'Oeste");
    expect(
      google.calls.first.uri.queryParameters['q'],
      contains(r"name = 'D\'Oeste'"),
    );
  });

  test('autorização vencida é esquecida para entrar de novo', () async {
    final (drive, _, tokens) = service(status: 401);
    await expectLater(drive.connect(), throwsA(isA<DriveException>()));
    expect(tokens.forgotten, 1);
  });
}
