import 'package:cloud_firestore/cloud_firestore.dart';

/// İlan şikayeti (docs/modules/moderation.md).
enum ReportReason {
  spam('spam', 'Spam'),
  fake('fake', 'Sahte ilan'),
  inappropriate('inappropriate', 'Uygunsuz içerik'),
  personalData('personal_data', 'Kişisel veri içeriyor'),
  other('other', 'Diğer');

  const ReportReason(this.value, this.label);
  final String value;
  final String label;

  static ReportReason fromString(Object? v) =>
      values.firstWhere((r) => r.value == v, orElse: () => ReportReason.other);
}

/// Bu sayıda farklı şikayet ilanı yayından alır (`under_review`).
const reportThreshold = 3;
const maxReportDetails = 300;

class Report {
  const Report({
    required this.id,
    required this.itemId,
    required this.itemTitle,
    required this.reason,
    required this.createdBy,
    this.details,
    this.createdAt,
  });

  final String id;
  final String itemId;
  final String itemTitle;
  final ReportReason reason;
  final String createdBy;
  final String? details;
  final DateTime? createdAt;

  factory Report.fromMap(String id, Map<String, dynamic> m) => Report(
    id: id,
    itemId: m['itemId'] as String? ?? '',
    itemTitle: m['itemTitle'] as String? ?? '',
    reason: ReportReason.fromString(m['reason']),
    createdBy: m['createdBy'] as String? ?? '',
    details: m['details'] as String?,
    createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
  );
}
