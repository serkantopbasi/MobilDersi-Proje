import 'package:cloud_firestore/cloud_firestore.dart';

import 'item.dart';

const maxSavedSearches = 5;

/// Kayıtlı arama (docs/modules/saved-search.md).
class SavedSearch {
  const SavedSearch({
    required this.type,
    required this.createdAt,
    this.categoryId,
    this.categoryName,
    this.districtId,
    this.districtName,
  });

  final ItemType type;
  final String? categoryId;
  final String? categoryName;
  final String? districtId;
  final String? districtName;
  final DateTime createdAt;

  String get label => [
    type == ItemType.lost ? 'Kayıp' : 'Bulunan',
    categoryName ?? 'Tüm kategoriler',
    districtName ?? 'Tüm ilçeler',
  ].join(' · ');

  bool sameFilter(SavedSearch o) =>
      type == o.type &&
      categoryId == o.categoryId &&
      districtId == o.districtId;

  /// Arama kaydedildikten sonra yayınlanan, uyan ilan.
  bool matches(Item i) =>
      i.type == type &&
      (categoryId == null || i.categoryId == categoryId) &&
      (districtId == null || i.districtId == districtId) &&
      (i.updatedAt ?? i.createdAt)?.isAfter(createdAt) == true;

  Map<String, dynamic> toMap() => {
    'type': type.name,
    'categoryId': ?categoryId,
    'categoryName': ?categoryName,
    'districtId': ?districtId,
    'districtName': ?districtName,
    'createdAt': Timestamp.fromDate(createdAt),
  };

  /// Bozuk kayıt `null` döner.
  static SavedSearch? fromMap(Object? m) {
    if (m is! Map) return null;
    final type = ItemType.values.where((t) => t.name == m['type']).firstOrNull;
    final at = m['createdAt'];
    if (type == null || at is! Timestamp) return null;
    String? s(String k) => m[k] is String ? m[k] as String : null;
    return SavedSearch(
      type: type,
      categoryId: s('categoryId'),
      categoryName: s('categoryName'),
      districtId: s('districtId'),
      districtName: s('districtName'),
      createdAt: at.toDate(),
    );
  }
}
