import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/claim_validators.dart';
import '../core/data_errors.dart';
import '../models/chat_report.dart';
import '../repositories/chat_report_repository.dart';
import '../repositories/report_repository.dart' show AlreadyReported;
import 'items_provider.dart' show normalizeReason;
import 'reports_provider.dart';

class ChatReportsProvider extends ChangeNotifier {
  ChatReportsProvider(this._repo);

  final ChatReportRepository _repo;
  StreamSubscription<List<ChatReport>>? _sub;
  String? _uid;
  bool _staff = false;

  List<ChatReport> open = const [];
  bool busy = false;
  String? error;

  String? get uid => _uid;

  /// Kuyruk yalnız ekip için dinlenir.
  void start(String uid, {required bool isStaff}) {
    if (_uid == uid && _staff == isStaff) return;
    stop();
    _uid = uid;
    _staff = isStaff;
    if (isStaff) _listen();
  }

  void _listen() {
    error = null;
    _sub = _repo.watchOpen().listen(
      (list) {
        open = list;
        notifyListeners();
      },
      onError: (Object e) {
        error = dataErrorMessage(e);
        notifyListeners();
      },
    );
  }

  void restart() {
    _sub?.cancel();
    _listen();
    notifyListeners();
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    _uid = null;
    _staff = false;
    open = const [];
    error = null;
  }

  /// Sohbete göre gruplu.
  List<List<ChatReport>> get grouped {
    final map = <String, List<ChatReport>>{};
    for (final r in open) {
      (map[r.claimId] ??= []).add(r);
    }
    return map.values.toList();
  }

  Future<List<ChatParticipant>> participants(String claimId) =>
      _repo.participants(claimId);

  /// Başarılıysa `null`, değilse gösterilecek hata.
  Future<String?> submit(
    String claimId,
    ChatReportReason reason,
    String details,
  ) async {
    final uid = _uid;
    if (uid == null) return 'Şikayet için giriş yapın.';
    final problem = ReportsProvider.validateDetails(details);
    if (problem != null) return problem;
    final text = details.trim();
    try {
      await _repo.submit(
        claimId: claimId,
        uid: uid,
        reason: reason,
        details: text.isEmpty ? null : text,
      );
      return null;
    } on AlreadyReported {
      return 'Bu sohbeti zaten şikayet ettin.';
    } catch (e) {
      return dataErrorMessage(e);
    }
  }

  Future<bool> close(List<ChatReport> group, String note) async {
    final uid = _uid;
    if (uid == null || busy || group.isEmpty) return false;
    error = validateDecisionNote(note);
    if (error != null) {
      notifyListeners();
      return false;
    }
    busy = true;
    notifyListeners();
    try {
      await _repo.close(
        claimId: group.first.claimId,
        itemTitle: group.first.itemTitle,
        reportIds: [for (final r in group) r.id],
        reviewerUid: uid,
        note: normalizeReason(note),
      );
      return true;
    } catch (e) {
      error = dataErrorMessage(e);
      return false;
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
