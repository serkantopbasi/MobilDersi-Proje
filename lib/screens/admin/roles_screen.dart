import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/role_access.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/role_permissions_provider.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/review_card.dart';
import '../../widgets/role_guard.dart';

/// Roller ve yetkiler (yalnız admin) — docs/modules/admin.md §6.
class RolesScreen extends StatelessWidget {
  const RolesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Roller ve yetkiler')),
    body: const RoleGuard(allowed: {UserRole.admin}, child: _Body()),
  );
}

/// `firestore.rules` ile uygulanan yetkilerin özeti (salt okunur).
const _rights = {
  UserRole.viewer: ['Yayındaki ilanları ve teslim noktalarını görür'],
  UserRole.user: [
    'İlan verir ve kendi ilanını yönetir',
    'Talep açar, mesajlaşır, ilan şikayet eder',
  ],
  UserRole.moderator: [
    'Kullanıcının tüm yetkileri',
    'İlan onaylar/reddeder; talep, teslim ve şikayet karara bağlar',
    'Teslim noktalarını yönetir',
  ],
  UserRole.admin: [
    'Moderatörün tüm yetkileri',
    'Kullanıcı rolü ve engeli, tanımlar, ayarlar, işlem günlüğü',
  ],
};

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final roles = context.watch<RolePermissionsProvider>();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
        child: StateListBody(
          loading: !roles.loaded && roles.error == null,
          error: roles.error,
          onRetry: roles.retry,
          isEmpty: !roles.loaded,
          emptyIcon: Icons.admin_panel_settings_outlined,
          emptyTitle: '',
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Menüleri buradan açıp kapatabilirsin. Yetkiler güvenlik '
                'kurallarıyla korunur; menüyü kapatmak yetkiyi kaldırmaz.',
              ),
            ),
            for (final role in UserRole.values) _RoleCard(role),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard(this.role);

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final roles = context.watch<RolePermissionsProvider>();
    final tabs = const StaticRoleAccess().tabsFor(role);
    final fixed = [
      for (final t in tabs)
        if (!optionalTabs.contains(t.id)) t.label,
    ];
    return ReviewCard(
      icon: Icons.badge_outlined,
      title: role.label,
      subtitle: 'Her zaman açık: ${fixed.join(', ')}',
      children: [
        for (final r in _rights[role]!) InfoRow(Icons.check, r),
        for (final t in tabs)
          if (optionalTabs.contains(t.id))
            SwitchListTile(
              key: ValueKey('${role.name}-${t.id.name}'),
              contentPadding: EdgeInsets.zero,
              secondary: Icon(t.icon),
              title: Text('${t.label} menüsü'),
              value: roles.isVisible(role, t.id),
              onChanged: roles.busy
                  ? null
                  : (v) async {
                      final messenger = ScaffoldMessenger.of(context);
                      final error = await roles.setVisible(
                        context.read<AuthProvider>().profile,
                        role,
                        t.id,
                        v,
                      );
                      messenger
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(content: Text(error ?? 'Kaydedildi.')),
                        );
                    },
            ),
      ],
    );
  }
}
