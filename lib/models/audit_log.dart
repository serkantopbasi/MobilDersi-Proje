import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_user.dart';

/// İşlem günlüğü kaydı (`audit_logs`, docs/04 §3.17).
class AuditLog {
  const AuditLog({
    required this.id,
    required this.actorId,
    required this.action,
    required this.targetId,
    this.before = const {},
    this.after = const {},
    this.createdAt,
  });

  final String id;
  final String actorId;
  final String action;
  final String targetId;
  final Map<String, dynamic> before;
  final Map<String, dynamic> after;

  /// Sunucu zamanı henüz yazılmadıysa null.
  final DateTime? createdAt;

  static const actions = {
    'user.role_change': 'Rol değişikliği',
    'user.block': 'Engelleme',
    'user.unblock': 'Engel kaldırma',
  };

  String get label => actions[action] ?? action;

  /// Rol değişikliğinde "Kullanıcı → Moderatör", diğerlerinde null.
  String? get change => action == 'user.role_change'
      ? '${UserRole.fromString(before['role']).label} → '
            '${UserRole.fromString(after['role']).label}'
      : null;

  factory AuditLog.fromMap(String id, Map<String, dynamic> d) => AuditLog(
    id: id,
    actorId: d['actorId'] as String? ?? '',
    action: d['action'] as String? ?? '',
    targetId: d['targetId'] as String? ?? '',
    before: Map<String, dynamic>.from(d['before'] as Map? ?? {}),
    after: Map<String, dynamic>.from(d['after'] as Map? ?? {}),
    createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
  );
}
