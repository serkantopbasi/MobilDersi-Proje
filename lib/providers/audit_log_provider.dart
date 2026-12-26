import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../models/audit_log.dart';
import '../repositories/admin_user_repository.dart';
import '../repositories/audit_log_repository.dart';

/// Tarih süzgeci.
enum LogPeriod {
  all('Tüm zamanlar'),
  today('Bugün'),
  week('Son 7 gün');

  const LogPeriod(this.label);
  final String label;
}

/// İşlem günlüğü ekranının durumu (docs/modules/admin.md §4).
class AuditLogProvider extends ChangeNotifier {
  AuditLogProvider(this._logs, this._users, {DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _listen();
  }

  final AuditLogRepository _logs;
  final AdminUserRepository _users;
  final DateTime Function() _now;
  StreamSubscription<List<AuditLog>>? _logSub;
  StreamSubscription<List<AppUser>>? _userSub;
  List<AuditLog> _all = const [];
  Map<String, String> _names = const {};

  bool loading = true;
  String? error;
  String? action;
  LogPeriod period = LogPeriod.all;
  String query = '';

  void _listen() {
    _logSub = _logs.watchRecent().listen(
      (logs) {
        _all = logs;
        loading = false;
        error = null;
        notifyListeners();
      },
      onError: (_) {
        loading = false;
        error = 'İşlem günlüğü yüklenemedi.';
        notifyListeners();
      },
    );
    // Adlar alınamazsa kayıtlar yine gösterilir.
    _userSub = _users.watchUsers().listen((users) {
      _names = {for (final u in users) u.uid: u.displayName};
      notifyListeners();
    }, onError: (_) {});
  }

  void retry() {
    _logSub?.cancel();
    _userSub?.cancel();
    loading = true;
    error = null;
    notifyListeners();
    _listen();
  }

  String nameOf(String uid) {
    final name = _names[uid];
    return name == null || name.isEmpty ? 'Bilinmeyen kullanıcı' : name;
  }

  static String _fold(String s) =>
      s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

  bool _inPeriod(DateTime? at) {
    if (period == LogPeriod.all) return true;
    final now = _now();
    // Zamanı henüz yazılmamış kayıt yeni yazılmıştır.
    final time = at ?? now;
    final today = DateTime(now.year, now.month, now.day);
    final from = period == LogPeriod.today
        ? today
        : DateTime(now.year, now.month, now.day - 6);
    return !time.isBefore(from);
  }

  List<AuditLog> get visible {
    final q = _fold(query.trim());
    return [
      for (final l in _all)
        if ((action == null || l.action == action) &&
            _inPeriod(l.createdAt) &&
            (q.isEmpty ||
                _fold(nameOf(l.actorId)).contains(q) ||
                _fold(nameOf(l.targetId)).contains(q) ||
                _fold(l.title ?? '').contains(q)))
          l,
    ];
  }

  void search(String value) {
    query = value;
    notifyListeners();
  }

  void setAction(String? value) {
    action = value;
    notifyListeners();
  }

  void setPeriod(LogPeriod value) {
    period = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _logSub?.cancel();
    _userSub?.cancel();
    super.dispose();
  }
}
