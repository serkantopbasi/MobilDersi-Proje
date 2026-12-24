import 'package:cloud_firestore/cloud_firestore.dart';

/// Uygulama rolleri. Atama yalnızca yönetici tarafından yapılır.
enum UserRole {
  admin,
  moderator,
  user,
  viewer;

  static UserRole fromString(Object? value) => UserRole.values.firstWhere(
    (r) => r.name == value,
    orElse: () => UserRole.viewer,
  );

  String get label => switch (this) {
    UserRole.admin => 'Yönetici',
    UserRole.moderator => 'Moderatör',
    UserRole.user => 'Kullanıcı',
    UserRole.viewer => 'Görüntüleyici',
  };
}

/// Firestore `users/{uid}` dokümanı.
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    this.createdAt,
    this.isBlocked = false,
    this.phone = '',
    this.phoneVisible = false,
    this.districtId,
  });

  final String uid;
  final String email;
  final String displayName;
  final UserRole role;
  final DateTime? createdAt;

  /// Yönetici tarafından engellenmişse true; alan yoksa false (yalnızca okunur).
  final bool isBlocked;

  /// İsteğe bağlı profil bilgileri (docs/modules/profile-settings.md).
  final String phone;
  final bool phoneVisible;
  final String? districtId;

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) => AppUser(
    uid: uid,
    email: data['email'] as String? ?? '',
    displayName: data['displayName'] as String? ?? '',
    role: UserRole.fromString(data['role']),
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    isBlocked: data['isBlocked'] == true,
    phone: data['phone'] as String? ?? '',
    phoneVisible: data['phoneVisible'] == true,
    districtId: data['districtId'] as String?,
  );
}
