import 'package:flutter/foundation.dart';

import '../models/item_stats.dart';
import '../repositories/stats_repository.dart';

/// Raporlar ekranının durumu (docs/modules/reports-statistics.md).
class StatsProvider extends ChangeNotifier {
  StatsProvider(this._repo, {DateTime Function()? now})
    : _now = now ?? DateTime.now {
    load();
  }

  final StatsRepository _repo;
  final DateTime Function() _now;
  bool _disposed = false;

  bool loading = true;
  String? error;
  ItemStats? stats;

  /// İlk yükleme ve "Yenile". Yenileme başarısızsa eski rapor ekranda kalır.
  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      stats = ItemStats.from(await _repo.fetchAllItems(), _now());
    } catch (_) {
      error = 'Raporlar yüklenemedi.';
    }
    loading = false;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
