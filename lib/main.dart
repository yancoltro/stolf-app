import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import 'app/app_scope.dart';
import 'app/feature_flags.dart';
import 'app/stolf_app.dart';
import 'data/app_repository.dart';
import 'data/open_repository.dart';
import 'design_system/decimal_keyboard.dart';
import 'design_system/drag_click.dart';
import 'services/drive_service.dart';
import 'services/file_exporter.dart';
import 'services/google_token_source.dart';
import 'services/location_service.dart';
import 'services/map_tiles.dart';
import 'services/sound_service.dart';
import 'state/app_state.dart';
import 'state/app_store.dart';
import 'state/state_persister.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Na web, a árvore de acessibilidade só é criada quando pedida. Ela fica
  // sempre ligada: serve aos leitores de tela e aos testes no navegador.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  keepDecimalKeyboard();
  ignoreClicksAfterDrag();
  _registerFontLicenses();
  runApp(StolfApp(services: await _startServices()));
}

Future<AppServices> _startServices() async {
  final (:repository, :saved, :health) = await _openStorage();
  final store = AppStore(
    saved ?? firstRunState(fieldId: 'talhao-1', now: DateTime.now()),
  );
  const flags = FeatureFlags.fromBuild();
  return AppServices(
    store: store,
    persister: StatePersister(
      store: store,
      repository: repository,
      alreadySaved: saved,
    ),
    location: DeviceLocationService(),
    sound: createSoundService(),
    exporter: createFileExporter(),
    mapTiles: NetworkMapTiles(arcgisKey: flags.arcgisKey),
    drive: switch (createGoogleTokenSource(flags.googleClientId)) {
      final tokens? => GoogleDriveService(
        client: http.Client(),
        tokens: tokens,
      ),
      null => null,
    },
    flags: flags,
    storage: health,
  );
}

typedef _Storage = ({
  AppRepository repository,
  AppState? saved,
  StorageHealth health,
});

/// Abre os dados salvos. Se algo falhar, o app funciona só na memória e avisa,
/// sem tocar no que já estava gravado.
Future<_Storage> _openStorage() async {
  final AppRepository repository;
  try {
    repository = await openLocalRepository();
  } on Object {
    return (
      repository: MemoryRepository(),
      saved: null,
      health: StorageHealth.unavailable,
    );
  }
  try {
    return (
      repository: repository,
      saved: await repository.load(),
      health: StorageHealth.ready,
    );
  } on Object {
    return (
      repository: MemoryRepository(),
      saved: null,
      health: StorageHealth.unreadable,
    );
  }
}

void _registerFontLicenses() => LicenseRegistry.addLicense(() async* {
  for (final (package, file) in const [
    ('Manrope', 'OFL-Manrope.txt'),
    ('JetBrains Mono', 'OFL-JetBrainsMono.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks([
      package,
    ], await rootBundle.loadString('assets/fonts/$file'));
  }
});
