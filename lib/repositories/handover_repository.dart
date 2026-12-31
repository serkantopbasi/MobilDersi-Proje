import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';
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
  Future<void> confirmMine(String id, {required bool isFinder, String? code});

  /// Teslim kodu (US-28); yoksa üretilir. Yalnız eşyanın sahibi çağırabilir.
  Future<String> receiptCode(String id);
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
  }) => whenOnline(_db, () {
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
  });

  @override
  Future<void> confirmMine(
    String id, {
    required bool isFinder,
    String? code,
  }) => whenOnline(
    _db,
    () => _col.doc(id).update({
      isFinder ? 'finderConfirmed' : 'ownerConfirmed': true,
      'receiptCode': ?code,
      'updatedAt': FieldValue.serverTimestamp(),
    }),
  );

  @override
  Future<String> receiptCode(String id) async {
    final doc = _col.doc(id).collection('codes').doc('receipt');
    final old = (await doc.get()).data()?['code'];
    if (old is String) return old;
    final code = Random.secure().nextInt(1000000).toString().padLeft(6, '0');
    await whenOnline(
      _db,
      () => doc.set({'code': code, 'createdAt': FieldValue.serverTimestamp()}),
    );
    return code;
  }

  @override
  Future<void> approveDirect(String id) => whenOnline(_db, () async {
    final title = (await _col.doc(id).get()).data()?['itemTitle'];
    final batch = _db.batch()
      ..update(_col.doc(id), {
        'directApproved': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    _log(batch, 'handover.approve_direct', id, title is String ? title : '');
    await batch.commit();
  });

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

  /// Teslim kapanınca iki tarafın canlı konumu silinir (privacy.md §2).
  void _dropLiveLocations(WriteBatch batch, Handover h) {
    for (final uid in [h.finderId, h.ownerId]) {
      batch.delete(_col.doc(h.id).collection('live_locations').doc(uid));
    }
  }

  @override
  Future<void> complete(Handover h, String reviewerUid) => whenOnline(_db, () {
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
      'location': FieldValue.delete(),
      'updatedAt': now,
    });
    _dropLiveLocations(batch, h);
    _log(batch, 'handover.complete', h.id, h.itemTitle);
    return batch.commit();
  });

  @override
  Future<void> cancel(Handover h, String reviewerUid, String note) =>
      whenOnline(_db, () {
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
        _dropLiveLocations(batch, h);
        _log(batch, 'handover.cancel', h.id, h.itemTitle, note: note);
        return batch.commit();
      });
}
