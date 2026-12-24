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

  final ItemRepository _repo;
  final DateTime Function() _now;
  final _subs = <StreamSubscription<Object?>>[];

  List<Item> _active = const [];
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

  // ----------------------------------------------------------------- yaşam döngüsü

  bool get loading =>
      _started && _received.length < (_isStaff ? 4 : (_guest ? 1 : 2));

  /// Aynı parametrelerle tekrar çağrılırsa bir şey yapmaz; değişirse yeniden başlar.
  void start(String uid, {required bool isStaff}) {
    if (_started && _uid == uid && _isStaff == isStaff) return;
    if (_started) stop();
    _started = true;
    _uid = uid;
    _isStaff = isStaff;
    _listen('active', _repo.watchActive(), (l) => _active = l);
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
    _listen('active', _repo.watchActive(), (l) => _active = l);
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
    _started = false;
    _guest = false;
    _uid = null;
    _isStaff = false;
    _received.clear();
    _active = const [];
    myItems = const [];
    _pending = const [];
    _underReview = const [];
    error = null;
    // Kullanıcı/oturum değişince önceki aramanın ve filtrelerin sızmaması için.
    query = '';
    categoryId = null;
    districtId = null;
  }

  /// Hata sonrası "Yeniden dene".
  void restart() {
    // "Yeniden dene" kullanıcının arama/filtresini korur.
    final q = query, c = categoryId, d = districtId;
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
    notifyListeners();
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  // ------------------------------------------------------------------ türetilenler

  /// Yayındaki ve süresi dolmamış ilanlar.
  List<Item> get activeItems =>
      _active.where((i) => !i.isExpired(_now())).toList();

  /// Yayındaki ilan sayısı (ana sayfa istatistiği).
  int get activeCount => activeItems.length;

  /// Yayındaki ilanlardan [type] türünde olanların sayısı.
  int countOf(ItemType type) => activeItems.where((i) => i.type == type).length;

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
    for (final list in [myItems, _active, _pending, _underReview]) {
      for (final i in list) {
        if (i.id == id) return i;
      }
    }
    return null;
  }

  int get activeFilterCount =>
      (categoryId != null ? 1 : 0) + (districtId != null ? 1 : 0);

  /// Tür + kategori + ilçe + metin. Metindeki her sözcük bulunmalı (Türkçe duyarsız).
  List<Item> filtered(ItemType type) {
    final words = nameKey(query).split(' ').where((w) => w.isNotEmpty).toList();
    return [
      for (final i in activeItems)
        if (i.type == type &&
            (categoryId == null || i.categoryId == categoryId) &&
            (districtId == null || i.districtId == districtId) &&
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
    notifyListeners();
  }

  void setFilters({String? category, String? district}) {
    categoryId = category;
    districtId = district;
    notifyListeners();
  }

  void clearFilters() {
    query = '';
    categoryId = null;
    districtId = null;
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
      return _fail(
        'En fazla $maxPending onay bekleyen ilanınız olabilir.',
      );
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

  Future<bool> approve(String id, String reviewerUid) => _run(
    () => _repo.approve(
      id,
      reviewerUid,
      _now().add(_validity),
    ),
  );

  Future<bool> reject(String id, String reviewerUid, String reason) async {
    if (busy) return false;
    final problem = validateRejectionReason(reason);
    if (problem != null) return _fail(problem);
    return _run(() => _repo.reject(id, reviewerUid, normalizeReason(reason)));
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
