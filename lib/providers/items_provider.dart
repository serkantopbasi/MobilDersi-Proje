import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/data_errors.dart';
import '../core/item_validators.dart';
import '../core/keywords.dart';
import '../core/turkish.dart';
import '../models/app_settings.dart';
import '../models/item.dart';
import '../repositories/item_repository.dart';

/// İlan listeleri, filtre durumu ve ilan işlemleri.
/// Şartname: docs/prompts/items.md §5.
class ItemsProvider extends ChangeNotifier {
  ItemsProvider(
    this._repo, {
    DateTime Function()? now,
    AppSettings Function()? settings,
  }) : _now = now ?? DateTime.now,
       _settings = settings ?? AppSettings.new;

  final AppSettings Function() _settings;

  /// Yönetici ayarından gelen sınır ve süre.
  int get maxPending => _settings()[SettingKey.maxPendingItems];
  Duration get _validity =>
      Duration(days: _settings()[SettingKey.itemValidityDays]);

  /// Yayın listelerinin sunucu sayfa boyu (docs/modules/items.md "Sayfalama").
  static const pageSize = 20;

  final ItemRepository _repo;
  final DateTime Function() _now;
  final _subs = <StreamSubscription<Object?>>[];

  final _active = <ItemType, List<Item>>{};
  final _activeSubs = <ItemType, StreamSubscription<List<Item>>>{};
  final _limits = <ItemType, int>{};
  final _more = <ItemType>{};
  final _counts = <ItemType, int>{};

  /// Açık akışlar sınırsız mı; sınırsız verisi henüz gelmeyen türler.
  bool _full = false;
  final _awaitingFull = <ItemType>{};

  /// Yakınlık sıralaması açık (tüm ilanlar gerekir).
  bool nearby = false;
  List<Item> myItems = const [];
  List<Item> _pending = const [];
  List<Item> _underReview = const [];

  bool busy = false;
  String? error;

  String? _uid;
  bool _isStaff = false;
  bool _started = false;
  bool _guest = false;
  final _received = <String>{};

  // Filtre durumu (İlanlar ekranı)
  String query = '';
  String? categoryId;
  String? districtId;

  /// Olay tarihi aralığı (gün olarak, uçlar dahil); ikisi birlikte dolu ya da boş.
  DateTime? dateFrom;
  DateTime? dateTo;

  // ----------------------------------------------------------------- yaşam döngüsü

  bool get loading =>
      _started && _received.length < (_isStaff ? 5 : (_guest ? 2 : 3));

  /// Aynı parametrelerle tekrar çağrılırsa bir şey yapmaz; değişirse yeniden başlar.
  void start(String uid, {required bool isStaff}) {
    if (_started && _uid == uid && _isStaff == isStaff) return;
    if (_started) stop();
    _started = true;
    _uid = uid;
    _isStaff = isStaff;
    _listenActive();
    _listen('mine', _repo.watchMine(uid), (l) => myItems = l);
    if (isStaff) {
      _listen('review', _repo.watchUnderReview(), (l) => _underReview = l);
      _listen('pending', _repo.watchPending(), (l) {
        _pending = [...l]
          ..sort(
            (a, b) => (a.createdAt ?? DateTime(0)).compareTo(
              b.createdAt ?? DateTime(0),
            ),
          );
      });
    }
  }

  /// Misafir (oturumsuz): yalnız yayındaki ilanlar akar (docs/prompts/guest-access.md).
  void startGuest() {
    if (_started && _guest) return;
    if (_started) stop();
    _started = true;
    _guest = true;
    _listenActive();
  }

  void _listenActive() {
    for (final t in ItemType.values) {
      _listenType(t);
    }
  }

  /// Bir türün yayın akışını geçerli sınırla (yeniden) açar. Yeni veri gelene
  /// dek eldeki liste korunur.
  void _listenType(ItemType type) {
    _activeSubs.remove(type)?.cancel();
    final limit = _full ? null : (_limits[type] ?? pageSize);
    void done() {
      _received.add(type.name);
      _awaitingFull.remove(type);
    }

    _activeSubs[type] = _repo
        .watchActive(type, limit: limit)
        .listen(
          (data) {
            _active[type] = data;
            limit != null && data.length >= limit
                ? _more.add(type)
                : _more.remove(type);
            done();
            notifyListeners();
            if (limit != null) _refreshCount(type);
          },
          onError: (Object e) {
            error = dataErrorMessage(e);
            done();
            notifyListeners();
          },
        );
  }

  Future<void> _refreshCount(ItemType type) async {
    final uid = _uid;
    try {
      final n = await _repo.countActive(type);
      // Yanıt gelene dek oturum kapanmış veya değişmiş olabilir.
      if (!_started || _uid != uid) return;
      _counts[type] = n;
      notifyListeners();
    } catch (_) {
      // Sayım alınamazsa yüklü ilanlar sayılır.
    }
  }

