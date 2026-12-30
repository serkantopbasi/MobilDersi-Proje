import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';
import '../models/chat_report.dart';
import 'audit_entry.dart';
import 'report_repository.dart' show AlreadyReported;

abstract class ChatReportRepository {
  /// Açık şikayetler (ekip).
  Stream<List<ChatReport>> watchOpen();

  /// Daha önce şikayet edildiyse [AlreadyReported].
  Future<void> submit({
    required String claimId,
    required String uid,
    required ChatReportReason reason,
    String? details,
  });

  /// Şikayetleri sonuçlandırır ve moderatör erişimini kapatır.
  Future<void> close({
    required String claimId,
    required String itemTitle,
    required List<String> reportIds,
    required String reviewerUid,
    required String note,
  });

  /// Yalnız şikayet açıkken okunabilir.
  Future<List<ChatParticipant>> participants(String claimId);
}

class FirestoreChatReportRepository implements ChatReportRepository {
  FirestoreChatReportRepository(this._actor, [FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final AuditActor _actor;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('chat_reports');

  @override
  Stream<List<ChatReport>> watchOpen() => _col
      .where('status', isEqualTo: 'open')
      .snapshots()
      .map((s) => [for (final d in s.docs) ChatReport.fromMap(d.id, d.data())]);

  @override
  Future<void> submit({
    required String claimId,
    required String uid,
    required ChatReportReason reason,
    String? details,
  }) => whenOnline(
    _db,
    () => _db.runTransaction((tx) async {
      final report = _col.doc('${claimId}_$uid');
      final conversation = _db.collection('conversations').doc(claimId);
      if ((await tx.get(report)).exists) throw AlreadyReported();
      final title = (await tx.get(conversation)).data()?['itemTitle'];
      tx.set(report, {
        'claimId': claimId,
        'itemTitle': title,
        'reason': reason.value,
        'details': ?details,
        'status': 'open',
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.update(conversation, {'reported': true});
    }),
  );

  @override
  Future<void> close({
    required String claimId,
    required String itemTitle,
    required List<String> reportIds,
    required String reviewerUid,
    required String note,
  }) => whenOnline(_db, () {
    final (log, entry) = auditEntry(
      _db,
      _actor,
      action: 'chat_report.close',
      collection: 'conversations',
      targetId: claimId,
      after: {'title': itemTitle, 'note': note},
    );
    final batch = _db.batch()..set(log, entry);
    for (final id in reportIds) {
      batch.update(_col.doc(id), {
        'status': 'closed',
        'reviewedBy': reviewerUid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    batch.update(_db.collection('conversations').doc(claimId), {
      'reported': false,
    });
    return batch.commit();
  });

  @override
  Future<List<ChatParticipant>> participants(String claimId) async {
    final doc = await _db.collection('conversations').doc(claimId).get();
    final ids = (doc.data()?['participantIds'] as List? ?? const [])
        .whereType<String>()
        .toList();
    return [
      // Sıra: ilan sahibi, talep eden (konuşma böyle oluşturulur).
      for (final (i, uid) in ids.indexed)
        ChatParticipant(
          uid: uid,
          name:
              (await _db.collection('users').doc(uid).get())
                      .data()?['displayName']
                  as String? ??
              '',
          isOwner: i == 0,
        ),
    ];
  }
}
