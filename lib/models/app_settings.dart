// Enum adları varsayılan sabitleri gölgelediği için önekle alınır.
import '../core/claim_validators.dart' as claim_defaults;
import '../core/item_validators.dart' as item_defaults;
import 'report.dart' as report_defaults;

/// Yöneticinin değiştirebildiği tek ayar (docs/modules/admin.md §5).
enum SettingKey {
  itemValidityDays(
    'İlan geçerlilik süresi (gün)',
    7,
    360,
    item_defaults.itemValidityDays,
  ),
  maxPendingItems(
    'Onay bekleyen ilan sınırı',
    1,
    20,
    item_defaults.maxPendingItems,
  ),
  matchMinScore(
    'Eşleşme için en düşük puan',
    40,
    100,
    claim_defaults.matchThreshold,
  ),
  reportThreshold(
    'İncelemeye alan şikayet sayısı',
    2,
    10,
    report_defaults.reportThreshold,
  );

  const SettingKey(this.label, this.min, this.max, this.fallback);
  final String label;
  final int min;
  final int max;
  final int fallback;

  /// Firestore alan adı (`maxPendingItems` şemada `maxPendingItemsPerUser`).
  String get field => this == maxPendingItems ? 'maxPendingItemsPerUser' : name;
}

/// `app_settings/global`. Belge ya da alan yoksa varsayılan kullanılır.
class AppSettings {
  const AppSettings([this._values = const {}]);

  final Map<SettingKey, int> _values;

  int operator [](SettingKey key) => _values[key] ?? key.fallback;

  factory AppSettings.fromMap(Map<String, dynamic>? data) => AppSettings({
    for (final k in SettingKey.values)
      if (data?[k.field] case final int v when v >= k.min && v <= k.max) k: v,
  });
}