  bool get _needsAll =>
      query.trim().isNotEmpty || activeFilterCount > 0 || nearby;

  void _syncScope() {
    if (!_started || _needsAll == _full) return;
    _full = _needsAll;
    _awaitingFull
      ..clear()
      ..addAll(_full ? ItemType.values : const []);
    _listenActive();
  }

  /// Arama/filtre için tüm ilanlar henüz gelmedi.
  bool get loadingAll => _awaitingFull.isNotEmpty;

  /// Sunucuda yüklenmemiş [type] ilanı olabilir.
  bool hasMore(ItemType type) => !_full && _more.contains(type);

  void loadMore(ItemType type) {
    if (!hasMore(type)) return;
    _limits[type] = (_limits[type] ?? pageSize) + pageSize;
    _listenType(type);
  }

  /// Sayfalamadan bağımsız tüm yayınlar (eşleşme önerisi).
  Future<List<Item>> allActive() async {
    try {
      return [
        for (final i in await _repo.fetchActive())
          if (!i.isExpired(_now())) i,
      ];
    } catch (_) {
      return activeItems;
    }
  }

  /// Yüklü listelerde olmayan ilan için tekil okuma.
  Stream<Item?> watchItem(String id) => _repo.watchItem(id);

  void setNearby(bool value) {
    nearby = value;
    _syncScope();
    notifyListeners();
  }

