import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/claim_validators.dart';
import '../core/data_errors.dart';
import '../core/match_scoring.dart';
import '../models/app_settings.dart';
import '../models/claim_models.dart';
import '../models/item.dart';
import '../models/reference_models.dart';
import '../repositories/claim_repository.dart';
import '../repositories/handover_repository.dart';
import '../repositories/match_repository.dart';
import '../core/validators.dart';

/// Talep, eşleşme ve teslim durumu ile işlemleri.
/// Şartname: docs/prompts/claims-handover.md §5.
class ClaimsProvider extends ChangeNotifier {
  ClaimsProvider(
    this._claims,
    this._matches,
    this._handovers, {
    DateTime Function()? now,
    AppSettings Function()? settings,
  }) : _now = now ?? DateTime.now,
       _settings = settings ?? AppSettings.new;

  final AppSettings Function() _settings;

  final ClaimRepository _claims;
  final MatchRepository _matches;
  final HandoverRepository _handovers;
  final DateTime Function() _now;
  final _subs = <StreamSubscription<Object?>>[];

  List<Claim> myClaims = const [];
  List<Claim> incomingClaims = const [];
  List<Claim> _pendingClaims = const [];
  List<ItemMatch> myMatches = const [];
  List<ItemMatch> _suggested = const [];
  List<Handover> myHandovers = const [];
  List<Handover> _open = const [];

  bool busy = false;
  String? error;

  String? _uid;
  bool _isStaff = false;
  bool _started = false;
  final _received = <String>{};

  // ----------------------------------------------------------------- yaşam döngüsü

  bool get loading => _started && _received.length < (_isStaff ? 7 : 4);

  /// Aynı parametrelerle tekrar çağrılırsa bir şey yapmaz; değişirse yeniden başlar.
  void start(String uid, {required bool isStaff}) {
    if (_started && _uid == uid && _isStaff == isStaff) return;
    if (_started) stop();
    _started = true;
    _uid = uid;
    _isStaff = isStaff;
    _listen('myClaims', _claims.watchMine(uid), (l) => myClaims = l);
    _listen('incoming', _claims.watchIncoming(uid), (l) => incomingClaims = l);
    _listen('myMatches', _matches.watchForOwner(uid), (l) => myMatches = l);
    _listen('myHandovers', _handovers.watchMine(uid), (l) => myHandovers = l);
    if (isStaff) {
      _listen('pendingClaims', _claims.watchPendingAll(), (l) {
        _pendingClaims = [...l]
          ..sort(
            (a, b) => (a.createdAt ?? DateTime(0)).compareTo(
              b.createdAt ?? DateTime(0),
            ),
          );
      });
      _listen('suggested', _matches.watchSuggested(), (l) {
        _suggested = [...l]..sort((a, b) => b.score.compareTo(a.score));
      });
      _listen('open', _handovers.watchOpen(), (l) => _open = l);
    }
  }

  void _listen<T>(String key, Stream<List<T>> s, void Function(List<T>) set) {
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
    _uid = null;
    _isStaff = false;
    _received.clear();
    myClaims = const [];
    incomingClaims = const [];
    _pendingClaims = const [];
    myMatches = const [];
    _suggested = const [];
    myHandovers = const [];
    _open = const [];
    error = null;
  }

