import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import 'action_tile.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';

/// Misafire "Giriş yap / Kayıt ol" daveti. Şartname: `docs/prompts/guest-access.md` §4.4.
class GuestPrompt extends StatelessWidget {
  const GuestPrompt({
    super.key,
    this.title = 'Aramıza katıl',
    this.message = 'Talep açmak, ilan vermek ve mesajlaşmak için giriş yap.',
  });

  final String title;
  final String message;

  static void openLogin(BuildContext context) {
    context.read<AuthProvider>().clearError();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
  }

  static void openRegister(BuildContext context) {
    context.read<AuthProvider>().clearError();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const RegisterScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: Color.alphaBlend(
        scheme.primaryContainer.withValues(alpha: 0.35),
        scheme.surfaceContainerLowest,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.fieldGap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconBadge(
                  Icons.lock_open_outlined,
                  tone: ActionTone.accent,
                  size: 40,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        message,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => openLogin(context),
                    child: const Text('Giriş yap'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => openRegister(context),
                    child: const Text('Kayıt ol'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
