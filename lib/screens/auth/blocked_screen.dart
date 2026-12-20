import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/empty_state.dart';

/// Engellenmiş hesap ekranı (S-04): gezinme yok, tek eylem çıkış.
class BlockedScreen extends StatelessWidget {
  const BlockedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    return Scaffold(
      body: SafeArea(
        child: EmptyState(
          icon: Icons.lock_outline,
          title: 'Hesabınız engellendi',
          message:
              'Bu hesapla işlem yapamazsınız. Bir yanlışlık olduğunu '
              'düşünüyorsanız yönetici ile iletişime geçin.',
          actionLabel: 'Çıkış yap',
          onAction: auth.signOut,
        ),
      ),
    );
  }
}
