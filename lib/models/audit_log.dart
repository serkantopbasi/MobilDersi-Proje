import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_settings.dart';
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
    'settings.update': 'Ayar değişikliği',
    'role.update': 'Rol menüsü değişikliği',
    'item.approve': 'İlan onayı',
    'item.reject': 'İlan reddi',
    'report.uphold': 'Şikayet: ilan kaldırıldı',
    'report.dismiss': 'Şikayet reddi',
    'claim.approve': 'Talep onayı',
    'claim.reject': 'Talep reddi',
    'match.confirm': 'Eşleşme onayı',
    'match.dismiss': 'Eşleşme yoksayma',
    'item.remove': 'İlan kaldırma',
    'chat_report.close': 'Sohbet şikayeti sonucu',
    'handover.approve_direct': 'Buluşma onayı',
    'handover.complete': 'Teslim kapanışı',
    'handover.cancel': 'Teslim iptali',
    'drop_off_point.create': 'Teslim noktası ekleme',
    'drop_off_point.update': 'Teslim noktası güncelleme',
    'reference.create': 'Tanım ekleme',
    'reference.update': 'Tanım güncelleme',
    'reference.seed': 'Varsayılan veri yükleme',
  };

  String get label => actions[action] ?? action;

  /// Etkilenen kaydın adı (moderatör ve tanım işlemlerinde).
  String? get title => _text('title');

  /// Ret veya iptal gerekçesi.
  String? get note => _text('note');

  String? _text(String key) {
    final v = after[key];
    return v is String && v.isNotEmpty ? v : null;
  }

  String _screens(Map<String, dynamic> m) => (m['screens'] as List? ?? const [])
      .map((v) => _screenNames[v] ?? v)
      .join(', ');

  static const _screenNames = {
    'home': 'Ana Sayfa',
    'items': 'İlanlar',
    'create': 'İlan Ver',
    'notifications': 'Bildirimler',
    'profile': 'Profil',
    'moderation': 'Moderasyon',
    'admin': 'Yönetim',
  };

  /// Rol, ayar ve menü değişikliğinde eski → yeni, diğerlerinde null.
  String? get change => switch (action) {
    'user.role_change' =>
      '${UserRole.fromString(before['role']).label} → '
          '${UserRole.fromString(after['role']).label}',
    'settings.update' => [
      for (final k in SettingKey.values)
        if (after.containsKey(k.field))
          '${k.label}: ${before[k.field]} → ${after[k.field]}',
    ].join('\n'),
    'role.update' =>
      '${UserRole.fromString(targetId).label}\n'
          'Önce: ${_screens(before)}\nSonra: ${_screens(after)}',
    'drop_off_point.update' || 'reference.update' =>
      after['isActive'] == false ? 'Durum: pasif' : 'Durum: aktif',
    'reference.seed' => '${after['count']} kayıt eklendi',
    _ => null,
  };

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
