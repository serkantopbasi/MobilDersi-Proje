import 'package:flutter/material.dart';

import '../core/validators.dart';

/// Şifre gücü göstergesi. Şifre boşken görünmez. Yalnızca öneridir.
/// Şartname: `docs/prompts/register-screen.md` §4.4.
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final strength = passwordStrength(password);
    final (value, color) = switch (strength) {
      PasswordStrength.weak => (1 / 3, scheme.error),
      PasswordStrength.medium => (2 / 3, scheme.tertiary),
      PasswordStrength.strong => (1.0, scheme.primary),
    };
    final label = 'Şifre gücü: ${strength.label}';
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 6,
                color: color,
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
