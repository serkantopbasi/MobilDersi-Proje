import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/privacy_notice.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/messages_provider.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/section_header.dart';
import '../claims/claims_screen.dart';
import '../items/my_items_screen.dart';
import '../messages/conversations_screen.dart';
import '../legal/privacy_screen.dart';
import 'delete_account_screen.dart';
import 'profile_edit_screen.dart';
import 'saved_searches_screen.dart';

/// Geçici profil sayfası (profile-settings modülü gelene kadar):
/// avatar, ad, e-posta, rol ve çıkış.
class ProfileStubScreen extends StatelessWidget {
  const ProfileStubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    final unread = context.watch<MessagesProvider?>()?.totalUnread ?? 0;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: profile == null
          ? const EmptyState(
              icon: Icons.person_off_outlined,
              title: 'Profil bulunamadı.',
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.contentMaxWidth,
                ),
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.fieldGap),
                  children: [
                    FadeSlideIn.staggered(
                      0,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusCard,
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              scheme.primary,
                              Color.alphaBlend(
                                Colors.black.withValues(alpha: 0.22),
                                scheme.primary,
                              ),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: scheme.primary.withValues(alpha: 0.28),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            ExcludeSemantics(
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: CircleAvatar(
                                  radius: 36,
                                  backgroundColor: scheme.primaryContainer,
                                  child: Text(
                                    _initial(profile.displayName),
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                          color: scheme.onPrimaryContainer,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              profile.displayName,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              profile.email,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: const Color(0xE6FFFFFF),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x33FFFFFF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Rol: ${profile.role.label}',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (profile.role != UserRole.viewer) ...[
                      const SizedBox(height: AppSpacing.sectionGap),
                      FadeSlideIn.staggered(
                        1,
                        child: Card(
                          child: Column(
                            children: [
                              ListTile(
                                leading: const IconBadge(
                                  Icons.inventory_2_outlined,
                                  tone: ActionTone.accent,
                                  size: 40,
                                ),
                                title: const Text('İlanlarım'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const MyItemsScreen(),
                                  ),
                                ),
                              ),
                              const Divider(height: 1),
                              ListTile(
                                leading: const IconBadge(
                                  Icons.forum_outlined,
                                  tone: ActionTone.primary,
                                  size: 40,
                                ),
                                title: const Text('Mesajlar'),
                                trailing: unread > 0
                                    ? Badge.count(count: unread)
                                    : const Icon(Icons.chevron_right),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const ConversationsScreen(),
                                  ),
                                ),
                              ),
                              const Divider(height: 1),
                              ListTile(
                                leading: const IconBadge(
                                  Icons.saved_search,
                                  tone: ActionTone.primary,
                                  size: 40,
                                ),
                                title: const Text('Kayıtlı aramalar'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const SavedSearchesScreen(),
                                  ),
                                ),
                              ),
                              const Divider(height: 1),
                              ListTile(
                                leading: const IconBadge(
                                  Icons.assignment_outlined,
                                  tone: ActionTone.neutral,
                                  size: 40,
                                ),
                                title: const Text('Talepler'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const ClaimsScreen(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    // Ad ve e-posta üst kartta; burada yalnız ek bilgiler gösterilir.
                    if (profile.districtId != null ||
                        profile.phone.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sectionGap),
                      FadeSlideIn.staggered(
                        2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SectionHeader('Hesap'),
                            Card(
                              child: Column(
                                children: [
                                  if (profile.districtId != null)
                                    _InfoRow(
                                      Icons.place_outlined,
                                      'İlçe',
                                      context
                                              .watch<ReferenceProvider?>()
                                              ?.districtName(
                                                profile.districtId!,
                                              ) ??
                                          '—',
                                    ),
                                  if (profile.districtId != null &&
                                      profile.phone.isNotEmpty)
                                    const Divider(),
                                  if (profile.phone.isNotEmpty)
                                    _InfoRow(
                                      Icons.phone_outlined,
                                      'Telefon',
                                      profile.phone,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (profile.role != UserRole.viewer) ...[
                      const SizedBox(height: AppSpacing.fieldGap),
                      FilledButton.tonalIcon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ProfileEditScreen(profile: profile),
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Profili düzenle'),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.fieldGap),
                    TextButton.icon(
                      onPressed: () => PrivacyScreen.open(context),
                      icon: const Icon(Icons.privacy_tip_outlined),
                      label: const Text(privacyTitle),
                    ),
                    // Yetkili hesap önce rolünü bıraktırır (docs/modules/account.md).
                    if (profile.role == UserRole.user)
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                DeleteAccountScreen(uid: profile.uid),
                          ),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.error,
                        ),
                        child: const Text('Hesabımı sil'),
                      ),
                    const SizedBox(height: AppSpacing.sectionGap),
                    OutlinedButton.icon(
                      onPressed: auth.signOut,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scheme.error,
                      ),
                      icon: const Icon(Icons.logout),
                      label: const Text('Çıkış yap'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  static String _initial(String name) {
    final t = name.trim();
    return t.isEmpty ? '?' : t.characters.first.toUpperCase();
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(value, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
