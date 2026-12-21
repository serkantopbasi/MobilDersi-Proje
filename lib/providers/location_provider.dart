import 'package:flutter/foundation.dart';

import '../core/geo.dart';
import '../services/location_service.dart';

/// Cihaz konumu (yalnız cihazda tutulur, sunucuya yazılmaz). Konum **kullanıcı
/// istediğinde** alınır; hiçbir yerde otomatik alınmaz.
class LocationProvider extends ChangeNotifier {
  LocationProvider(this.service);

  final LocationService service;

  GeoFix? lastFix;
  LocationFailure? failure;
  bool locating = false;

  bool get hasFix => lastFix != null;

  /// Konumu alır. Başarılıysa `true`; hatada [failure] doludur.
  Future<bool> locate() async {
    if (locating) return false;
    locating = true;
    failure = null;
    notifyListeners();
    try {
      final r = await service.current();
      if (r.ok) {
        lastFix = r.fix;
        return true;
      }
      failure = r.failure;
      return false;
    } catch (_) {
      failure = LocationFailure.unknown;
      return false;
    } finally {
      locating = false;
      notifyListeners();
    }
  }

  /// Verilen noktaya cihazdan uzaklık (m); konum veya hedef yoksa `null`.
  double? distanceTo(GeoPos? target) {
    final f = lastFix;
    if (f == null || target == null) return null;
    return distanceMeters(f.pos, target);
  }

  String? get failureMessage => switch (failure) {
        null => null,
        LocationFailure.serviceDisabled =>
          'Konum servisi kapalı. Cihaz ayarlarından açın.',
        LocationFailure.denied => 'Konum izni verilmedi.',
        LocationFailure.deniedForever =>
          'Konum izni kapalı. Ayarlardan izin verin.',
        LocationFailure.timeout => 'Konum alınamadı. Açık alanda tekrar deneyin.',
        LocationFailure.unknown => 'Konum alınamadı.',
      };

  /// Kalıcı red: kullanıcıyı ayarlara yönlendirmek gerekir.
  bool get needsSettings => failure == LocationFailure.deniedForever;

  void clear() {
    lastFix = null;
    failure = null;
    notifyListeners();
  }

  void clearFailure() {
    if (failure != null) {
      failure = null;
      notifyListeners();
    }
  }
}
