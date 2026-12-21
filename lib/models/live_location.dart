import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/geo.dart';

/// `handovers/{id}/live_locations/{uid}`: teslimde süreli paylaşılan canlı konum.
class LiveLocation {
  const LiveLocation({
    required this.uid,
    required this.pos,
    required this.accuracy,
    required this.startedAt,
    required this.expiresAt,
    this.updatedAt,
  });

  final String uid;
  final GeoPos pos;
  final double accuracy;
  final DateTime startedAt;
  final DateTime expiresAt;
  final DateTime? updatedAt;

  /// Bozuk/eksik veri `null` döner: kullanılamaz kayıt atlanır, çökmez.
  static LiveLocation? fromMap(String id, Map<String, dynamic> m) {
    final loc = m['location'];
    final started = m['startedAt'];
    final expires = m['expiresAt'];
    if (loc is! GeoPoint || started is! Timestamp || expires is! Timestamp) {
      return null;
    }
    if (!isValidGeo(loc.latitude, loc.longitude)) return null;
    final acc = m['accuracy'];
    final updated = m['updatedAt'];
    return LiveLocation(
      uid: id,
      pos: GeoPos(loc.latitude, loc.longitude),
      accuracy: acc is num ? acc.toDouble() : 0,
      startedAt: started.toDate(),
      expiresAt: expires.toDate(),
      updatedAt: updated is Timestamp ? updated.toDate() : null,
    );
  }

  bool isExpired(DateTime now) => !expiresAt.isAfter(now);

  /// Son güncelleme [liveStaleSeconds] saniyeden eskiyse (veya yoksa) güncel değil.
  bool isStale(DateTime now) =>
      updatedAt == null || now.difference(updatedAt!).inSeconds > liveStaleSeconds;
}
