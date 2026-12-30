import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/data_errors.dart';
import '../core/role_access.dart';
import '../models/app_user.dart';
import '../repositories/role_permissions_repository.dart';

/// Merkezi menü görünürlüğü (docs/modules/admin.md §6).
/// Akış yokken/okunamazken koddaki varsayılan (her şey görünür) geçerlidir.
class RolePermissionsProvider extends ChangeNotifier {
  RolePermissionsProvider(this._repo);

  final RolePermissionsRepository _repo;
  StreamSubscription<Map<UserRole, Set<String>>>? _sub;
  Map<UserRole, Set<String>> _screens = const {};

  bool loaded = false;
  String? error;
  bool busy = false;

  void start() {
    if (_sub != null) return;
    _sub = _repo.watch().listen(
      (value) {
        _screens = value;
        loaded = true;
        error = null;
        notifyListeners();
      },
      onError: (_) {
        error = 'Rol ayarları yüklenemedi.';
        _sub?.cancel();
        _sub = null;
        notifyListeners();
      },
    );
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    _screens = const {};
    loaded = false;
    error = null;
  }

  void retry() {
    stop();
    notifyListeners();
    start();
  }

  bool isVisible(UserRole role, AppTab tab) =>
      !optionalTabs.contains(tab) ||
      (_screens[role]?.contains(tab.name) ?? true);

  Set<String> _visibleScreens(UserRole role) => {
    for (final d in const StaticRoleAccess().tabsFor(role))
      if (isVisible(role, d.id)) d.id.name,
  };

  /// Başarıda null, aksi halde kullanıcıya gösterilecek ileti.
  Future<String?> setVisible(
    AppUser? actor,
    UserRole role,
    AppTab tab,
    bool visible,
  ) async {
    if (actor == null || actor.role != UserRole.admin || actor.isBlocked) {
      return 'Bu işlem için yetkiniz yok.';
    }
    if (!optionalTabs.contains(tab)) return 'Bu menü kapatılamaz.';
    if (!loaded) return 'Rol ayarları henüz yüklenmedi.';
    if (busy) return 'Önceki işlem sürüyor.';
    busy = true;
    notifyListeners();
    try {
      final before = _visibleScreens(role);
      final after = {...before};
      visible ? after.add(tab.name) : after.remove(tab.name);
      await _repo.save(actor, role, before, after);
      return null;
    } catch (e) {
      return isOffline(e) ? offlineText : 'Kaydedilemedi. Tekrar deneyin.';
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
