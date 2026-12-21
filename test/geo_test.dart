import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/geo.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/live_location.dart';

import 'helpers/pump_app.dart';

void main() {
  group('Konum çekirdeği', () {
    test('GEO-1 yuvarlama 3 ondalık (negatif dahil)', () {
      expect(roundCoord(38.35549), 38.355);
      expect(roundCoord(38.3556), 38.356);
      expect(roundCoord(-12.3456), -12.346);
      expect(approximate(const GeoPos(38.35549, 38.30951)), const GeoPos(38.355, 38.31));
    });

    test('GEO-2 geçerlilik ve Türkiye kutusu', () {
      expect(isValidGeo(38, 38), isTrue);
      expect(isValidGeo(double.nan, 38), isFalse);
      expect(isValidGeo(91, 38), isFalse);
      expect(isValidGeo(38, 181), isFalse);
      expect(isValidGeo(double.infinity, 0), isFalse);
      expect(inTurkey(const GeoPos(38.35, 38.31)), isTrue);
      expect(inTurkey(const GeoPos(35.8, 25.6)), isTrue);
      expect(inTurkey(const GeoPos(35.79, 38)), isFalse);
      expect(inTurkey(const GeoPos(48.85, 2.35)), isFalse); // Paris
    });

    test('GEO-3 mesafe (Haversine)', () {
      const a = GeoPos(38.355, 38.309);
      expect(distanceMeters(a, a), 0);
      expect(distanceMeters(const GeoPos(38.355, 38.309), const GeoPos(38.356, 38.309)),
          closeTo(111, 2));
      final ankara = distanceMeters(a, const GeoPos(39.933, 32.859)) / 1000;
      expect(ankara, closeTo(501.6, 3));
    });

    test('GEO-4 mesafe biçimi', () {
      expect(formatDistance(847), '850 m');
      expect(formatDistance(994), '990 m');
      expect(formatDistance(995), '1,0 km');
      expect(formatDistance(1000), '1,0 km');
      expect(formatDistance(2300), '2,3 km');
      expect(formatDistance(9960), '10 km');
      expect(formatDistance(14200), '14 km');
    });

    test('GEO-5 koordinat, harita bağlantısı, "n dk önce"', () {
      expect(formatCoord(const GeoPos(38.3552, 38.3096)), '38.355, 38.310');
      expect(mapsUri(const GeoPos(38.355, 38.31)).toString(),
          'https://www.google.com/maps/search/?api=1&query=38.355,38.31');
      final now = DateTime(2026, 12, 21, 12);
      expect(agoText(now.subtract(const Duration(seconds: 59)), now), 'az önce');
      expect(agoText(now.subtract(const Duration(seconds: 60)), now), '1 dk önce');
      expect(agoText(now.subtract(const Duration(minutes: 59)), now), '59 dk önce');
      expect(agoText(now.subtract(const Duration(minutes: 61)), now), '1 sa önce');
    });

    test('GEO-6 yakınlık sıralaması: konumsuz sonda, eşitlikte yeni önce, kararlı', () {
      const o = GeoPos(38.35, 38.31);
      final far = testItem(id: 'far', location: const GeoPos(38.40, 38.31));
      final near = testItem(id: 'near', location: const GeoPos(38.351, 38.31));
      final none1 = testItem(id: 'n1');
      final none2 = testItem(id: 'n2');
      final eskiEsit = testItem(
          id: 'eski', location: const GeoPos(38.36, 38.31), createdAt: DateTime(2026, 12, 1));
      final yeniEsit = testItem(
          id: 'yeni', location: const GeoPos(38.36, 38.31), createdAt: DateTime(2026, 12, 5));
      final r = sortByDistance([none1, far, eskiEsit, near, none2, yeniEsit], o);
      expect([for (final i in r) i.id], ['near', 'yeni', 'eski', 'far', 'n1', 'n2']);
    });
  });

  group('Konum modelleri', () {
    Map<String, dynamic> base() => {
          'type': 'lost',
          'status': 'active',
          'title': 'Cüzdan',
          'description': 'Siyah cüzdan açıklaması',
          'categoryId': 'c',
          'categoryName': 'Cüzdan',
          'districtId': 'd',
          'districtName': 'Kale',
          'eventDate': Timestamp.fromDate(DateTime(2026, 12, 10)),
          'expiresAt': Timestamp.fromDate(DateTime(2027, 1, 10)),
          'createdBy': 'u1',
        };

    test('LM-1 Item.location gidiş-dönüş, bozuk değerde null', () {
      final ok = Item.fromMap('i', {...base(), 'location': const GeoPoint(38.355, 38.309)});
      expect(ok.location, const GeoPos(38.355, 38.309));
      expect(Item.fromMap('i', base()).location, isNull);
      expect(Item.fromMap('i', {...base(), 'location': 'x'}).location, isNull);
      expect(Item.fromMap('i', {...base(), 'location': 5}).location, isNull);
      expect(ok.toDraft().location, const GeoPos(38.355, 38.309));
    });

    test('LM-2 LiveLocation okuma ve bozuk veri', () {
      final t = Timestamp.fromDate(DateTime(2026, 12, 21, 12));
      final l = LiveLocation.fromMap('u1', {
        'location': const GeoPoint(38.3, 38.3),
        'accuracy': 8,
        'startedAt': t,
        'expiresAt': Timestamp.fromDate(DateTime(2026, 12, 21, 13)),
        'updatedAt': t,
      })!;
      expect(l.uid, 'u1');
      expect(l.accuracy, 8.0);
      expect(LiveLocation.fromMap('u1', {'location': 'x'}), isNull);
      expect(LiveLocation.fromMap('u1', {}), isNull);
    });

    test('LM-3 süre dolumu ve "güncel değil" sınırları', () {
      final t0 = DateTime(2026, 12, 21, 12);
      LiveLocation mk({DateTime? updated}) => LiveLocation(
            uid: 'u1',
            pos: const GeoPos(38, 38),
            accuracy: 5,
            startedAt: t0,
            expiresAt: t0.add(const Duration(minutes: 60)),
            updatedAt: updated,
          );
      expect(mk().isExpired(t0.add(const Duration(minutes: 59))), isFalse);
      expect(mk().isExpired(t0.add(const Duration(minutes: 60))), isTrue);
      expect(mk(updated: t0).isStale(t0.add(const Duration(seconds: 120))), isFalse);
      expect(mk(updated: t0).isStale(t0.add(const Duration(seconds: 121))), isTrue);
      expect(mk().isStale(t0), isTrue); // updatedAt yok
    });
  });
}
