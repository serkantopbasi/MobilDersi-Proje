import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../core/data_errors.dart';
import '../core/geo.dart';
import '../models/claim_models.dart';
import '../models/live_location.dart';
import '../repositories/live_location_repository.dart';
import '../services/location_service.dart';

/// Teslimde süreli canlı konum paylaşımı (docs/prompts/location.md §7).
/// Yalnız ön planda çalışır; ekran kapanınca/arka plana gidince durur.
class LiveShareProvider extends ChangeNotifier {
  LiveShareProvider(this._repo, this._service, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final LiveLocationRepository _repo;
  final LocationService _service;
  final DateTime Function() _now;

  String? _handoverId;
  String? _myUid;
  StreamSubscription<LiveLocation?>? _peerSub;
  StreamSubscription<GeoFix>? _watchSub;
  Timer? _expiryTimer;
  DateTime _lastPush = DateTime.fromMillisecondsSinceEpoch(0);

  LiveLocation? peer;
  bool sharing = false;
  bool busy = false;
  DateTime? myExpiresAt;

  /// Paylaşım sırasında alınan son kendi konumum (karşı tarafa mesafe için).
  GeoFix? myFix;
  String? error;

  /// Ekran açılınca çağrılır: karşı tarafın konumunu dinlemeye başlar.
  void bind(String handoverId, String myUid, String peerUid) {
    if (_handoverId == handoverId && _myUid == myUid) return;
    unbind();
    _handoverId = handoverId;
    _myUid = myUid;
    // Önceki oturumdan kalan kendi belgem (uygulama kapandı/bağlantı koptu).
    unawaited(_repo.purge(handoverId, myUid));
    _listenPeer(handoverId, peerUid);
  }

  /// Süresi dolmuş artık belge okunamaz; bir kez silinip yeniden dinlenir.
  void _listenPeer(String handoverId, String peerUid, {bool retry = true}) {
    _peerSub = _repo.watchPeer(handoverId, peerUid).listen((l) {
      peer = l;
      notifyListeners();
    }, onError: (Object e) async {
      if (retry && e is FirebaseException && e.code == 'permission-denied') {
        await _peerSub?.cancel();
        await _repo.purge(handoverId, peerUid);
        if (_handoverId == handoverId) {
          _listenPeer(handoverId, peerUid, retry: false);
        }
        return;
      }
      error = dataErrorMessage(e);
      notifyListeners();
    });
  }

  /// Ekran kapanınca: dinlemeyi ve varsa paylaşımı durdurur.
  void unbind() {
    final id = _handoverId, uid = _myUid;
    _peerSub?.cancel();
    _peerSub = null;
    _cancelWatch();
    if (sharing && id != null && uid != null) {
      // Ağaç kapanırken beklemeden dene; hata kullanıcıya gösterilemez.
      unawaited(_repo.stop(id, uid).catchError((Object _) {}));
    }
    sharing = false;
    myExpiresAt = null;
    myFix = null;
    peer = null;
    error = null;
    _handoverId = null;
    _myUid = null;
  }

  void _cancelWatch() {
    _watchSub?.cancel();
    _watchSub = null;
    _expiryTimer?.cancel();
    _expiryTimer = null;
  }

  /// Karşı tarafın konumu gösterilebilir mi (var ve süresi dolmamış).
  bool peerVisible() => peer != null && !peer!.isExpired(_now());

  /// Paylaşım için kalan dakika (yukarı yuvarlanır).
  int? get remainingMinutes {
    final e = myExpiresAt;
    if (e == null) return null;
    final s = e.difference(_now()).inSeconds;
    return s <= 0 ? 0 : (s / 60).ceil();
  }

  Future<bool> startSharing(Handover h) async {
    if (busy || sharing) return false;
    final uid = _myUid;
    if (uid == null || !h.isParticipant(uid)) {
      return _fail('Bu işlem için yetkiniz yok.');
    }
    if (h.status != HandoverStatus.scheduled) {
      return _fail('Paylaşım başlatılamadı; teslim planlı olmalı.');
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      final r = await _service.current();
      if (!r.ok) {
        error = _failureText(r.failure);
        return false;
      }
      final expires = _now().add(const Duration(
          seconds: liveShareMinutes * 60 - liveExpirySafetySeconds));
      await _repo.start(h.id, uid, r.fix!, expires);
      sharing = true;
      myExpiresAt = expires;
      myFix = r.fix;
      _lastPush = _now();
      _watchSub = _service.watch().listen(
        (fix) => _onFix(h.id, uid, fix),
        onError: (Object _) {
          error = 'Konum akışı kesildi.';
          unawaited(stopSharing());
        },
      );
      _expiryTimer = Timer(expires.difference(_now()), () => stopSharing());
      return true;
    } catch (e) {
      error = dataErrorMessage(e);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _onFix(String hid, String uid, GeoFix fix) async {
    final now = _now();
    final exp = myExpiresAt;
    if (!sharing) return;
    myFix = fix;
    if (exp != null && !now.isBefore(exp)) {
      await stopSharing();
      return;
    }
    // En çok 10 sn'de bir yaz (yazma maliyeti ve kural/sınır koruması).
    if (now.difference(_lastPush).inSeconds < liveWriteIntervalSeconds) return;
    _lastPush = now;
    try {
      await _repo.push(hid, uid, fix);
    } catch (e) {
      error = dataErrorMessage(e);
      notifyListeners();
    }
  }

  /// Paylaşımı durdurur ve belgeyi siler.
  Future<void> stopSharing() async {
    final id = _handoverId, uid = _myUid;
    _cancelWatch();
    final was = sharing;
    sharing = false;
    myExpiresAt = null;
    notifyListeners();
    if (was && id != null && uid != null) {
      try {
        await _repo.stop(id, uid);
      } catch (e) {
        error = dataErrorMessage(e);
        notifyListeners();
      }
    }
  }

  bool _fail(String m) {
    error = m;
    notifyListeners();
    return false;
  }

  String _failureText(LocationFailure? f) => switch (f) {
        LocationFailure.serviceDisabled =>
          'Konum servisi kapalı. Cihaz ayarlarından açın.',
        LocationFailure.denied => 'Konum izni verilmedi.',
        LocationFailure.deniedForever =>
          'Konum izni kapalı. Ayarlardan izin verin.',
        LocationFailure.timeout => 'Konum alınamadı. Açık alanda tekrar deneyin.',
        _ => 'Konum alınamadı.',
      };

  void clearError() {
    if (error != null) {
      error = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    unbind();
    super.dispose();
  }
}
