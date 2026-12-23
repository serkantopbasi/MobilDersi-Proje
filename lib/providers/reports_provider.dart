import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/data_errors.dart';
import '../core/sensitive_data.dart';
import '../models/report.dart';
import '../repositories/report_repository.dart';

class ReportsProvider extends ChangeNotifier {
  ReportsProvider(this._repo);

  final ReportRepository _repo;
  StreamSubscription<List<Report>>? _sub;
  String? _uid;
  bool _staff = false;

  List<Report> open = const [];
  bool loading = false;
  bool busy = false;
  String? error;

  /// Şikayet kuyruğu yalnız ekip için dinlenir.
  void start(String uid, {required bool isStaff}) {
    if (_uid == uid && _staff == isStaff) return;
    stop();
    _uid = uid;
    _staff = isStaff;
    if (isStaff) _listen();
  }

  void _listen() {
    loading = true;
    error = null;
    _sub = _repo.watchOpen().listen(
      (list) {
        open = list;
        loading = false;
        notifyListeners();
      },
      onError: (Object e) {
        error = dataErrorMessage(e);
        loading = false;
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
    loading = false;
    error = null;
  }

  /// İlan kimliğine göre gruplu, en çok şikayet alan önce.
  List<List<Report>> get grouped {
    final map = <String, List<Report>>{};
    for (final r in open) {
      (map[r.itemId] ??= []).add(r);
    }
    return map.values.toList()..sort((a, b) => b.length.compareTo(a.length));
  }

  static String? validateDetails(String? v) {
    final s = (v ?? '').trim();
    if (s.length > maxReportDetails) {
      return 'Açıklama en çok $maxReportDetails karakter olmalı.';
    }
    if (containsSensitiveData(s)) return sensitiveDataMessage;
    return null;
  }

  /// Başarılıysa `null`, değilse gösterilecek hata.
  Future<String?> submit(
    String itemId,
    ReportReason reason,
    String details,
  ) async {
    final uid = _uid;
    if (uid == null) return 'Şikayet için giriş yapın.';
    final text = details.trim();
    try {
      await _repo.submit(
        itemId: itemId,
        uid: uid,
        reason: reason,
        details: text.isEmpty ? null : text,
      );
      return null;
    } on AlreadyReported {
      return 'Bu ilanı zaten şikayet ettin.';
    } catch (e) {
      return dataErrorMessage(e);
    }
  }

  Future<bool> resolve(List<Report> group, {required bool remove}) async {
    final uid = _uid;
    if (uid == null || busy || group.isEmpty) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _repo.resolve(
        itemId: group.first.itemId,
        reportIds: [for (final r in group) r.id],
        reviewerUid: uid,
        remove: remove,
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
