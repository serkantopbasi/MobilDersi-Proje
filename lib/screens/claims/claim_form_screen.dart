import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/claim_validators.dart';
import '../../models/item.dart';
import '../../providers/auth_provider.dart';
import '../../providers/claims_provider.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/item_card.dart';
import 'claims_screen.dart';

/// Talep oluştur (S-14): kanıt formu.
class ClaimFormScreen extends StatefulWidget {
  const ClaimFormScreen({super.key, required this.item});

  final Item item;

  @override
  State<ClaimFormScreen> createState() => _ClaimFormScreenState();
}

class _ClaimFormScreenState extends State<ClaimFormScreen> {
  final _key = GlobalKey<FormState>();
  final _evidence = TextEditingController();

  @override
  void dispose() {
    _evidence.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_key.currentState!.validate()) return;
    final claims = context.read<ClaimsProvider>();
    final name = context.read<AuthProvider>().profile?.displayName ?? '';
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await claims.createClaim(
      widget.item,
      _evidence.text,
      claimantName: name,
    );
    if (!ok || !mounted) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Talebiniz gönderildi.')),
    );
    nav.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const ClaimsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final claims = context.watch<ClaimsProvider>();
    final theme = Theme.of(context);
    final item = widget.item;
    return Scaffold(
      appBar: AppBar(title: const Text('Talep oluştur')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: Form(
            key: _key,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                FadeSlideIn.staggered(
                  0,
                  child: Card(
                    child: ListTile(
                      leading: const IconBadge(
                        Icons.inventory_2_outlined,
                        size: 40,
                      ),
                      title: Text(item.title),
                      subtitle: Text(
                        '${item.districtName} · ${formatDate(item.eventDate)}',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.fieldGap),
                FadeSlideIn.staggered(
                  1,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(AppSpacing.radius),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: 20,
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Eşyanın yalnızca sahibinin bileceği bir özelliğini yazın. '
                            'Kimlik, kart, IBAN veya telefon numarası yazmayın.',
                            style: TextStyle(
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.fieldGap),
                TextFormField(
                  controller: _evidence,
                  enabled: !claims.busy,
                  maxLines: 5,
                  maxLength: 500,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  decoration: const InputDecoration(
                    labelText: 'Kanıt (ayırt edici özellik)',
                    alignLabelWithHint: true,
                  ),
                  validator: validateEvidence,
                ),
                if (claims.error != null) ...[
                  const SizedBox(height: AppSpacing.toBanner),
                  ErrorBanner(message: claims.error!),
                ],
                const SizedBox(height: AppSpacing.toButton),
                FilledButton.icon(
                  onPressed: claims.busy ? null : _submit,
                  icon: claims.busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_outlined),
                  label: const Text('Talebi gönder'),
                ),
                const SizedBox(height: 8),
                Text(
                  'Talebin moderatör kararına sunulur.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
