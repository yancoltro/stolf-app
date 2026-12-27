import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../domain/survey.dart';

/// Situação do GPS.
sealed class LocationStatus {
  const LocationStatus();
}

final class LocationSearching extends LocationStatus {
  const LocationSearching();
}

final class LocationFixed extends LocationStatus {
  const LocationFixed(this.point);
  final GeoPoint point;
}

/// O usuário ou o navegador não permitiu.
final class LocationDenied extends LocationStatus {
  const LocationDenied();
}

/// Sem sinal, GPS desligado ou recurso inexistente.
final class LocationUnavailable extends LocationStatus {
  const LocationUnavailable();
}

/// Posição a gravar no ponto, se houver.
GeoPoint? fixOf(LocationStatus status) => switch (status) {
  LocationFixed(:final point) => point,
  LocationSearching() || LocationDenied() || LocationUnavailable() => null,
};

abstract interface class LocationService {
  ValueListenable<LocationStatus> get status;

  /// Começa a acompanhar a posição. Chamar de novo tenta outra vez.
  Future<void> start();
}

/// GPS do aparelho ou do navegador.
final class DeviceLocationService implements LocationService {
  DeviceLocationService();

  final ValueNotifier<LocationStatus> _status = ValueNotifier(
    const LocationSearching(),
  );
  StreamSubscription<Position>? _subscription;

  @override
  ValueListenable<LocationStatus> get status => _status;

  @override
  Future<void> start() async {
    await _subscription?.cancel();
    _status.value = const LocationSearching();
    try {
      final permission = switch (await Geolocator.checkPermission()) {
        LocationPermission.denied || LocationPermission.unableToDetermine =>
          await Geolocator.requestPermission(),
        final current => current,
      };
      switch (permission) {
        case LocationPermission.always || LocationPermission.whileInUse:
          _listen();
        case LocationPermission.denied || LocationPermission.deniedForever:
          _status.value = const LocationDenied();
        case LocationPermission.unableToDetermine:
          _listen();
      }
    } on Object catch (error) {
      _status.value = statusOfError(error);
    }
  }

  void _listen() {
    _subscription =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.best,
          ),
        ).listen(
          (position) => _status.value = LocationFixed(
            GeoPoint(
              latitude: position.latitude,
              longitude: position.longitude,
              accuracyM: position.accuracy,
            ),
          ),
          onError: (Object error) => _status.value = statusOfError(error),
        );
  }
}

LocationStatus statusOfError(Object error) => switch (error) {
  PermissionDeniedException() => const LocationDenied(),
  _ => const LocationUnavailable(),
};
