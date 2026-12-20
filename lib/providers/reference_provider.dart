import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/data_errors.dart';
import '../core/turkish.dart';
import '../models/reference_models.dart';
import '../repositories/reference_repository.dart';

/// Referans verileri (kategori, ilçe, mahalle, teslim noktası) tutar.
/// Şartname: docs/prompts/reference-data.md §5.
class ReferenceProvider extends ChangeNotifier {
  ReferenceProvider(this._repo);

  final ReferenceRepository _repo;
  final _subs = <StreamSubscription<Object?>>[];

  List<ItemCategory> categories = const [];
  List<District> districts = const [];
  List<Neighborhood> neighborhoods = const [];
  List<DropOffPoint> dropOffPoints = const [];

  /// Dört akıştan biri henüz ilk veriyi vermediyse true.
  bool get loading => _started && _received.length < 4;
  bool busy = false;
  String? error;

  bool _started = false;
  final _received = <String>{};

  // ----------------------------------------------------------------- yaşam döngüsü

  void start() {
    if (_started) return;
    _started = true;
    error = null;
    _listen<ItemCategory>('categories', _repo.watchCategories(), (l) {
      categories = [...l]
        ..sort((a, b) {
          final c = a.order.compareTo(b.order);
          return c != 0 ? c : compareTr(a.name, b.name);
        });
    });
    _listen<District>('districts', _repo.watchDistricts(), (l) {
      districts = [...l]..sort((a, b) => compareTr(a.name, b.name));
    });
    _listen<Neighborhood>('neighborhoods', _repo.watchNeighborhoods(), (l) {
      neighborhoods = [...l]..sort((a, b) => compareTr(a.name, b.name));
    });
    _listen<DropOffPoint>('drop_off_points', _repo.watchDropOffPoints(), (l) {
      dropOffPoints = [...l]..sort((a, b) => compareTr(a.name, b.name));
    });
    // Build sırasında çağrılabildiği için burada bildirim yok; `loading` türetilir.
  }

  void _listen<T>(
    String key,
    Stream<List<T>> stream,
    void Function(List<T>) set,
  ) {
    _subs.add(
      stream.listen(
        (data) {
          set(data);
          _received.add(key);
          notifyListeners();
        },
        onError: (Object e) {
          error = dataErrorMessage(e);
          _received.add(key); // yükleniyor göstergesi sonsuza kadar kalmasın
          notifyListeners();
        },
      ),
    );
  }

  void stop() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _started = false;
    _received.clear();
    categories = const [];
    districts = const [];
    neighborhoods = const [];
    dropOffPoints = const [];
    error = null;
  }

  /// Hata sonrası "Yeniden dene".
  void restart() {
    stop();
    start();
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  // ------------------------------------------------------------------ türetilenler

  List<ItemCategory> get activeCategories =>
      categories.where((c) => c.isActive).toList();
  List<District> get activeDistricts =>
      districts.where((d) => d.isActive).toList();

  List<Neighborhood> neighborhoodsOf(
    String districtId, {
    bool onlyActive = true,
  }) => neighborhoods
      .where((n) => n.districtId == districtId && (!onlyActive || n.isActive))
      .toList();

  String districtName(String id) {
    for (final d in districts) {
      if (d.id == id) return d.name;
    }
    return '—';
  }

  /// Kategorinin ikon anahtarı (bulunamazsa null → varsayılan ikon).
  String? categoryIconKey(String id) {
    for (final c in categories) {
      if (c.id == id) return c.icon;
    }
    return null;
  }

  String neighborhoodName(String id) {
    for (final n in neighborhoods) {
      if (n.id == id) return n.name;
    }
    return '—';
  }

  String categoryName(String id) {
    for (final c in categories) {
      if (c.id == id) return c.name;
    }
    return '—';
  }

  // ------------------------------------------------------------------------ yazma

  Future<bool> _run(Future<void> Function() op, {String? duplicate}) async {
    if (busy) return false;
    if (duplicate != null) {
      error = duplicate;
      notifyListeners();
      return false;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      await op();
      return true;
    } catch (e) {
      error = dataErrorMessage(e);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  bool _taken<T>(
    Iterable<T> items,
    String name,
    String Function(T) nameOf,
    String Function(T) idOf,
    String selfId, {
    bool Function(T)? sameScope,
  }) {
    final key = nameKey(name);
    return items.any(
      (i) =>
          idOf(i) != selfId &&
          (sameScope?.call(i) ?? true) &&
          nameKey(nameOf(i)) == key,
    );
  }

  static const _dup = 'Bu ad zaten kayıtlı.';

  Future<bool> saveCategory(ItemCategory c) => _run(
    () => _repo.saveCategory(c),
    duplicate: _taken(categories, c.name, (x) => x.name, (x) => x.id, c.id)
        ? _dup
        : null,
  );

  Future<bool> saveDistrict(District d) => _run(
    () => _repo.saveDistrict(d),
    duplicate: _taken(districts, d.name, (x) => x.name, (x) => x.id, d.id)
        ? _dup
        : null,
  );

  Future<bool> saveNeighborhood(Neighborhood n) => _run(
    () => _repo.saveNeighborhood(n),
    duplicate:
        _taken(
          neighborhoods,
          n.name,
          (x) => x.name,
          (x) => x.id,
          n.id,
          sameScope: (x) => x.districtId == n.districtId,
        )
        ? _dup
        : null,
  );

  Future<bool> saveDropOffPoint(DropOffPoint p) => _run(
    () => _repo.saveDropOffPoint(p),
    duplicate:
        _taken(
          dropOffPoints,
          p.name,
          (x) => x.name,
          (x) => x.id,
          p.id,
          sameScope: (x) => x.districtId == p.districtId,
        )
        ? _dup
        : null,
  );

  /// Yazılan kayıt sayısı; hata olursa null (`error` dolar).
  Future<int?> seedDefaults() async {
    int? written;
    final ok = await _run(() async => written = await _repo.seedDefaults());
    return ok ? written : null;
  }

  void clearError() {
    if (error != null) {
      error = null;
      notifyListeners();
    }
  }
}
