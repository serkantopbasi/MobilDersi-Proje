import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/data_errors.dart';
import '../models/saved_search.dart';
import '../repositories/saved_search_repository.dart';

class SavedSearchProvider extends ChangeNotifier {
  SavedSearchProvider(this._repo);

  final SavedSearchRepository _repo;
  StreamSubscription<List<SavedSearch>>? _sub;
  String? _uid;

  List<SavedSearch> entries = const [];
  String? error;
  bool busy = false;

  String? get uid => _uid;

  void start(String uid) {
    if (_uid == uid) return;
    stop();
    _uid = uid;
    _sub = _repo
        .watch(uid)
        .listen(
          (data) {
            entries = data;
            notifyListeners();
          },
          onError: (Object e) {
            error = dataErrorMessage(e);
            notifyListeners();
          },
        );
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    _uid = null;
    entries = const [];
    error = null;
  }

  /// Ekler; sınır veya tekrar varsa açıklamasını döndürür.
  Future<String?> add(SavedSearch s) async {
    if (entries.any(s.sameFilter)) return 'Bu arama zaten kayıtlı.';
    if (entries.length >= maxSavedSearches) {
      return 'En çok $maxSavedSearches arama kaydedilebilir.';
    }
    return _save([...entries, s]);
  }

  Future<String?> remove(SavedSearch s) =>
      _save([...entries]..remove(s));

  Future<String?> _save(List<SavedSearch> next) async {
    final uid = _uid;
    if (uid == null || busy) return null;
    busy = true;
    notifyListeners();
    try {
      await _repo.save(uid, next);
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
