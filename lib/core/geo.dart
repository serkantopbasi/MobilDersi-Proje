import 'dart:math' as math;

import '../models/item.dart';

// Konum çekirdeği: saf Dart, paket bağımsız (docs/prompts/location.md §3).

const liveShareMinutes = 60;
const liveStaleSeconds = 120;
const liveWriteIntervalSeconds = 10;
const liveDistanceFilterMeters = 15;

/// İstemci saati sunucudan ileride olsa da kuralın 60 dk sınırı aşılmasın diye payı.
const liveExpirySafetySeconds = 60;

/// Enlem/boylam çifti.
class GeoPos {
  const GeoPos(this.lat, this.lng);

  final double lat;
  final double lng;

  @override
  bool operator ==(Object other) =>
      other is GeoPos && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'GeoPos($lat, $lng)';
}

/// 3 ondalığa (≈110 m) yuvarlar: ilan konumu yaklaşık tutulur (KVKK).
double roundCoord(double v) => (v * 1000).round() / 1000;

GeoPos approximate(GeoPos p) => GeoPos(roundCoord(p.lat), roundCoord(p.lng));

bool isValidGeo(double lat, double lng) =>
    lat.isFinite &&
    lng.isFinite &&
    lat >= -90 &&
    lat <= 90 &&
    lng >= -180 &&
    lng <= 180;

/// Türkiye'yi kaba bir kutu olarak kapsar (kurallardakiyle aynı sınırlar).
bool inTurkey(GeoPos p) =>
    isValidGeo(p.lat, p.lng) &&
    p.lat >= 35.8 &&
    p.lat <= 42.2 &&
    p.lng >= 25.6 &&
    p.lng <= 44.9;

/// Haversine, yarıçap 6371000 m.
double distanceMeters(GeoPos a, GeoPos b) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(b.lat - a.lat);
  final dLng = rad(b.lng - a.lng);
  final h = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(a.lat)) * math.cos(rad(b.lat)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.min(1, math.sqrt(h)));
}

/// "850 m", "2,3 km", "14 km".
String formatDistance(double m) {
  final r = (m / 10).round() * 10;
  if (r < 1000) return '$r m';
  final km = m / 1000;
  if (km < 9.95) return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
  return '${km.round()} km';
}

/// "38.355, 38.309"
String formatCoord(GeoPos p) =>
    '${p.lat.toStringAsFixed(3)}, ${p.lng.toStringAsFixed(3)}';

/// Harici harita uygulamasında/tarayıcıda açılan evrensel bağlantı.
Uri mapsUri(GeoPos p) => Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=${p.lat},${p.lng}');

String agoText(DateTime t, DateTime now) {
  final s = now.difference(t).inSeconds;
  if (s < 60) return 'az önce';
  final m = s ~/ 60;
  if (m < 60) return '$m dk önce';
  return '${m ~/ 60} sa önce';
}

/// Konumlu ilanları mesafeye göre (artan) sıralar; konumsuzlar sonda.
/// Eşit mesafede yeni ilan önce; sıra kararlıdır.
List<Item> sortByDistance(List<Item> items, GeoPos origin) {
  final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
  indexed.sort((a, b) {
    final la = a.$2.location, lb = b.$2.location;
    if (la == null && lb == null) return a.$1.compareTo(b.$1);
    if (la == null) return 1;
    if (lb == null) return -1;
    final c = distanceMeters(origin, la).compareTo(distanceMeters(origin, lb));
    if (c != 0) return c;
    final ca = a.$2.createdAt, cb = b.$2.createdAt;
    if (ca != null && cb != null && ca != cb) return cb.compareTo(ca);
    return a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}
