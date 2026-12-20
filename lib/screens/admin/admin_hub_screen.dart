import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/section_header.dart';
import '../moderation/moderation_screen.dart';
import '../reference/reference_management_screen.dart';

/// Yönetim ana ekranı (admin sekmesi). Hazır olmayan bölümler "yakında" gösterir.
class AdminHubScreen extends StatelessWidget {
  const AdminHubScreen({super.key});

  static const _soon = [
    (Icons.group_outlined, 'Kullanıcılar'),
    (Icons.admin_panel_settings_outlined, 'Roller ve yetkiler'),
    (Icons.bar_chart, 'Raporlar'),
    (Icons.history, 'İşlem günlüğü'),
    (Icons.settings_outlined, 'Ayarlar'),
  ];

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
                icon: Icons.pending_actions_outlined,
                title: 'Onay bekleyen ilanlar',
                tone: ActionTone.accent,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ModerationScreen(),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sectionGap),
              const SectionHeader('Yakında'),
              for (final (icon, title) in _soon) ...[
                ActionTile(
                  icon: icon,
                  title: title,
                  tone: ActionTone.neutral,
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Bu bölüm yakında eklenecek.'),
                    ),
                  ),
                ),
                gap,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
