import '../core/turkish.dart';
import 'item.dart';

/// Bir ilçe veya kategorideki ilan sayıları.
class StatGroup {
  const StatGroup(this.name, {required this.lost, required this.found});

  final String name;
  final int lost;
  final int found;

  int get total => lost + found;
}

/// İlanlardan hesaplanan rapor (docs/modules/reports-statistics.md §2).
class ItemStats {
  const ItemStats({
    required this.total,
    required this.lost,
    required this.found,
    required this.byStatus,
    required this.publishedFound,
    required this.districts,
    required this.categories,
  });

  final int total;
  final int lost;
  final int found;
  final Map<ItemStatus, int> byStatus;

  /// Onaydan geçmiş bulunan ilanlar (çözülme oranının paydası, K-R4).
  final int publishedFound;
  final List<StatGroup> districts;
  final List<StatGroup> categories;

  int count(ItemStatus s) => byStatus[s] ?? 0;

  /// Teslim edilen / yayınlanan bulunan ilan; payda yoksa `null`.
  double? get resolutionRate =>
      publishedFound == 0 ? null : count(ItemStatus.returned) / publishedFound;

  factory ItemStats.from(List<Item> items, DateTime now) {
    final byStatus = <ItemStatus, int>{};
    var lost = 0;
    var publishedFound = 0;
    for (final i in items) {
      // Süresi geçmiş yayın "Süresi doldu" sayılır (K-R3).
      final status = i.status == ItemStatus.active && i.isExpired(now)
          ? ItemStatus.expired
          : i.status;
      byStatus[status] = (byStatus[status] ?? 0) + 1;
      if (i.type == ItemType.lost) {
        lost++;
      } else if (status != ItemStatus.pending &&
          status != ItemStatus.rejected) {
        publishedFound++;
      }
    }
    return ItemStats(
      total: items.length,
      lost: lost,
      found: items.length - lost,
      byStatus: byStatus,
      publishedFound: publishedFound,
      districts: _group(items, (i) => i.districtId, (i) => i.districtName),
      categories: _group(items, (i) => i.categoryId, (i) => i.categoryName),
    );
  }

  static List<StatGroup> _group(
    List<Item> items,
    String Function(Item) id,
    String Function(Item) name,
  ) {
    final grouped = <String, List<Item>>{};
    for (final i in items) {
      grouped.putIfAbsent(id(i), () => []).add(i);
    }
    return [
      for (final g in grouped.values)
        StatGroup(
          name(g.first),
          lost: g.where((i) => i.type == ItemType.lost).length,
          found: g.where((i) => i.type == ItemType.found).length,
        ),
    ]..sort((a, b) {
      final byTotal = b.total.compareTo(a.total);
      return byTotal != 0 ? byTotal : compareTr(a.name, b.name);
    });
  }
}
