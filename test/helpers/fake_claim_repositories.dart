import 'dart:async';

import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/repositories/claim_repository.dart';
import 'package:mobil_ders_projesi/repositories/handover_repository.dart';
import 'package:mobil_ders_projesi/repositories/match_repository.dart';

Stream<List<T>> _stream<T>(bool err, Completer<void>? gate, List<T> Function() cur) {
  if (err) return Stream.error(Exception('x'));
  if (gate != null) return Stream.fromFuture(gate.future.then((_) => cur()));
  return Stream.multi((c) => c.add(cur()));
}

/// Firebase gerektirmeyen sahte talep repository'si. Çağrıları kaydeder.
class FakeClaimRepository implements ClaimRepository {
  FakeClaimRepository({
    this.mine = const [],
    this.incoming = const [],
    this.pending = const [],
  });

  List<Claim> mine;
  List<Claim> incoming;
  List<Claim> pending;
  bool streamError = false;
  Object? writeError;
  Completer<void>? writeGate;
  Completer<void>? streamGate;

  final created = <(ClaimDraft, String, String, String)>[];
  final withdrawn = <String>[];
  final notes = <(String, String)>[];
  final approved = <(String, String, String?)>[];
  final rejected = <(String, String, String)>[];

  Future<void> _w() async {
    if (writeGate != null) await writeGate!.future;
    if (writeError != null) throw writeError!;
  }

  @override
  Stream<List<Claim>> watchMine(String uid) => _stream(streamError, streamGate, () => mine);
  @override
  Stream<List<Claim>> watchIncoming(String uid) => _stream(streamError, streamGate, () => incoming);
  @override
  Stream<List<Claim>> watchPendingAll() => _stream(streamError, streamGate, () => pending);

  @override
  Future<void> create(ClaimDraft d, Item item, String claimantUid, String claimantName) async {
    await _w();
    created.add((d, item.id, claimantUid, claimantName));
  }

  @override
  Future<void> withdraw(String id) async {
    await _w();
    withdrawn.add(id);
  }

  @override
  Future<void> setFinderNote(String id, String note) async {
    await _w();
    notes.add((id, note));
  }

  @override
  Future<void> approve(Claim c, String reviewerUid, String? note) async {
    await _w();
    approved.add((c.id, reviewerUid, note));
  }

  @override
  Future<void> reject(String id, String reviewerUid, String note) async {
    await _w();
    rejected.add((id, reviewerUid, note));
  }
}

class FakeMatchRepository implements MatchRepository {
  FakeMatchRepository({this.forOwner = const [], this.suggested = const []});

  List<ItemMatch> forOwner;
  List<ItemMatch> suggested;
  bool streamError = false;
  Object? writeError;

  final saved = <List<MatchSuggestion>>[];
  final confirmed = <(String, String)>[];
  final dismissed = <(String, String)>[];

  @override
  Stream<List<ItemMatch>> watchForOwner(String uid) => _stream(streamError, null, () => forOwner);
  @override
  Stream<List<ItemMatch>> watchSuggested() => _stream(streamError, null, () => suggested);

  @override
  Future<int> saveSuggestions(List<MatchSuggestion> s) async {
    if (writeError != null) throw writeError!;
    saved.add(s);
    return s.length;
  }

  @override
  Future<void> confirm(String id, String reviewerUid) async {
    if (writeError != null) throw writeError!;
    confirmed.add((id, reviewerUid));
  }

  @override
  Future<void> dismiss(String id, String reviewerUid) async {
    if (writeError != null) throw writeError!;
    dismissed.add((id, reviewerUid));
  }
}

class FakeHandoverRepository implements HandoverRepository {
  FakeHandoverRepository({this.mine = const [], this.open = const []});

  List<Handover> mine;
  List<Handover> open;
  bool streamError = false;
  Object? writeError;

  final plans = <(String, HandoverMethod, String?, String?, DateTime)>[];
  final confirms = <(String, bool)>[];
  final directApprovals = <String>[];
  final completed = <(String, String)>[];
  final cancelled = <(String, String, String)>[];

  Future<void> _w() async {
    if (writeError != null) throw writeError!;
  }

  @override
  Stream<List<Handover>> watchMine(String uid) => _stream(streamError, null, () => mine);
  @override
  Stream<List<Handover>> watchOpen() => _stream(streamError, null, () => open);

  @override
  Future<void> savePlan(String id,
      {required HandoverMethod method,
      String? dropOffPointId,
      String? dropOffPointName,
      required DateTime scheduledAt}) async {
    await _w();
    plans.add((id, method, dropOffPointId, dropOffPointName, scheduledAt));
  }

  @override
  Future<void> confirmMine(
    String id, {
    required bool isFinder,
    String? code,
  }) async {
    await _w();
    confirms.add((id, isFinder));
    codes.add(code);
  }

  final codes = <String?>[];

  @override
  Future<String> receiptCode(String id) async => '123456';

  @override
  Future<void> approveDirect(String id) async {
    await _w();
    directApprovals.add(id);
  }

  @override
  Future<void> complete(Handover h, String reviewerUid) async {
    await _w();
    completed.add((h.id, reviewerUid));
  }

  @override
  Future<void> cancel(Handover h, String reviewerUid, String note) async {
    await _w();
    cancelled.add((h.id, reviewerUid, note));
  }
}
