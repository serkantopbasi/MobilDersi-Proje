import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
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
    return Scaffold(
      appBar: AppBar(title: const Text('Yönetim')),
      body: Center(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.fieldGap),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.tune),
                  title: const Text('Tanımlar'),
                  subtitle: const Text('Kategori, ilçe, mahalle'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const ReferenceManagementScreen())),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.pending_actions_outlined),
                  title: const Text('Onay bekleyen ilanlar'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const ModerationScreen())),
                ),
              ),
              for (final (icon, title) in _soon)
                Card(
                  child: ListTile(
                    leading: Icon(icon),
                    title: Text(title),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Bu bölüm yakında eklenecek.'))),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