  /// Hata sonrası "Yeniden dene".
  void restart() {
    final uid = _uid;
    final staff = _isStaff;
    if (uid == null) return;
    stop();
    start(uid, isStaff: staff);
    notifyListeners();
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  // ------------------------------------------------------------------ türetilenler

  /// Onay bekleyen talepler, en eski önce (yalnız moderatör/yönetici için dolu).
  List<Claim> get pendingClaims => _pendingClaims;

  /// Moderatör eşleşme kuyruğu, puanı yüksek önce.
  List<ItemMatch> get suggestedMatches => _suggested;

  /// Moderatör teslim kuyruğu (planlanıyor/planlandı), en eski önce.
  List<Handover> get openHandovers => _open;

  /// Kullanıcıya gösterilecek eşleşmeler (yoksayılanlar gizli).
  List<ItemMatch> get visibleMyMatches =>
      myMatches.where((m) => m.status != MatchStatus.dismissed).toList();

  int get pendingIncomingCount =>
      incomingClaims.where((c) => c.status == ClaimStatus.pending).length;

  /// Bu kullanıcının verilen ilana açtığı talep (varsa).
  Claim? myClaimFor(String itemId) {
    for (final c in myClaims) {
      if (c.itemId == itemId) return c;
    }
    return null;
  }

  Handover? handoverById(String id) {
    for (final list in [myHandovers, _open]) {
      for (final h in list) {
        if (h.id == id) return h;
      }
    }
    return null;
  }

  /// Bir talebe ait teslim (kimlik aynıdır).
  Handover? handoverForClaim(String claimId) => handoverById(claimId);

  // ------------------------------------------------------------------------ yazma

  Future<bool> _run(
    Future<void> Function() op, {
    String? onPermissionDenied,
  }) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await op();
      return true;
    } catch (e) {
      error = dataErrorMessage(e);
      if (onPermissionDenied != null && _isPermissionDenied(e)) {
        error = onPermissionDenied;
      }
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  bool _isPermissionDenied(Object e) =>
      e is FirebaseException && e.code == 'permission-denied';

  bool _fail(String message) {
    error = message;
    notifyListeners();
    return false;
  }

  void clearError() {
    if (error != null) {
      error = null;
      notifyListeners();
    }
  }

  /// "Bu benim": ilan `found` ve `active`, sahibi başkası, ikinci talep yok, kanıt geçerli.
  Future<bool> createClaim(
    Item item,
    String evidence, {
    required String claimantName,
  }) async {
    if (busy) return false;
    final uid = _uid;
    if (uid == null) return _fail('Bu işlem için yetkiniz yok.');
    if (item.type != ItemType.found ||
        item.status != ItemStatus.active ||
        item.isExpired(_now())) {
      return _fail('Bu ilan artık talep almıyor.');
    }
    if (item.createdBy == uid) {
      return _fail('Kendi ilanınıza talepte bulunamazsınız.');
    }
    if (myClaimFor(item.id) != null) {
      return _fail('Bu ilana zaten talepte bulundunuz.');
    }
    final problem = validateEvidence(evidence);
    if (problem != null) return _fail(problem);
    final name = normalizeName(claimantName);
    return _run(
      () => _claims.create(
        ClaimDraft(itemId: item.id, evidence: normalizeName(evidence)),
        item,
        uid,
        name.isEmpty ? 'Kullanıcı' : name,
      ),
      onPermissionDenied:
          'Bu ilana zaten talepte bulundunuz veya ilan artık talep almıyor.',
    );
  }

  Future<bool> withdrawClaim(Claim c) {
    if (c.status != ClaimStatus.pending) {
      return Future.value(_fail('Yalnız bekleyen talep geri çekilebilir.'));
    }
    return _run(() => _claims.withdraw(c.id));
  }

  Future<bool> setFinderNote(Claim c, String note) async {
    if (busy) return false;
    final problem = validateFinderNote(note);
    if (problem != null) return _fail(problem);
    return _run(() => _claims.setFinderNote(c.id, normalizeName(note)));
  }

  Future<bool> approveClaim(Claim c, {String? note}) async {
    if (busy) return false;
    final uid = _uid;
    if (uid == null || !_isStaff) return _fail('Bu işlem için yetkiniz yok.');
    if (c.status != ClaimStatus.pending) {
      return _fail('Bu talep zaten karara bağlanmış.');
    }
    final trimmed = normalizeName(note ?? '');
    if (trimmed.isNotEmpty) {
      final problem = validateDecisionNote(trimmed);
      if (problem != null) return _fail(problem);
    }
    return _run(
      () => _claims.approve(c, uid, trimmed.isEmpty ? null : trimmed),
      onPermissionDenied:
          'İlan başka bir talebe verilmiş olabilir; listeyi yenileyin.',
    );
  }

  Future<bool> rejectClaim(Claim c, String note) async {
    if (busy) return false;
    final uid = _uid;
    if (uid == null || !_isStaff) return _fail('Bu işlem için yetkiniz yok.');
    final problem = validateDecisionNote(note);
    if (problem != null) return _fail(problem);
    return _run(() => _claims.reject(c.id, uid, normalizeName(note)));
  }

  Future<bool> savePlan(
    Handover h, {
    required HandoverMethod method,
    DropOffPoint? point,
    required DateTime? when,
  }) async {
    if (busy) return false;
    final uid = _uid;
    if (uid == null || !h.isParticipant(uid)) {
      return _fail('Bu işlem için yetkiniz yok.');
    }
    if (h.status != HandoverStatus.planning &&
        h.status != HandoverStatus.scheduled) {
      return _fail('Bu teslimin planı artık değiştirilemez.');
    }
    if (method == HandoverMethod.dropOff &&
        (point == null || !point.isActive)) {
      return _fail('Aktif bir teslim noktası seçin.');
    }
    final problem = validateHandoverTime(when, _now());
    if (problem != null) return _fail(problem);
    return _run(
      () => _handovers.savePlan(
        h.id,
        method: method,
        dropOffPointId: method == HandoverMethod.dropOff ? point!.id : null,
        dropOffPointName: method == HandoverMethod.dropOff ? point!.name : null,
        scheduledAt: when!,
      ),
    );
  }

  /// Kullanıcı yalnız **kendi** tarafının onayını verebilir.
  /// Eşyanın sahibine gösterilecek teslim kodu; alınamazsa `null`.
  Future<String?> receiptCode(Handover h) async {
    if (_uid != h.ownerId) return null;
    try {
      return await _handovers.receiptCode(h.id);
    } catch (e) {
      error = dataErrorMessage(e);
      notifyListeners();
      return null;
    }
  }

  Future<bool> confirmMine(Handover h, {String? code}) async {
    if (busy) return false;
    final uid = _uid;
    if (uid == null || !h.isParticipant(uid)) {
      return _fail('Bu işlem için yetkiniz yok.');
    }
    if (h.status != HandoverStatus.scheduled) {
      return _fail('Önce teslim planı kaydedilmeli.');
    }
    final isFinder = uid == h.finderId;
    final needsCode = isFinder && h.method == HandoverMethod.direct;
    if (needsCode && !RegExp(r'^[0-9]{6}$').hasMatch(code ?? '')) {
      return _fail('6 haneli teslim kodunu girin.');
    }
    return _run(
      () => _handovers.confirmMine(
        h.id,
        isFinder: isFinder,
        code: needsCode ? code : null,
      ),
      onPermissionDenied: needsCode
          ? 'Teslim kodu hatalı. Kodu eşyanın sahibinden isteyin.'
          : null,
    );
  }

  Future<bool> approveDirect(Handover h) async {
    if (busy) return false;
    if (_uid == null || !_isStaff) return _fail('Bu işlem için yetkiniz yok.');
    if (h.method != HandoverMethod.direct ||
        h.status != HandoverStatus.scheduled) {
      return _fail('Onaylanacak doğrudan buluşma yok.');
    }
    return _run(() => _handovers.approveDirect(h.id));
  }

  Future<bool> completeHandover(Handover h) async {
    if (busy) return false;
    final uid = _uid;
    if (uid == null || !_isStaff) return _fail('Bu işlem için yetkiniz yok.');
    if (!h.isReadyToComplete) {
      return _fail(
        'Teslim henüz tamamlanamaz: iki taraf onayı ve (doğrudan ise) buluşma onayı gerekli.',
      );
    }
    return _run(() => _handovers.complete(h, uid));
  }

  Future<bool> cancelHandover(Handover h, String note) async {
    if (busy) return false;
    final uid = _uid;
    if (uid == null || !_isStaff) return _fail('Bu işlem için yetkiniz yok.');
    if (h.status != HandoverStatus.planning &&
        h.status != HandoverStatus.scheduled) {
      return _fail('Bu teslim zaten kapanmış.');
    }
    final problem = validateDecisionNote(note);
    if (problem != null) return _fail(problem);
    return _run(() => _handovers.cancel(h, uid, normalizeName(note)));
  }

  Future<bool> confirmMatch(ItemMatch m) {
    final uid = _uid;
    if (uid == null || !_isStaff) {
      return Future.value(_fail('Bu işlem için yetkiniz yok.'));
    }
    return _run(() => _matches.confirm(m.id, uid));
  }

  Future<bool> dismissMatch(ItemMatch m) {
    final uid = _uid;
    if (uid == null || !_isStaff) {
      return Future.value(_fail('Bu işlem için yetkiniz yok.'));
    }
    return _run(() => _matches.dismiss(m.id, uid));
  }

  // --------------------------------------------------------------------- eşleşme

  /// Yeni onaylanan [approved] ilan için karşı türdeki yayındaki [pool] ilanlarıyla
  /// eşleşme önerileri yazar. **Hata fırlatmaz** (en iyi çaba): ilan onayı geri alınmaz.
  /// Yazım denendiyse (hata olmadıysa) `true` döner.
  Future<bool> suggestFor(Item approved, List<Item> pool) async {
    try {
      final out = <MatchSuggestion>[];
      for (final other in pool) {
        if (other.id == approved.id ||
            other.type == approved.type ||
            other.createdBy == approved.createdBy) {
          continue;
        }
        final lost = approved.type == ItemType.lost ? approved : other;
        final found = approved.type == ItemType.found ? approved : other;
        final score = scoreMatch(lost, found);
        if (score >= _settings()[SettingKey.matchMinScore]) {
          out.add(
            MatchSuggestion(
              lost: lost,
              found: found,
              score: score,
              reasons: matchReasons(lost, found),
            ),
          );
        }
      }
      if (out.isEmpty) return true;
      out.sort((a, b) => b.score.compareTo(a.score));
      await _matches.saveSuggestions(out);
      return true;
    } catch (_) {
      return false;
    }
  }
}
