import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/data_errors.dart';
import '../models/app_notification.dart';
import '../repositories/notification_repository.dart';

/// Hangi bildirimlerin okunduğunu tutar.
class NotificationsProvider extends ChangeNotifier {
  NotificationsProvider(this._repo);

  /// Kurallardaki üst sınır.
  static const maxReadIds = 500;

  final NotificationRepository _repo;
  StreamSubscription<Set<String>>? _sub;
  String? _uid;
  Set<String> _read = const {};

  /// Okundu bilgisi gelmeden hiçbir şey "yeni" sayılmaz.
  bool loaded = false;
  String? error;

  String? get uid => _uid;

  bool isUnread(AppNotification n) => loaded && !_read.contains(n.id);

  int unreadCount(List<AppNotification> list) => list.where(isUnread).length;

  void start(String uid) {
    if (_sub != null && _uid == uid) return;
    stop();
    _uid = uid;
    _sub = _repo
        .watchRead(uid)
        .listen(
          (ids) {
            _read = ids;
            loaded = true;
            error = null;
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
    _read = const {};
    loaded = false;
    error = null;
  }

  /// [ids] okundu sayılır; artık listede olmayan eski kimlikler atılır.
  Future<void> markRead(
    Iterable<String> ids,
    List<AppNotification> current,
  ) async {
    final uid = _uid;
    if (uid == null || !loaded) return;
    final wanted = {..._read, ...ids};
    final next = [
      for (final n in current)
        if (wanted.contains(n.id)) n.id,
    ].take(maxReadIds).toList();
    final before = _read;
    _read = next.toSet();
    notifyListeners();
    try {
      await _repo.saveRead(uid, next);
    } catch (e) {
      _read = before;
      error = dataErrorMessage(e);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
