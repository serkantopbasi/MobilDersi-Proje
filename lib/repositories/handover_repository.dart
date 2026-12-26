import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/claim_models.dart';
import '../models/item.dart';
import 'audit_entry.dart';

/// Teslim kayıtları (docs/prompts/claims-handover.md §4.3).
abstract class HandoverRepository {
  Stream<List<Handover>> watchMine(String uid);
  Stream<List<Handover>> watchOpen();

  /// Planı kaydeder (`scheduled`); iki onayı ve doğrudan buluşma onayını sıfırlar.
  Future<void> savePlan(
    String id, {
    required HandoverMethod method,
    String? dropOffPointId,
    String? dropOffPointName,
    required DateTime scheduledAt,
  });
  Future<void> confirmMine(String id, {required bool isFinder});
  Future<void> approveDirect(String id);

  /// Tek batch: teslim `completed` + ilan `returned`.
  Future<void> complete(Handover h, String reviewerUid);

  /// Tek batch: teslim `cancelled` + ilan `active` + talep `rejected`.
  Future<void> cancel(Handover h, String reviewerUid, String note);
}

class FirestoreHandoverRepository implements HandoverRepository {
  FirestoreHandoverRepository(this._actor, [FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final AuditActor _actor;
  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('handovers');

  Stream<List<Handover>> _map(Query<Map<String, dynamic>> q) => q
      .snapshots()
      .map((s) => [for (final d in s.docs) Handover.fromMap(d.id, d.data())]);

  @override
  Stream<List<Handover>> watchMine(String uid) => _map(
    _col
        .where('participants', arrayContains: uid)
        .orderBy('createdAt', descending: true),
  );

  /// Moderatör kuyruğu: planlanan ve henüz tamamlanmamış teslimler.
  @override
  Stream<List<Handover>> watchOpen() => _map(
    _col
        .where(
          'status',
          whereIn: [
            HandoverStatus.planning.value,
            HandoverStatus.scheduled.value,
          ],
        )
        .orderBy('createdAt'),
  );

  @override
  Future<void> savePlan(
    String id, {
    required HandoverMethod method,
    String? dropOffPointId,
    String? dropOffPointName,
    required DateTime scheduledAt,
  }) {
    final isDropOff = method == HandoverMethod.dropOff;
    return _col.doc(id).update({
      'method': method.value,
      'dropOffPointId': isDropOff ? dropOffPointId : FieldValue.delete(),
      'dropOffPointName': isDropOff ? dropOffPointName : FieldValue.delete(),
      'scheduledAt': Timestamp.fromDate(scheduledAt),
      'status': HandoverStatus.scheduled.value,
      'directApproved': false,
      'finderConfirmed': false,
      'ownerConfirmed': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> confirmMine(String id, {required bool isFinder}) =>
      _col.doc(id).update({
        isFinder ? 'finderConfirmed' : 'ownerConfirmed': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> approveDirect(String id) async {
    final title = (await _col.doc(id).get()).data()?['itemTitle'];
    final batch = _db.batch()
      ..update(_col.doc(id), {
        'directApproved': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    _log(batch, 'handover.approve_direct', id, title is String ? title : '');
    await batch.commit();
  }

  void _log(
    WriteBatch batch,
    String action,
    String id,
    String title, {
    String? note,
  }) {
    final (log, entry) = auditEntry(
      _db,
      _actor,
      action: action,
      collection: 'handovers',
      targetId: id,
      after: {'title': title, 'note': ?note},
    );
    batch.set(log, entry);
  }

  @override
  Future<void> complete(Handover h, String reviewerUid) {
    final now = FieldValue.serverTimestamp();
    final batch = _db.batch();
    batch.update(_col.doc(h.id), {
      'status': HandoverStatus.completed.value,
      'completedBy': reviewerUid,
      'completedAt': now,
      'updatedAt': now,
    });
    batch.update(_db.collection('items').doc(h.itemId), {
      'status': ItemStatus.returned.value,
      'updatedAt': now,
    });
    _log(batch, 'handover.complete', h.id, h.itemTitle);
    return batch.commit();
  }

  @override
  Future<void> cancel(Handover h, String reviewerUid, String note) {
    final now = FieldValue.serverTimestamp();
    final batch = _db.batch();
    batch.update(_col.doc(h.id), {
      'status': HandoverStatus.cancelled.value,
      'updatedAt': now,
    });
    batch.update(_db.collection('items').doc(h.itemId), {
      'status': ItemStatus.active.value,
      'updatedAt': now,
    });
    batch.update(_db.collection('claims').doc(h.claimId), {
      'status': ClaimStatus.rejected.value,
      'decisionNote': note,
      'decidedBy': reviewerUid,
      'updatedAt': now,
    });
    _log(batch, 'handover.cancel', h.id, h.itemTitle, note: note);
    return batch.commit();
  }
}
