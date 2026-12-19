import 'package:cloud_firestore/cloud_firestore.dart';

// Eşleşme, talep ve teslim modelleri (docs/04 §3.9–3.11).

DateTime? _ts(Object? v) => v is Timestamp ? v.toDate() : null;
String _s(Object? v) => v is String ? v : '';
String? _opt(Object? v) => v is String && v.isNotEmpty ? v : null;

/// Talep durumu. Bilinmeyen değer güvenli tarafta kalır: `rejected`.
enum ClaimStatus {
  pending('pending', 'Beklemede'),
  approved('approved', 'Onaylandı'),
  rejected('rejected', 'Reddedildi'),
  withdrawn('withdrawn', 'Geri çekildi');

  const ClaimStatus(this.value, this.label);
  final String value;
  final String label;

  static ClaimStatus fromString(Object? v) => ClaimStatus.values
      .firstWhere((s) => s.value == v, orElse: () => ClaimStatus.rejected);
}

/// Eşleşme önerisi durumu. Bilinmeyen değer: `dismissed`.
enum MatchStatus {
  suggested('suggested', 'Önerildi'),
  confirmed('confirmed', 'Onaylandı'),
  dismissed('dismissed', 'Yoksayıldı');

  const MatchStatus(this.value, this.label);
  final String value;
  final String label;

  static MatchStatus fromString(Object? v) => MatchStatus.values
      .firstWhere((s) => s.value == v, orElse: () => MatchStatus.dismissed);
}

/// Teslim durumu. Bilinmeyen değer: `cancelled`.
enum HandoverStatus {
  planning('planning', 'Planlanıyor'),
  scheduled('scheduled', 'Planlandı'),
  completed('completed', 'Tamamlandı'),
  cancelled('cancelled', 'İptal edildi');

  const HandoverStatus(this.value, this.label);
  final String value;
  final String label;

  static HandoverStatus fromString(Object? v) => HandoverStatus.values
      .firstWhere((s) => s.value == v, orElse: () => HandoverStatus.cancelled);
}

enum HandoverMethod {
  dropOff('drop_off', 'Teslim noktasına bırakma'),
  direct('direct', 'Doğrudan buluşma');

  const HandoverMethod(this.value, this.label);
  final String value;
  final String label;

  static HandoverMethod? fromString(Object? v) {
    for (final m in HandoverMethod.values) {
      if (m.value == v) return m;
    }
    return null;
  }
}

/// Talep formundan gelen içerik.
class ClaimDraft {
  const ClaimDraft({required this.itemId, required this.evidence});
  final String itemId;
  final String evidence;
}