  void _listen(
    String key,
    Stream<List<Item>> s,
    void Function(List<Item>) set,
  ) {
    _subs.add(
      s.listen(
        (data) {
          set(data);
          _received.add(key);
          notifyListeners();
        },
        onError: (Object e) {
          error = dataErrorMessage(e);
          _received.add(key);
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
    for (final s in _activeSubs.values) {
      s.cancel();
    }
    _activeSubs.clear();
    _started = false;
    _guest = false;
    _uid = null;
    _isStaff = false;
    _received.clear();
    _active.clear();
    _limits.clear();
    _more.clear();
    _counts.clear();
    _awaitingFull.clear();
    _full = false;
    nearby = false;
    myItems = const [];
    _pending = const [];
    _underReview = const [];
    error = null;
    // Kullanıcı/oturum değişince önceki aramanın ve filtrelerin sızmaması için.
    query = '';
    categoryId = null;
    districtId = null;
    dateFrom = null;
    dateTo = null;
  }

  /// Hata sonrası "Yeniden dene".
  void restart() {
    // "Yeniden dene" kullanıcının arama/filtresini korur.
    final q = query, c = categoryId, d = districtId;
    final from = dateFrom, to = dateTo;
    final near = nearby;
    if (_guest) {
      stop();
      startGuest();
    } else {
      final uid = _uid;
      final staff = _isStaff;
      if (uid == null) return;
      stop();
      start(uid, isStaff: staff);
    }
    query = q;
    categoryId = c;
    districtId = d;
    dateFrom = from;
    dateTo = to;
    nearby = near;
    _syncScope();
    notifyListeners();
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  // ------------------------------------------------------------------ türetilenler

  /// Yayındaki ve süresi dolmamış ilanlar.
  List<Item> get activeItems => [
    for (final list in _active.values)
      for (final i in list)
        if (!i.isExpired(_now())) i,
  ];

  /// Yayındaki ilan sayısı (ana sayfa istatistiği).
  int get activeCount => countOf(ItemType.lost) + countOf(ItemType.found);

  /// Yayındaki [type] ilanlarının sayısı; sayfalıyken sunucu sayımı.
  int countOf(ItemType type) {
    final loaded = activeItems.where((i) => i.type == type).length;
    final server = _full ? null : _counts[type];
    return server == null || server < loaded ? loaded : server;
  }

  /// En yeni [n] yayındaki ilan (`createdAt` azalan; tarihi olmayan sona).
  List<Item> recent([int n = 3]) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    final list = [...activeItems]
      ..sort((a, b) => (b.createdAt ?? epoch).compareTo(a.createdAt ?? epoch));
    return list.take(n).toList();
  }

  /// Onay bekleyenler, en eski önce (yalnız moderatör/yönetici için dolu).
  List<Item> get pendingItems => _pending;

  int get myPendingCount =>
      myItems.where((i) => i.status == ItemStatus.pending).length;

  Item? byId(String id) {
    for (final list in [myItems, ..._active.values, _pending, _underReview]) {
      for (final i in list) {
        if (i.id == id) return i;
      }
    }
    return null;
  }

  int get activeFilterCount =>
      (categoryId != null ? 1 : 0) +
      (districtId != null ? 1 : 0) +
      (dateFrom != null ? 1 : 0);

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _inRange(Item i) {
    final from = dateFrom, to = dateTo;
    if (from == null || to == null) return true;
    final day = _day(i.eventDate);
    return !day.isBefore(from) && !day.isAfter(to);
  }

  /// Tür + kategori + ilçe + tarih aralığı + metin. Metindeki her sözcük bulunmalı (Türkçe duyarsız).
  List<Item> filtered(ItemType type) {
    final words = nameKey(query).split(' ').where((w) => w.isNotEmpty).toList();
    return [
      for (final i in activeItems)
        if (i.type == type &&
            (categoryId == null || i.categoryId == categoryId) &&
            (districtId == null || i.districtId == districtId) &&
            _inRange(i) &&
            _matches(i, words))
          i,
    ];
  }

  bool _matches(Item i, List<String> words) {
    if (words.isEmpty) return true;
    final hay = nameKey(
      '${i.title} ${i.description} ${i.categoryName} ${i.districtName}',
    );
    return words.every(hay.contains);
  }

  void setQuery(String v) {
    query = v;
    _syncScope();
    notifyListeners();
  }

  /// Verilmeyen filtre kaldırılır. Tarih için iki uç da gerekir.
  void setFilters({
    String? category,
    String? district,
    DateTime? from,
    DateTime? to,
  }) {
    categoryId = category;
    districtId = district;
    final ranged = from != null && to != null;
    dateFrom = ranged ? _day(from) : null;
    dateTo = ranged ? _day(to) : null;
    _syncScope();
    notifyListeners();
  }

  void clearFilters() {
    query = '';
    categoryId = null;
    districtId = null;
    dateFrom = null;
    dateTo = null;
    _syncScope();
    notifyListeners();
  }

  // ------------------------------------------------------------------------ yazma

  Future<bool> _run(Future<void> Function() op) async {
    if (busy) return false;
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

  bool _fail(String message) {
    error = message;
    notifyListeners();
    return false;
  }

  /// Taslağı istemci kurallarıyla denetler; sorun varsa Türkçe mesaj döner.
  String? _checkDraft(ItemDraft d) {
    if (d.categoryId.isEmpty) return 'Kategori seçin.';
    if (d.districtId.isEmpty) return 'İlçe seçin.';
    return validateItemTitle(d.title) ??
        validateItemDescription(d.description) ??
        validateLocationNote(d.currentLocationNote) ??
        validateEventDate(d.eventDate, _now());
  }

  /// Son başarılı `create`'in ilan kimliği (formun fotoğraf yazımı için).
  String? lastCreatedId;

  Future<bool> create(ItemDraft d, String uid) async {
    if (busy) return false;
    final problem = _checkDraft(d);
    if (problem != null) return _fail(problem);
    if (myPendingCount >= maxPending) {
      return _fail('En fazla $maxPending onay bekleyen ilanınız olabilir.');
    }
    lastCreatedId = null;
    return _run(() async {
      lastCreatedId = await _repo.create(
        d,
        uid,
        keywords: buildKeywords(d.title, d.description),
        expiresAt: _now().add(_validity),
      );
    });
  }

  Future<bool> update(String id, ItemDraft d) async {
    if (busy) return false;
    final problem = _checkDraft(d);
    if (problem != null) return _fail(problem);
    return _run(
      () => _repo.update(
        id,
        d,
        keywords: buildKeywords(d.title, d.description),
        expiresAt: _now().add(_validity),
      ),
    );
  }

  Future<bool> close(String id) => _run(() => _repo.close(id));
  Future<bool> delete(String id) => _run(() => _repo.delete(id));

  /// Süresi dolmuş yayını yeniden onaya gönderir (docs/modules/items.md).
  Future<bool> renew(Item item) async {
    if (busy) return false;
    if (item.status != ItemStatus.active || !item.isExpired(_now())) {
      return _fail('Yalnız süresi dolan ilan yeniden yayınlanabilir.');
    }
    if (myPendingCount >= maxPending) {
      return _fail('En fazla $maxPending onay bekleyen ilanınız olabilir.');
    }
    return _run(() => _repo.renew(item.id));
  }

  Future<bool> approve(String id, String reviewerUid) =>
      _run(() => _repo.approve(id, reviewerUid, _now().add(_validity)));

  Future<bool> reject(String id, String reviewerUid, String reason) async {
    if (busy) return false;
    final problem = validateRejectionReason(reason);
    if (problem != null) return _fail(problem);
    return _run(() => _repo.reject(id, reviewerUid, normalizeReason(reason)));
  }

  /// Yayındaki ilanı gerekçeyle kaldırır (moderatör/yönetici).
  Future<bool> remove(String id, String reviewerUid, String reason) async {
    if (busy) return false;
    final problem = validateRejectionReason(reason);
    if (problem != null) return _fail(problem);
    return _run(() => _repo.remove(id, reviewerUid, normalizeReason(reason)));
  }

  void clearError() {
    if (error != null) {
      error = null;
      notifyListeners();
    }
  }
}

/// Gerekçeyi kırpar ve boşlukları sadeleştirir.
String normalizeReason(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');
