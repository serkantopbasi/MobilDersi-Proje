import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/data_errors.dart';
import '../models/app_settings.dart';
import '../models/app_user.dart';
import '../repositories/settings_repository.dart';

/// Uygulama ayarları. Akış yokken/okunamazken varsayılanlar geçerlidir.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._repo);

  final SettingsRepository _repo;
  StreamSubscription<AppSettings>? _sub;

  AppSettings value = const AppSettings();

  /// Sunucudan ilk değer geldi mi (form bundan önce kaydetmesin).
  bool loaded = false;
  String? error;
  bool busy = false;

  void start() {
    if (_sub != null) return;
    _sub = _repo.watch().listen(
      (s) {
        value = s;
        loaded = true;
        error = null;
        notifyListeners();
      },
      onError: (_) {
        error = 'Ayarlar yüklenemedi.';
        _sub?.cancel();
        _sub = null;
        notifyListeners();
      },
    );
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    value = const AppSettings();
    loaded = false;
    error = null;
  }

  void retry() {
    stop();
    notifyListeners();
    start();
  }

  /// Başarıda null, aksi halde kullanıcıya gösterilecek ileti.
  Future<String?> save(AppUser? actor, AppSettings next) async {
    if (actor == null || actor.role != UserRole.admin || actor.isBlocked) {
      return 'Bu işlem için yetkiniz yok.';
    }
    if (!loaded) return 'Ayarlar henüz yüklenmedi.';
    if (SettingKey.values.every((k) => value[k] == next[k])) {
      return 'Değişiklik yok.';
    }
    if (busy) return 'Önceki işlem sürüyor.';
    busy = true;
    notifyListeners();
    try {
      await _repo.save(actor, value, next);
      return null;
    } catch (e) {
      return isOffline(e)
          ? offlineText
          : 'Ayarlar kaydedilemedi. Tekrar deneyin.';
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
