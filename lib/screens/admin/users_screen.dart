import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/app_user.dart';
import '../../providers/admin_users_provider.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/admin_user_repository.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/review_card.dart';
import '../../widgets/role_guard.dart';

/// Kullanıcı yönetimi (yalnız admin) — docs/modules/admin.md §2.
class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kullanıcılar')),
    body: RoleGuard(
      allowed: const {UserRole.admin},
      child: ChangeNotifierProvider(
        create: (c) => AdminUsersProvider(c.read<AdminUserRepository>()),
        child: const _Body(),
      ),
    ),
  );
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final users = context.watch<AdminUsersProvider>();
    final me = context.watch<AuthProvider>().profile;
    final visible = users.visible;
    final all = users.role == null && !users.blockedOnly;

    Widget chip(String label, bool selected, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                onChanged: users.search,
                decoration: const InputDecoration(
                  hintText: 'Ad veya e-posta ara',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  chip('Tümü', all, users.filter),
                  for (final r in UserRole.values)
                    chip(r.label, users.role == r, () => users.filter(role: r)),
                  chip(
                    'Engelli',
                    users.blockedOnly,
                    () => users.filter(blockedOnly: true),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StateListBody(
                loading: users.loading,
                error: users.error,
                onRetry: users.retry,
                isEmpty: visible.isEmpty,
                emptyIcon: Icons.person_search_outlined,
                emptyTitle: 'Eşleşen kullanıcı yok.',
                children: [
                  for (final (i, u) in visible.indexed)
                    FadeSlideIn.staggered(
                      i,
                      key: ValueKey(u.uid),
                      child: _UserCard(user: u, me: me),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user, required this.me});

  final AppUser user;
  final AppUser? me;

  Future<void> _report(
    BuildContext context,
    Future<String?> Function() action,
    String done,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await action();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? done)));
  }

  Future<bool> _confirm(
    BuildContext context,
    String title,
    String message,
    String yes,
  ) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(yes),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _changeRole(BuildContext context) async {
    final users = context.read<AdminUsersProvider>();
    final role = await showDialog<UserRole>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Rol seç'),
        children: [
          for (final r in UserRole.values)
            ListTile(
              title: Text(r.label),
              trailing: r == user.role ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(c, r),
            ),
        ],
      ),
    );
    if (role == null || role == user.role || !context.mounted) return;
    final ok = await _confirm(
      context,
      'Rol değiştirilsin mi?',
      '${user.displayName}: ${user.role.label} → ${role.label}',
      'Değiştir',
    );
    if (!ok || !context.mounted) return;
    await _report(
      context,
      () => users.setRole(me, user, role),
      'Rol güncellendi.',
    );
  }

  Future<void> _toggleBlock(BuildContext context) async {
    final users = context.read<AdminUsersProvider>();
    final block = !user.isBlocked;
    final ok = await _confirm(
      context,
      block ? 'Hesap engellensin mi?' : 'Engel kaldırılsın mı?',
      block
          ? '${user.displayName} uygulamayı kullanamayacak.'
          : '${user.displayName} yeniden kullanabilecek.',
      block ? 'Engelle' : 'Kaldır',
    );
    if (!ok || !context.mounted) return;
    await _report(
      context,
      () => users.setBlocked(me, user, block),
      block ? 'Hesap engellendi.' : 'Engel kaldırıldı.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AdminUsersProvider>().busyUid != null;
    final self = user.uid == me?.uid;
    return ReviewCard(
      icon: user.isBlocked ? Icons.block : Icons.person_outline,
      tone: user.isBlocked ? ActionTone.accent : ActionTone.primary,
      title: user.displayName.isEmpty ? 'İsimsiz' : user.displayName,
      subtitle: user.email,
      actions: self
          ? const []
          : [
              OutlinedButton(
                onPressed: busy ? null : () => _toggleBlock(context),
                child: Text(user.isBlocked ? 'Engeli kaldır' : 'Engelle'),
              ),
              FilledButton(
                onPressed: busy ? null : () => _changeRole(context),
                child: const Text('Rolü değiştir'),
              ),
            ],
      children: [
        InfoRow(Icons.badge_outlined, user.role.label),
        if (user.isBlocked) const InfoRow(Icons.block, 'Engellenmiş hesap'),
        if (self) const InfoRow(Icons.info_outline, 'Bu senin hesabın.'),
      ],
    );
  }
}
