import 'package:cloud_firestore/cloud_firestore.dart';

/// Sohbet şikayeti (docs/modules/moderation.md §6).
enum ChatReportReason {
  harassment('harassment', 'Hakaret/taciz'),
  fraud('fraud', 'Dolandırıcılık şüphesi'),
  personalData('personal_data', 'Kişisel veri'),
  other('other', 'Diğer');

  const ChatReportReason(this.value, this.label);
  final String value;
  final String label;

  static ChatReportReason fromString(Object? v) => values.firstWhere(
    (r) => r.value == v,
    orElse: () => ChatReportReason.other,
  );
}

class ChatReport {
  const ChatReport({
    required this.id,
    required this.claimId,
    required this.itemTitle,
    required this.reason,
    required this.createdBy,
    this.details,
    this.createdAt,
  });

  final String id;
  final String claimId;
  final String itemTitle;
  final ChatReportReason reason;
  final String createdBy;
  final String? details;
  final DateTime? createdAt;

  factory ChatReport.fromMap(String id, Map<String, dynamic> m) => ChatReport(
    id: id,
    claimId: m['claimId'] as String? ?? '',
    itemTitle: m['itemTitle'] as String? ?? '',
    reason: ChatReportReason.fromString(m['reason']),
    createdBy: m['createdBy'] as String? ?? '',
    details: m['details'] as String?,
    createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
  );
}

/// İnceleme ekranındaki katılımcı.
class ChatParticipant {
  const ChatParticipant({
    required this.uid,
    required this.name,
    required this.isOwner,
  });

  final String uid;
  final String name;

  /// İlan sahibi mi, talep eden mi.
  final bool isOwner;

  String get role => isOwner ? 'İlan sahibi' : 'Talep eden';
}
