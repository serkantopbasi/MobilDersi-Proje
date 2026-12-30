import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/data_errors.dart';
import '../models/app_user.dart';
import '../repositories/admin_user_repository.dart';

/// Kullanıcılar ekranının durumu: liste, arama, süzgeç ve yönetici işlemleri.
class AdminUsersProvider extends ChangeNotifier {
  AdminUsersProvider(this._repo) {
    _listen();
  }

  final AdminUserRepository _repo;
  StreamSubscription<List<AppUser>>? _sub;
  List<AppUser> _all = const [];

  bool loading = true;
  String? error;
  String query = '';
  UserRole? role;
  bool blockedOnly = false;

  /// İşlemi süren kullanıcının kimliği (çift dokunmayı önler).
  String? busyUid;

  void _listen() {
    _sub = _repo.watchUsers().listen(
      (users) {
        _all = [
          ...users,
        ]..sort((a, b) => _fold(a.displayName).compareTo(_fold(b.displayName)));
        loading = false;
        error = null;
        notifyListeners();
      },
      onError: (_) {
        loading = false;
        error = 'Kullanıcılar yüklenemedi.';
        notifyListeners();
      },
    );
  }

  void retry() {
    _sub?.cancel();
    loading = true;
    error = null;
    notifyListeners();
    _listen();
  }

  /// Türkçe büyük/küçük harf: İ→i, I→ı.
  static String _fold(String s) =>
      s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

  List<AppUser> get visible {
    final q = _fold(query.trim());
    return [
      for (final u in _all)
        if ((role == null || u.role == role) &&
            (!blockedOnly || u.isBlocked) &&
            (q.isEmpty ||
                _fold(u.displayName).contains(q) ||
                u.email.toLowerCase().contains(query.trim().toLowerCase())))
          u,
    ];
  }

  void search(String value) {
    query = value;
    notifyListeners();
  }

  void filter({UserRole? role, bool blockedOnly = false}) {
    this.role = role;
    this.blockedOnly = blockedOnly;
    notifyListeners();
  }

  /// Başarıda null, aksi halde kullanıcıya gösterilecek ileti.
  Future<String?> setRole(AppUser? actor, AppUser target, UserRole role) =>
      _run(actor, target, () => _repo.setRole(actor!, target, role));

  Future<String?> setBlocked(AppUser? actor, AppUser target, bool blocked) =>
      _run(actor, target, () => _repo.setBlocked(actor!, target, blocked));

  Future<String?> _run(
    AppUser? actor,
    AppUser target,
    Future<void> Function() action,
  ) async {
    if (actor == null || actor.role != UserRole.admin || actor.isBlocked) {
      return 'Bu işlem için yetkiniz yok.';
    }
    if (actor.uid == target.uid) return 'Kendi hesabını değiştiremezsin.';
    if (busyUid != null) return 'Önceki işlem sürüyor.';
    busyUid = target.uid;
    notifyListeners();
    try {
      await action();
      return null;
    } catch (e) {
      return isOffline(e)
          ? offlineText
          : 'İşlem tamamlanamadı. Tekrar deneyin.';
    } finally {
      busyUid = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
