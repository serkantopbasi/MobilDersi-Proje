import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/data_errors.dart';
import '../repositories/favorite_repository.dart';

/// Oturum sahibinin favorileri (US-16).
class FavoritesProvider extends ChangeNotifier {
  FavoritesProvider(this._repo);

  final FavoriteRepository _repo;
  StreamSubscription<List<String>>? _sub;
  String? _uid;

  List<String> ids = const [];
  bool loading = false;
  bool busy = false;
  String? error;

  bool contains(String itemId) => ids.contains(itemId);

  /// Aynı kullanıcıyla tekrar çağrılırsa bir şey yapmaz.
  void start(String uid) {
    if (_uid == uid) return;
    stop();
    _uid = uid;
    loading = true;
    _listen();
  }

  void _listen() {
    _sub = _repo
        .watch(_uid!)
        .listen(
          (data) {
            ids = data;
            loading = false;
            error = null;
            notifyListeners();
          },
          onError: (Object e) {
            loading = false;
            error = dataErrorMessage(e);
            notifyListeners();
          },
        );
  }

  void retry() {
    if (_uid == null) return;
    _sub?.cancel();
    loading = true;
    error = null;
    notifyListeners();
    _listen();
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    _uid = null;
    ids = const [];
    loading = false;
    error = null;
  }

  /// Ekler veya çıkarır; hata varsa Türkçe iletisini döndürür.
  Future<String?> toggle(String itemId) async {
    final uid = _uid;
    if (uid == null || busy) return null;
    busy = true;
    notifyListeners();
    try {
      await (contains(itemId)
          ? _repo.remove(uid, itemId)
          : _repo.add(uid, itemId));
      return null;
    } catch (e) {
      return dataErrorMessage(e);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
