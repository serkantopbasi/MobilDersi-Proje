import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/claim_ids.dart';
import '../models/claim_models.dart';
import '../models/item.dart';

/// Eşleşme önerileri (docs/prompts/claims-handover.md §4.3).
abstract class MatchRepository {
  Stream<List<ItemMatch>> watchForOwner(String uid);
  Stream<List<ItemMatch>> watchSuggested();

  /// Her öneriyi ayrı yazar; var olan kimlik (kural reddi) sessizce atlanır, böylece
  /// biri başarısız olunca diğerleri yazılır. Başarıyla yazılanların sayısını döner.
  Future<int> saveSuggestions(List<MatchSuggestion> suggestions);
  Future<void> confirm(String id, String reviewerUid);
  Future<void> dismiss(String id, String reviewerUid);
}

/// Yazılacak bir eşleşme önerisi (istemcide hesaplanır).
class MatchSuggestion {
  const MatchSuggestion({
    required this.lost,
    required this.found,
    required this.score,
    required this.reasons,
  });

  final Item lost;
  final Item found;
  final int score;
  final List<String> reasons;
}

class FirestoreMatchRepository implements MatchRepository {
  FirestoreMatchRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('matches');

  Stream<List<ItemMatch>> _map(Query<Map<String, dynamic>> q) => q
      .snapshots()
      .map((s) => [for (final d in s.docs) ItemMatch.fromMap(d.id, d.data())]);

  @override
  Stream<List<ItemMatch>> watchForOwner(String uid) => _map(
    _col
        .where('lostOwnerId', isEqualTo: uid)
        .orderBy('createdAt', descending: true),
  );

  @override
  Stream<List<ItemMatch>> watchSuggested() => _map(
    _col
        .where('status', isEqualTo: MatchStatus.suggested.value)
        .orderBy('score', descending: true),
  );

  @override
  Future<int> saveSuggestions(List<MatchSuggestion> suggestions) async {
    var written = 0;
    for (final s in suggestions) {
      final now = FieldValue.serverTimestamp();
      try {
        await _col.doc(matchId(s.lost.id, s.found.id)).set({
          'lostItemId': s.lost.id,
          'foundItemId': s.found.id,
          'lostOwnerId': s.lost.createdBy,
          'foundOwnerId': s.found.createdBy,
          'lostTitle': s.lost.title,
          'foundTitle': s.found.title,
          'score': s.score,
          'reasons': s.reasons,
          'status': MatchStatus.suggested.value,
          'createdAt': now,
          'updatedAt': now,
        });
        written++;
      } on FirebaseException {
        // Zaten var / yetki yok: bu öneriyi atla.
      }
    }
    return written;
  }

  Future<void> _decide(String id, MatchStatus st, String reviewerUid) =>
      _col.doc(id).update({
        'status': st.value,
        'reviewedBy': reviewerUid,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> confirm(String id, String reviewerUid) =>
      _decide(id, MatchStatus.confirmed, reviewerUid);

  @override
  Future<void> dismiss(String id, String reviewerUid) =>
      _decide(id, MatchStatus.dismissed, reviewerUid);
}
