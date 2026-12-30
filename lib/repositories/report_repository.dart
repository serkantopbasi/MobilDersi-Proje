import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';
import '../models/app_settings.dart';
import '../models/item.dart';
import '../models/report.dart';
import 'audit_entry.dart';

/// Aynı kullanıcı aynı ilanı ikinci kez şikayet etti.
class AlreadyReported implements Exception {}

abstract class ReportRepository {
  /// Karar bekleyen şikayetler (yalnız moderatör/yönetici okuyabilir).
  Stream<List<Report>> watchOpen();

  Future<void> submit({
    required String itemId,
    required String uid,
    required ReportReason reason,
    String? details,
  });

  /// [remove]: ilan kaldırılır (`upheld`); değilse yayında kalır (`dismissed`).
  Future<void> resolve({
    required String itemId,
    required List<String> reportIds,
    required String reviewerUid,
    required bool remove,
  });
}

class FirestoreReportRepository implements ReportRepository {
  FirestoreReportRepository(this._actor, [FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final AuditActor _actor;
  final FirebaseFirestore _db;

  @override
  Stream<List<Report>> watchOpen() => _db
      .collection('reports')
      .where('status', isEqualTo: 'open')
      .limit(200)
      .snapshots()
      .map((s) => [for (final d in s.docs) Report.fromMap(d.id, d.data())]);

  @override
  Future<void> submit({
    required String itemId,
    required String uid,
    required ReportReason reason,
    String? details,
  }) => whenOnline(
    _db,
    () => _db.runTransaction((tx) async {
      final report = _db.collection('reports').doc('${itemId}_$uid');
      final item = _db.collection('items').doc(itemId);
      if ((await tx.get(report)).exists) throw AlreadyReported();
      final data = (await tx.get(item)).data()!;
      final count = (data['reportCount'] as int? ?? 0) + 1;
      // Kurallar da aynı belgeyi okur; eşik işlem içinde alınır.
      final settings = AppSettings.fromMap(
        (await tx.get(_db.collection('app_settings').doc('global'))).data(),
      );
      tx.set(report, {
        'itemId': itemId,
        'itemTitle': data['title'],
        'reason': reason.value,
        'details': ?details,
        'status': 'open',
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.update(item, {
        'reportCount': count,
        if (count >= settings[SettingKey.reportThreshold])
          'status': ItemStatus.underReview.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }),
  );

  @override
  Future<void> resolve({
    required String itemId,
    required List<String> reportIds,
    required String reviewerUid,
    required bool remove,
  }) => whenOnline(
    _db,
    () => _db.runTransaction((tx) async {
      final item = _db.collection('items').doc(itemId);
      final data = (await tx.get(item)).data();
      final status = data?['status'];
      final title = data?['title'];
      final (log, entry) = auditEntry(
        _db,
        _actor,
        action: remove ? 'report.uphold' : 'report.dismiss',
        collection: 'items',
        targetId: itemId,
        after: {'title': title is String ? title : ''},
      );
      tx.set(log, entry);
      // İlan bu arada kapandıysa yalnız şikayetler sonuçlanır.
      if (status == ItemStatus.active.value ||
          status == ItemStatus.underReview.value) {
        tx.update(item, {
          'status': (remove ? ItemStatus.removed : ItemStatus.active).value,
          if (!remove) 'reportCount': 0,
          if (remove) 'location': FieldValue.delete(),
          'reviewedBy': reviewerUid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      for (final id in reportIds) {
        tx.update(_db.collection('reports').doc(id), {
          'status': remove ? 'upheld' : 'dismissed',
          'reviewedBy': reviewerUid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }),
  );
}