/// `claims/{itemId_claimantId}`
class Claim {
  const Claim({
    required this.id,
    required this.itemId,
    required this.itemTitle,
    required this.itemOwnerId,
    required this.claimantId,
    required this.claimantName,
    required this.evidence,
    required this.status,
    this.finderNote,
    this.decisionNote,
    this.decidedBy,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String itemId;
  final String itemTitle;
  final String itemOwnerId;
  final String claimantId;
  final String claimantName;
  final String evidence;
  final ClaimStatus status;
  final String? finderNote;
  final String? decisionNote;
  final String? decidedBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Claim.fromMap(String id, Map<String, dynamic> m) => Claim(
        id: id,
        itemId: _s(m['itemId']),
        itemTitle: _s(m['itemTitle']),
        itemOwnerId: _s(m['itemOwnerId']),
        claimantId: _s(m['claimantId']),
        claimantName: _s(m['claimantName']),
        evidence: _s(m['evidence']),
        status: ClaimStatus.fromString(m['status']),
        finderNote: _opt(m['finderNote']),
        decisionNote: _opt(m['decisionNote']),
        decidedBy: _opt(m['decidedBy']),
        createdAt: _ts(m['createdAt']),
        updatedAt: _ts(m['updatedAt']),
      );
}

/// `matches/{lostItemId_foundItemId}`
class ItemMatch {
  const ItemMatch({
    required this.id,
    required this.lostItemId,
    required this.foundItemId,
    required this.lostOwnerId,
    required this.foundOwnerId,
    required this.lostTitle,
    required this.foundTitle,
    required this.score,
    this.reasons = const [],
    required this.status,
    this.reviewedBy,
    this.createdAt,
  });

  final String id;
  final String lostItemId;
  final String foundItemId;
  final String lostOwnerId;
  final String foundOwnerId;
  final String lostTitle;
  final String foundTitle;
  final int score;
  final List<String> reasons;
  final MatchStatus status;
  final String? reviewedBy;
  final DateTime? createdAt;

  factory ItemMatch.fromMap(String id, Map<String, dynamic> m) => ItemMatch(
        id: id,
        lostItemId: _s(m['lostItemId']),
        foundItemId: _s(m['foundItemId']),
        lostOwnerId: _s(m['lostOwnerId']),
        foundOwnerId: _s(m['foundOwnerId']),
        lostTitle: _s(m['lostTitle']),
        foundTitle: _s(m['foundTitle']),
        score: m['score'] is int ? m['score'] as int : 0,
        reasons: m['reasons'] is List
            ? [for (final r in m['reasons'] as List) if (r is String) r]
            : const [],
        status: MatchStatus.fromString(m['status']),
        reviewedBy: _opt(m['reviewedBy']),
        createdAt: _ts(m['createdAt']),
      );
}

/// `handovers/{claimId}`
class Handover {
  const Handover({
    required this.id,
    required this.claimId,
    required this.itemId,
    required this.itemTitle,
    required this.finderId,
    required this.ownerId,
    this.method,
    this.dropOffPointId,
    this.dropOffPointName,
    this.scheduledAt,
    required this.status,
    this.directApproved = false,
    this.finderConfirmed = false,
    this.ownerConfirmed = false,
    this.completedBy,
    this.completedAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String claimId;
  final String itemId;
  final String itemTitle;

  /// Eşyayı bulan (ilan sahibi).
  final String finderId;

  /// Eşyanın sahibi (talep eden).
  final String ownerId;
  final HandoverMethod? method;
  final String? dropOffPointId;
  final String? dropOffPointName;
  final DateTime? scheduledAt;
  final HandoverStatus status;
  final bool directApproved;
  final bool finderConfirmed;
  final bool ownerConfirmed;
  final String? completedBy;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Handover.fromMap(String id, Map<String, dynamic> m) => Handover(
        id: id,
        claimId: _s(m['claimId']).isEmpty ? id : _s(m['claimId']),
        itemId: _s(m['itemId']),
        itemTitle: _s(m['itemTitle']),
        finderId: _s(m['finderId']),
        ownerId: _s(m['ownerId']),
        method: HandoverMethod.fromString(m['method']),
        dropOffPointId: _opt(m['dropOffPointId']),
        dropOffPointName: _opt(m['dropOffPointName']),
        scheduledAt: _ts(m['scheduledAt']),
        status: HandoverStatus.fromString(m['status']),
        directApproved: m['directApproved'] == true,
        finderConfirmed: m['finderConfirmed'] == true,
        ownerConfirmed: m['ownerConfirmed'] == true,
        completedBy: _opt(m['completedBy']),
        completedAt: _ts(m['completedAt']),
        createdAt: _ts(m['createdAt']),
        updatedAt: _ts(m['updatedAt']),
      );

  bool isParticipant(String uid) => uid == finderId || uid == ownerId;

  /// Moderatör kapanışına hazır: planlı, iki taraf onaylı, doğrudan ise moderatör onaylı.
  bool get isReadyToComplete =>
      status == HandoverStatus.scheduled &&
      finderConfirmed &&
      ownerConfirmed &&
      (method != HandoverMethod.direct || directApproved);
}
