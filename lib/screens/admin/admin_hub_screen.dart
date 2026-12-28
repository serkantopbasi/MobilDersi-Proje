import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/section_header.dart';
import '../moderation/moderation_screen.dart';
import '../reference/reference_management_screen.dart';
import 'audit_log_screen.dart';
import 'roles_screen.dart';
import 'settings_screen.dart';
import 'statistics_screen.dart';
import 'users_screen.dart';

/// Yönetim ana ekranı (admin sekmesi).
class AdminHubScreen extends StatelessWidget {
  const AdminHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.listGap);
    return Scaffold(
      appBar: AppBar(title: const Text('Yönetim')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.fieldGap),
            children: [
              const SectionHeader('İçerik'),
              ActionTile(
                icon: Icons.tune,
                title: 'Tanımlar',
                subtitle: 'Kategori, ilçe, mahalle',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ReferenceManagementScreen(),
                  ),
                ),
              ),
              gap,
              ActionTile(
                icon: Icons.group_outlined,
                title: 'Kullanıcılar',
                subtitle: 'Rol atama, engelleme',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const UsersScreen()),
                ),
              ),
              gap,
              ActionTile(
                icon: Icons.pending_actions_outlined,
                title: 'Onay bekleyen ilanlar',
                tone: ActionTone.accent,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ModerationScreen(),
                  ),
                ),
              ),
              gap,
              ActionTile(
                icon: Icons.bar_chart,
                title: 'Raporlar',
                tone: ActionTone.accent,
                subtitle: 'İlan sayıları, çözülme oranı, ilçeler',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const StatisticsScreen(),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sectionGap),
              const SectionHeader('Sistem'),
              ActionTile(
                icon: Icons.history,
                title: 'İşlem günlüğü',
                tone: ActionTone.neutral,
                subtitle: 'Kim, neyi, ne zaman yaptı',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AuditLogScreen(),
                  ),
                ),
              ),
              gap,
              ActionTile(
                icon: Icons.settings_outlined,
                title: 'Ayarlar',
                tone: ActionTone.neutral,
                subtitle: 'Süre, sınır ve eşikler',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                ),
              ),
              gap,
              ActionTile(
                icon: Icons.admin_panel_settings_outlined,
                title: 'Roller ve yetkiler',
                tone: ActionTone.neutral,
                subtitle: 'Rol bazında menüler',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const RolesScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
