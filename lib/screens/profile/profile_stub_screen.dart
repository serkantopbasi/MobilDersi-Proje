import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/empty_state.dart';

/// Geçici profil sayfası (profile-settings modülü gelene kadar):
/// ad, e-posta, rol ve çıkış.
class ProfileStubScreen extends StatelessWidget {
  const ProfileStubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: profile == null
          ? const EmptyState(
              icon: Icons.person_off_outlined, title: 'Profil bulunamadı.')
          : Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(profile.displayName,
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(profile.email),
                  const SizedBox(height: 8),
                  Chip(label: Text('Rol: ${profile.role.label}')),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: auth.signOut,
                    icon: const Icon(Icons.logout),
                    label: const Text('Çıkış yap'),
                  ),
                ],
              ),
            ),
    );
  }
}
