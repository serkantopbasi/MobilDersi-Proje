import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/claim_models.dart';
import '../providers/auth_provider.dart';
import '../providers/contact_share_provider.dart';
import '../repositories/contact_repository.dart';
import '../screens/profile/profile_edit_screen.dart';
import 'error_banner.dart';

/// Teslim ekranındaki "Telefon" kartı; yalnız katılımcıya ve açık teslimde
/// gösterilir (docs/modules/profile-settings.md §4).
class ContactCard extends StatelessWidget {
  const ContactCard({super.key, required this.handover});

  final Handover handover;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<ContactRepository?>();
    final uid = context.watch<AuthProvider>().profile?.uid;
    if (repo == null || uid == null) return const SizedBox.shrink();
    return ChangeNotifierProvider(
      key: ValueKey((handover.id, uid)),
      create: (_) => ContactShareProvider(
        repo,
        handoverId: handover.id,
        uid: uid,
        peerUid: uid == handover.finderId
            ? handover.ownerId
            : handover.finderId,
      ),
      child: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final contact = context.watch<ContactShareProvider>();
    final profile = context.watch<AuthProvider>().profile!;
    final theme = Theme.of(context);
    final phone = profile.phone;
    final allowed = profile.phoneVisible && phone.isNotEmpty;
    // Numara değiştiyse eski paylaşım karşı tarafça okunamaz: yeniden paylaşılır.
    final sharing = allowed && contact.mine == phone;
    final peer = contact.peer;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.call_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Flexible(
                  child: Text('Telefon', style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (contact.error != null) ...[
              ErrorBanner(message: contact.error!),
              const SizedBox(height: 8),
            ],
            if (peer == null)
              const Text('Karşı taraf henüz paylaşmadı.')
            else ...[
              SelectableText('Karşı taraf: $peer'),
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: peer));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Numara kopyalandı.')),
                  );
                },
                icon: const Icon(Icons.copy),
                label: const Text('Kopyala'),
              ),
            ],
            const SizedBox(height: 8),
            if (!allowed) ...[
              Text(
                'Numaranızı paylaşmak için profilde telefon ekleyip '
                '"Teslimde telefonumu paylaş" seçeneğini açın.',
                style: theme.textTheme.bodySmall,
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProfileEditScreen(profile: profile),
                  ),
                ),
                child: const Text('Profili düzenle'),
              ),
            ] else if (sharing) ...[
              Text('Numaranız paylaşılıyor: $phone'),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: contact.busy ? null : contact.stop,
                child: const Text('Paylaşımı durdur'),
              ),
            ] else
              FilledButton.tonal(
                onPressed: contact.busy ? null : () => contact.share(phone),
                child: const Text('Telefonumu paylaş'),
              ),
          ],
        ),
      ),
    );
  }
}
