import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/app/app_scope.dart';
import 'package:stolf_app/app/feature_flags.dart';
import 'package:stolf_app/app/routes.dart';
import 'package:stolf_app/app/stolf_app.dart';
import 'package:stolf_app/data/app_repository.dart';
import 'package:stolf_app/domain/export_table.dart';
import 'package:stolf_app/domain/map_source.dart' as sources show sourceFor;
import 'package:stolf_app/domain/map_source.dart' hide sourceFor;
import 'package:stolf_app/domain/sheet_document.dart';
import 'package:stolf_app/domain/survey.dart';
import 'package:stolf_app/services/drive_service.dart';
import 'package:stolf_app/services/file_exporter.dart';
import 'package:stolf_app/services/location_service.dart';
import 'package:stolf_app/services/map_tiles.dart';
import 'package:stolf_app/services/sound_service.dart';
import 'package:stolf_app/state/app_state.dart';
import 'package:stolf_app/state/app_store.dart';
import 'package:stolf_app/state/state_persister.dart';

import 'fixtures.dart';

const phone = Size(390, 844);
const smallPhone = Size(360, 596);
const desktop = Size(1280, 800);

final class FakeLocation implements LocationService {
  FakeLocation(LocationStatus initial) : status = ValueNotifier(initial);

  @override
  final ValueNotifier<LocationStatus> status;
  int starts = 0;

  @override
  Future<void> start() async => starts++;
}

final class FakeSound implements SoundService {
  int plays = 0;

  @override
  Future<void> playImpact() async => plays++;
}

final class FakeExporter implements FileExporter {
  FakeExporter({this.outcome = ExportOutcome.downloaded});

  ExportOutcome outcome;
  final List<List<ExportFile>> exported = [];

  @override
  Future<ExportOutcome> export(List<ExportFile> files) async {
    exported.add(files);
    return outcome;
  }
}

final class FakeDrive implements DriveService {
  bool fails = false;
  final List<({List<SheetDocument> documents, String folder})> uploads = [];

  int prepared = 0;

  @override
  Future<void> prepare() async => prepared++;

  @override
  Future<String> connect() async =>
      fails ? throw const DriveException('sem rede') : 'produtor@example.com';

  @override
  Future<void> disconnect() async {}

  @override
  Future<void> upload(
    List<SheetDocument> documents, {
    required String folderName,
  }) async => uploads.add((documents: documents, folder: folderName));
}

/// Imagens de mentira. Guarda o endereço de cada quadro pedido.
final class FakeMapTiles implements MapTileService {
  FakeMapTiles({this.arcgisKey = 'chave'});

  final String arcgisKey;
  final List<String> requested = [];
  final ValueNotifier<bool> failing = ValueNotifier(false);
  int openSessions = 0;

  @override
  List<MapBackground> get backgrounds =>
      availableBackgrounds(arcgisKey: arcgisKey);

  @override
  MapSource sourceFor(MapBackground preferred) =>
      sources.sourceFor(preferred, arcgisKey: arcgisKey);

  @override
  MapTileSession open() {
    openSessions++;
    return _FakeSession(this);
  }
}

final class _FakeSession implements MapTileSession {
  _FakeSession(this._service);

  final FakeMapTiles _service;

  @override
  late final TileProvider provider = _FakeTileProvider(_service.requested);

  @override
  ValueListenable<bool> get failing => _service.failing;

  @override
  void close() => _service.openSessions--;
}

final class _FakeTileProvider extends TileProvider {
  _FakeTileProvider(this._requested);

  final List<String> _requested;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    _requested.add(getTileUrl(coordinates, options));
    return MemoryImage(TileProvider.transparentImage);
  }
}

/// App completo com serviços de mentira.
final class TestApp {
  TestApp({
    AppState? state,
    LocationStatus location = const LocationFixed(
      GeoPoint(latitude: -22.7251, longitude: -47.6493, accuracyM: 3),
    ),
    this.flags = const FeatureFlags(),
    this.storage = StorageHealth.ready,
    this.drive,
    FakeMapTiles? mapTiles,
    AppRepository? repository,
  }) : mapTiles = mapTiles ?? FakeMapTiles(),
       store = AppStore(state ?? initialState()),
       location = FakeLocation(location) {
    persister = StatePersister(
      store: store,
      repository: repository ?? MemoryRepository(),
    );
  }

  final AppStore store;
  final FakeLocation location;
  final FakeSound sound = FakeSound();
  final FakeExporter exporter = FakeExporter();
  final FakeDrive? drive;
  final FakeMapTiles mapTiles;
  final List<Uri> openedLinks = [];
  final FeatureFlags flags;
  final StorageHealth storage;
  late final StatePersister persister;

  /// Avança a cada leitura, para os identificadores não se repetirem.
  DateTime now = december14;

  AppState get state => store.value;

  Future<void> pump(
    WidgetTester tester, {
    Size size = phone,
    String location = Routes.collect,
    bool animations = false,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData.fromView(tester.view).copyWith(
          disableAnimations: !animations,
          textScaler: TextScaler.linear(textScale),
        ),
        child: StolfApp(
          initialLocation: location,
          services: AppServices(
            store: store,
            persister: persister,
            location: this.location,
            sound: sound,
            exporter: exporter,
            mapTiles: mapTiles,
            openLink: (address) async => openedLinks.add(address),
            drive: drive,
            flags: flags,
            storage: storage,
            clock: () => now = now.add(const Duration(milliseconds: 1)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// Elemento pelo nome que o leitor de tela fala.
Finder labeled(Pattern label) => find.bySemanticsLabel(label);

Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<ByteData> asset(String name) => rootBundle.load('assets/fonts/$name');
  final manrope = FontLoader('Manrope');
  for (final weight in const [400, 500, 600, 700, 800]) {
    manrope.addFont(asset('Manrope-$weight.ttf'));
  }
  final mono = FontLoader('JetBrainsMono')
    ..addFont(asset('JetBrainsMono-400.ttf'));
  await Future.wait([manrope.load(), mono.load()]);
}

/// Como as posições do dedo chegam em um aparelho lento.
enum Stutter {
  /// Em rajada, e a última demora. A velocidade que o Flutter estima sai com o
  /// sentido trocado.
  burst([1, 1, 1, 2, 2, 1, 2, 28]),

  /// Todas juntas, em um movimento só.
  merged([90]);

  const Stutter(this.gapsMs);

  final List<int> gapsMs;
}

Future<void> stutteringSwipe(
  WidgetTester tester,
  Offset start,
  double dx,
  Stutter stutter,
) async {
  final gapsMs = stutter.gapsMs;
  final finger = await tester.startGesture(start);
  var elapsed = Duration.zero;
  for (final gap in gapsMs) {
    elapsed += Duration(milliseconds: gap);
    await finger.moveBy(Offset(dx / gapsMs.length, 0), timeStamp: elapsed);
  }
  await finger.up(timeStamp: elapsed);
  await tester.pumpAndSettle();
}

/// Ponto em andamento na coleta.
Collecting draftOf(TestApp app) => app.state.stage as Collecting;
