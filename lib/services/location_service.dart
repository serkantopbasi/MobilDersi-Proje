import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/geo.dart';

enum LocationFailure { serviceDisabled, denied, deniedForever, timeout, unknown }

/// Cihaz konumu ve doğruluğu (metre).
class GeoFix {
  const GeoFix(this.pos, this.accuracy);

  final GeoPos pos;
  final double accuracy;
}

class LocationResult {
  const LocationResult.ok(GeoFix this.fix) : failure = null;
  const LocationResult.fail(LocationFailure this.failure) : fix = null;

  final GeoFix? fix;
  final LocationFailure? failure;

  bool get ok => fix != null;
}

/// Ekranlar cihaz sensörüne doğrudan erişmez; bu arayüzü kullanır (testte sahtesi).
abstract class LocationService {
  /// İzin akışı + tek seferlik konum (zaman aşımı 12 sn).
  Future<LocationResult> current();

  /// İzin zaten alınmış varsayılır. Hata akışa hata olarak düşer.
  Stream<GeoFix> watch({int distanceFilterMeters = liveDistanceFilterMeters});

  /// Harici harita uygulamasını/tarayıcıyı açar; açılamazsa `false`.
  Future<bool> openMaps(GeoPos p);

  /// Kalıcı izin reddinde cihaz ayarlarını açar.
  Future<void> openSettings();
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<LocationResult> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.fail(LocationFailure.serviceDisabled);
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        return const LocationResult.fail(LocationFailure.deniedForever);
      }
      if (perm == LocationPermission.denied) {
        return const LocationResult.fail(LocationFailure.denied);
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return LocationResult.ok(GeoFix(GeoPos(p.latitude, p.longitude), p.accuracy));
    } on TimeoutException {
      return const LocationResult.fail(LocationFailure.timeout);
    } catch (_) {
      return const LocationResult.fail(LocationFailure.unknown);
    }
  }

  @override
  Stream<GeoFix> watch({int distanceFilterMeters = liveDistanceFilterMeters}) =>
      Geolocator.getPositionStream(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: distanceFilterMeters,
        ),
      ).map((p) => GeoFix(GeoPos(p.latitude, p.longitude), p.accuracy));

  @override
  Future<bool> openMaps(GeoPos p) async {
    try {
      return await launchUrl(mapsUri(p), mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> openSettings() async {
    await Geolocator.openAppSettings();
  }
}
