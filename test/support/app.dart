import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/app/app_scope.dart';
import 'package:stolf_app/app/feature_flags.dart';
import 'package:stolf_app/app/routes.dart';
import 'package:stolf_app/app/stolf_app.dart';
import 'package:stolf_app/data/app_repository.dart';
import 'package:stolf_app/domain/export_table.dart';
import 'package:stolf_app/domain/sheet_document.dart';
import 'package:stolf_app/domain/survey.dart';
import 'package:stolf_app/services/drive_service.dart';
import 'package:stolf_app/services/file_exporter.dart';
import 'package:stolf_app/services/location_service.dart';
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
    AppRepository? repository,
  }) : store = AppStore(state ?? initialState()),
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
