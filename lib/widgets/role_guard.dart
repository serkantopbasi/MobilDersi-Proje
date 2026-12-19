import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../providers/auth_provider.dart';
import 'empty_state.dart';

/// Alt ağacı yalnızca izinli rollere gösterir.
///
/// UYARI: Bu yalnızca deneyim içindir, güvenlik değildir. Gerçek yetki
/// `firestore.rules` içinde zorunlu kılınır.
class RoleGuard extends StatelessWidget {
  const RoleGuard({
    super.key,
    required this.allowed,
    required this.child,
    this.fallback,
  });

  final Set<UserRole> allowed;
  final Widget child;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().profile?.role;
    if (role != null && allowed.contains(role)) return child;
    return fallback ??
        const EmptyState(
          icon: Icons.lock_outline,
          title: 'Bu sayfaya erişim izniniz yok.',
        );
  }
}
