import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';

/// Geçici ana sayfa: oturumun çalıştığını ve rolü gösterir.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kayıp Eşya Takip'),
        actions: [
          IconButton(
            tooltip: 'Çıkış yap',
            icon: const Icon(Icons.logout),
            onPressed: auth.signOut,
          ),
        ],
      ),
      body: Center(
        child: profile == null
            ? const Text('Profil bulunamadı.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Merhaba, ${profile.displayName}',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(profile.email),
                  const SizedBox(height: 8),
                  Chip(label: Text('Rol: ${profile.role.label}')),
                ],
              ),
      ),
    );
  }
}
