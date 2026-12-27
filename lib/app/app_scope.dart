import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/drive_service.dart';
import '../services/file_exporter.dart';
import '../services/location_service.dart';
import '../services/map_tiles.dart';
import '../services/sound_service.dart';
import '../state/app_event.dart';
import '../state/app_state.dart';
import '../state/app_store.dart';
import '../state/state_persister.dart';
import 'feature_flags.dart';

/// Situação do armazenamento local ao abrir o app.
enum StorageHealth {
  ready,

  /// O navegador não oferece armazenamento, por exemplo em alguns modos
  /// anônimos.
  unavailable,

  /// Há dados gravados, mas não foi possível lê-los. Eles não são apagados.
  unreadable,
}

/// Tudo o que as telas usam do mundo externo.
final class AppServices {
  const AppServices({
    required this.store,
    required this.persister,
    required this.location,
    required this.sound,
    required this.exporter,
    required this.mapTiles,
    this.openLink = launchUrl,
    this.drive,
    this.flags = const FeatureFlags(),
    this.storage = StorageHealth.ready,
    this.clock = DateTime.now,
  });

  final AppStore store;
  final StatePersister persister;
  final LocationService location;
  final SoundService sound;
  final FileExporter exporter;
  final MapTileService mapTiles;

  /// Abre um endereço fora do app.
  final Future<void> Function(Uri address) openLink;

  /// `null` quando o envio ao Google Drive não está configurado.
  final DriveService? drive;
  final FeatureFlags flags;

  final StorageHealth storage;
  final DateTime Function() clock;

  /// Identificador único e ordenável pelo momento da criação.
  String newId() => clock().microsecondsSinceEpoch.toRadixString(36);
}

/// Entrega o estado e os serviços às telas. Quem lê o estado é redesenhado a
/// cada mudança.
final class AppScope extends InheritedNotifier<AppStore> {
  AppScope({required this.services, required super.child, super.key})
    : super(notifier: services.store);

  final AppServices services;

  static AppScope _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  static AppScope _read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!;
}

extension AppContext on BuildContext {
  AppState get appState => AppScope._of(this).services.store.value;

  AppServices get services => AppScope._read(this).services;

  void dispatch(AppEvent event) => services.store.dispatch(event);
}
