import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/claim_ids.dart';
import '../models/claim_models.dart';
import '../models/item.dart';

/// Sahiplik talepleri (docs/prompts/claims-handover.md §4.3).
abstract class ClaimRepository {
  Stream<List<Claim>> watchMine(String uid);
  Stream<List<Claim>> watchIncoming(String uid);
  Stream<List<Claim>> watchPendingAll();

  /// Kimlik `itemId_claimantUid`; ikinci talep kuralca reddedilir.
  Future<void> create(
    ClaimDraft d,
    Item item,
    String claimantUid,
    String claimantName,
  );
  Future<void> withdraw(String id);
  Future<void> setFinderNote(String id, String note);

  /// Tek batch: talep `approved` + ilan `matched` + teslim `planning`.
  Future<void> approve(Claim c, String reviewerUid, String? note);
  Future<void> reject(String id, String reviewerUid, String note);
}

class FirestoreClaimRepository implements ClaimRepository {
  FirestoreClaimRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('claims');

  Stream<List<Claim>> _map(Query<Map<String, dynamic>> q) => q.snapshots().map(
    (s) => [for (final d in s.docs) Claim.fromMap(d.id, d.data())],
  );

  @override
  Stream<List<Claim>> watchMine(String uid) => _map(
    _col
        .where('claimantId', isEqualTo: uid)
        .orderBy('createdAt', descending: true),
  );

  @override
  Stream<List<Claim>> watchIncoming(String uid) => _map(
    _col
        .where('itemOwnerId', isEqualTo: uid)
        .orderBy('createdAt', descending: true),
  );

  @override
  Stream<List<Claim>> watchPendingAll() => _map(
    _col
        .where('status', isEqualTo: ClaimStatus.pending.value)
        .orderBy('createdAt'),
  );

  @override
  Future<void> create(
    ClaimDraft d,
    Item item,
    String claimantUid,
    String claimantName,
  ) {
    final now = FieldValue.serverTimestamp();
    return _col.doc(claimId(d.itemId, claimantUid)).set({
      'itemId': d.itemId,
      'itemTitle': item.title,
      'itemOwnerId': item.createdBy,
      'claimantId': claimantUid,
      'claimantName': claimantName,
      'evidence': d.evidence,
      'status': ClaimStatus.pending.value,
      'createdAt': now,
      'updatedAt': now,
    });
  }

  @override
  Future<void> withdraw(String id) => _col.doc(id).update({
    'status': ClaimStatus.withdrawn.value,
    'updatedAt': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> setFinderNote(String id, String note) => _col.doc(id).update({
    'finderNote': note,
    'updatedAt': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> approve(Claim c, String reviewerUid, String? note) {
    final now = FieldValue.serverTimestamp();
    final batch = _db.batch();
    batch.update(_col.doc(c.id), {
      'status': ClaimStatus.approved.value,
      'decisionNote': ?note,
      'decidedBy': reviewerUid,
      'updatedAt': now,
    });
    batch.update(_db.collection('items').doc(c.itemId), {
      'status': ItemStatus.matched.value,
      'matchedClaimId': c.id,
      'updatedAt': now,
    });
    batch.set(_db.collection('handovers').doc(c.id), {
      'claimId': c.id,
      'itemId': c.itemId,
      'itemTitle': c.itemTitle,
      'finderId': c.itemOwnerId,
      'ownerId': c.claimantId,
      'participants': [c.itemOwnerId, c.claimantId],
      'status': HandoverStatus.planning.value,
      'directApproved': false,
      'finderConfirmed': false,
      'ownerConfirmed': false,
      'createdAt': now,
      'updatedAt': now,
    });
    return batch.commit();
  }

  @override
  Future<void> reject(String id, String reviewerUid, String note) =>
      _col.doc(id).update({
        'status': ClaimStatus.rejected.value,
        'decisionNote': note,
        'decidedBy': reviewerUid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
