import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stolf_app/domain/map_source.dart';
import 'package:stolf_app/services/map_tiles.dart';

void main() {
  group('fonte do mapa', () {
    test('com a chave, o satélite vem da Esri', () {
      final source = sourceFor(MapBackground.satellite, arcgisKey: 'a+b/c');
      expect(source.background, MapBackground.satellite);
      expect(source.urlTemplate, contains('/tile/{z}/{y}/{x}?token=a%2Bb%2Fc'));
      expect(source.credit, startsWith('Powered by Esri'));
    });

    test('sem a chave, só há ruas', () {
      expect(availableBackgrounds(arcgisKey: ''), [MapBackground.streets]);
      expect(
        sourceFor(MapBackground.satellite, arcgisKey: '').background,
        MapBackground.streets,
      );
    });

    test('com a chave, os dois fundos podem ser escolhidos', () {
      expect(availableBackgrounds(arcgisKey: 'chave'), MapBackground.values);
    });
  });

  group('aviso de falta de imagem', () {
    final address = Uri.parse('https://mapa.example/1/2/3');

    Future<void> request(ObservedClient client) =>
        client.get(address).then<void>((_) {}, onError: (Object _) {});

    test(
      'só depois de várias falhas seguidas, e some no primeiro sucesso',
      () async {
        var online = false;
        final client = ObservedClient(
          MockClient(
            (_) async => online
                ? http.Response('', 200)
                : throw http.ClientException('sem rede'),
          ),
        );
        await request(client);
        await request(client);
        expect(client.failing.value, isFalse);
        await request(client);
        expect(client.failing.value, isTrue);
        online = true;
        await request(client);
        expect(client.failing.value, isFalse);
      },
    );

    test('recusa do fornecedor também conta', () async {
      final client = ObservedClient(
        MockClient((_) async => http.Response('', 403)),
      );
      for (var i = 0; i < ObservedClient.tolerance; i++) {
        await request(client);
      }
      expect(client.failing.value, isTrue);
    });

    test('pedido cancelado ao mover o mapa não é falha', () async {
      final client = ObservedClient(
        MockClient((_) async => throw http.RequestAbortedException()),
      );
      for (var i = 0; i < 5; i++) {
        await request(client);
      }
      expect(client.failing.value, isFalse);
    });
  });
}
