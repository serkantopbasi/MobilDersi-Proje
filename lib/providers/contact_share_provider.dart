import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/data_errors.dart';
import '../repositories/contact_repository.dart';

/// Bir teslimdeki telefon paylaşımı (docs/modules/profile-settings.md §4).
class ContactShareProvider extends ChangeNotifier {
  ContactShareProvider(
    this._repo, {
    required this.handoverId,
    required this.uid,
    required String peerUid,
  }) {
    _subs.add(
      _repo
          .watch(handoverId, uid)
          .listen(
            (v) {
              mine = v;
              _notify();
            },
            onError: (Object e) {
              error = dataErrorMessage(e);
              _notify();
            },
          ),
    );
    // Karşı taraf izni kapattıysa kural okumayı reddeder: "paylaşmıyor" sayılır.
    _subs.add(
      _repo
          .watch(handoverId, peerUid)
          .listen(
            (v) {
              peer = v;
              _notify();
            },
            onError: (Object _) {
              peer = null;
              _notify();
            },
          ),
    );
  }

  final ContactRepository _repo;
  final String handoverId;
  final String uid;
  final _subs = <StreamSubscription<String?>>[];
  bool _disposed = false;

  String? mine;
  String? peer;
  String? error;
  bool busy = false;

  Future<void> share(String phone) =>
      _run(() => _repo.share(handoverId, uid, phone));

  Future<void> stop() => _run(() => _repo.stop(handoverId, uid));

  Future<void> _run(Future<void> Function() op) async {
    if (busy) return;
    busy = true;
    error = null;
    _notify();
    try {
      await op();
    } catch (e) {
      error = dataErrorMessage(e);
    }
    busy = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}
