import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/privacy_notice.dart';

/// KVKK aydınlatma metni; girişsiz de açılır (docs/modules/privacy.md §1).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const PrivacyScreen()));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text(privacyTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.contentMaxWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.fieldGap),
              children: [
                for (final (title, body) in privacySections) ...[
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(body, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: AppSpacing.sectionGap),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
