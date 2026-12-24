import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/auth_shell.dart';

/// Engellenmiş hesap ekranı (S-04): gezinme yok, tek eylem çıkış.
class BlockedScreen extends StatelessWidget {
  const BlockedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    return AuthShell(
      icon: Icons.lock_outline,
      title: 'Hesabınız engellendi',
      subtitle: 'Hesabın yönetici tarafından durduruldu.',
      card: const Text(
        'Bu hesapla işlem yapamazsınız. Bir yanlışlık olduğunu '
        'düşünüyorsanız yönetici ile iletişime geçin.',
        textAlign: TextAlign.center,
      ),
      footer: [
        FilledButton(onPressed: auth.signOut, child: const Text('Çıkış yap')),
      ],
    );
  }
}
