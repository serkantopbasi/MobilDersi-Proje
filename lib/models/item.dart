import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/geo.dart';

/// İlan türü: kaybettim / buldum (rol değil, ilanın türüdür).
enum ItemType {
  lost,
  found;

  static ItemType fromString(Object? v) => ItemType.values.firstWhere(
    (t) => t.name == v,
    orElse: () => ItemType.lost,
  );

  String get label => this == ItemType.lost ? 'Kayıp' : 'Bulunan';
}

/// İlan yaşam döngüsü (docs/02 §5.1). Firestore değerleri `value`'dadır.
enum ItemStatus {
  pending('pending', 'Onay bekliyor'),
  active('active', 'Yayında'),
  matched('matched', 'Eşleşti'),
  returned('returned', 'Teslim edildi'),
  closed('closed', 'Kapandı'),
  rejected('rejected', 'Reddedildi'),
  removed('removed', 'Kaldırıldı'),
  expired('expired', 'Süresi doldu'),
  underReview('under_review', 'İncelemede');

  const ItemStatus(this.value, this.label);

  final String value;
  final String label;

  /// Bilinmeyen değer güvenli tarafta kalır: `removed` (gizli).
  static ItemStatus fromString(Object? v) => ItemStatus.values.firstWhere(
    (s) => s.value == v,
    orElse: () => ItemStatus.removed,
  );
}

DateTime _date(Object? v) =>
    v is Timestamp ? v.toDate() : DateTime.fromMillisecondsSinceEpoch(0);

String _s(Object? v) => v is String ? v : '';

/// Yalnız geçerli `GeoPoint` okunur; bozuk veri `null` olur.
GeoPos? _geo(Object? v) => v is GeoPoint && isValidGeo(v.latitude, v.longitude)
    ? GeoPos(v.latitude, v.longitude)
    : null;

/// Formdan gelen ilan içeriği (henüz kimlik/durum yok).
class ItemDraft {
  const ItemDraft({
    required this.type,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.categoryName,
    required this.districtId,
    required this.districtName,
    this.neighborhoodId,
    required this.eventDate,
    this.currentLocationNote,
    this.location,
  });

  final ItemType type;
  final String title;
  final String description;
  final String categoryId;
  final String categoryName;
  final String districtId;
  final String districtName;
  final String? neighborhoodId;
  final DateTime eventDate;
  final String? currentLocationNote;

  /// İsteğe bağlı yaklaşık olay konumu (≈110 m'ye yuvarlanmış).
  final GeoPos? location;
}

/// Firestore `items/{id}` belgesi (docs/04 §3.7).
class Item {
  const Item({
    required this.id,
    required this.type,
    required this.status,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.categoryName,
    required this.districtId,
    required this.districtName,
    this.neighborhoodId,
    required this.eventDate,
    this.currentLocationNote,
    this.location,
    this.keywords = const [],
    this.photoCount = 0,
    this.reportCount = 0,
    this.rejectionReason,
    required this.expiresAt,
    this.reviewedBy,
    this.matchedClaimId,
    required this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final ItemType type;
  final ItemStatus status;
  final String title;
  final String description;
  final String categoryId;
  final String categoryName;
  final String districtId;
  final String districtName;
  final String? neighborhoodId;
  final DateTime eventDate;
  final String? currentLocationNote;

  /// Yaklaşık olay konumu; yoksa veya geçersizse `null`.
  final GeoPos? location;
  final List<String> keywords;
  final int photoCount;
  final int reportCount;
  final String? rejectionReason;
  final DateTime expiresAt;
  final String? reviewedBy;

  /// Teslime giden onaylı talebin kimliği (yalnız `matched`/`returned` iken dolu).
  final String? matchedClaimId;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Item.fromMap(String id, Map<String, dynamic> m) {
    String? opt(String k) {
      final v = m[k];
      return v is String && v.isNotEmpty ? v : null;
    }

    return Item(
      id: id,
      type: ItemType.fromString(m['type']),
      status: ItemStatus.fromString(m['status']),
      title: _s(m['title']),
      description: _s(m['description']),
      categoryId: _s(m['categoryId']),
      categoryName: _s(m['categoryName']),
      districtId: _s(m['districtId']),
      districtName: _s(m['districtName']),
      neighborhoodId: opt('neighborhoodId'),
      eventDate: _date(m['eventDate']),
      currentLocationNote: opt('currentLocationNote'),
      location: _geo(m['location']),
      keywords: m['keywords'] is List
          ? [
              for (final k in m['keywords'] as List)
                if (k is String) k,
            ]
          : const [],
      photoCount: m['photoCount'] is int ? m['photoCount'] as int : 0,
      reportCount: m['reportCount'] is int ? m['reportCount'] as int : 0,
      rejectionReason: opt('rejectionReason'),
      expiresAt: _date(m['expiresAt']),
      reviewedBy: opt('reviewedBy'),
      matchedClaimId: opt('matchedClaimId'),
      createdBy: _s(m['createdBy']),
      createdAt: m['createdAt'] is Timestamp ? _date(m['createdAt']) : null,
      updatedAt: m['updatedAt'] is Timestamp ? _date(m['updatedAt']) : null,
    );
  }

  bool isExpired(DateTime now) => expiresAt.isBefore(now);
  bool isOwnedBy(String uid) => createdBy == uid;

  /// Düzenleme formu için içerik kopyası.
  ItemDraft toDraft() => ItemDraft(
    type: type,
    title: title,
    description: description,
    categoryId: categoryId,
    categoryName: categoryName,
    districtId: districtId,
    districtName: districtName,
    neighborhoodId: neighborhoodId,
    eventDate: eventDate,
    currentLocationNote: currentLocationNote,
    location: location,
  );
}
