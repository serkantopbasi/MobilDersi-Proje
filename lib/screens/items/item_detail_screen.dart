import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/item_validators.dart';
import '../../models/app_user.dart';
import '../../models/item.dart';
import '../../providers/auth_provider.dart';
import '../../providers/claims_provider.dart';
import '../../widgets/claim_widgets.dart';
import '../claims/claim_form_screen.dart';
import '../claims/claims_screen.dart';
import '../../providers/items_provider.dart';
import '../../providers/reference_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/guest_prompt.dart';
import '../../widgets/item_card.dart';
import '../../widgets/status_chip.dart';
import 'item_form_screen.dart';

/// İlan detayı (S-07). Eylemler role ve duruma göre gösterilir;
/// gerçek yetki `firestore.rules` içindedir.
class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ItemsProvider>();
    final item = items.byId(itemId);
    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('İlan')),
        body: const EmptyState(
          icon: Icons.search_off,
          title: 'İlan bulunamadı.',
        ),
      );
    }
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    final guest = profile == null && auth.isGuest;
    final ref = context.watch<ReferenceProvider>();
    final theme = Theme.of(context);
    final isOwner = profile != null && item.isOwnedBy(profile.uid);
    final isStaff =
        profile?.role == UserRole.moderator || profile?.role == UserRole.admin;
    final expired =
        item.status == ItemStatus.active && item.isExpired(DateTime.now());

    final claims = context.watch<ClaimsProvider>();
    final myClaim = claims.myClaimFor(item.id);
    final incomingForItem = [
      for (final c in claims.incomingClaims)
        if (c.itemId == item.id) c,
    ];
    final canClaim =
        profile != null &&
        profile.role != UserRole.viewer &&
        !isOwner &&
        item.type == ItemType.found &&
        item.status == ItemStatus.active &&
        !expired &&
        myClaim == null;

    final actions = <Widget>[
      if (guest &&
          item.type == ItemType.found &&
          item.status == ItemStatus.active)
        const GuestPrompt(
          message: 'Bu eşya seninle ilgiliyse talep etmek için giriş yap.',
        ),
      if (canClaim)
        FilledButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ClaimFormScreen(item: item),
            ),
          ),
          icon: const Icon(Icons.pan_tool_outlined),
          label: const Text('Bu benim'),
        ),
      if (myClaim != null && !isOwner)
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Talebiniz:'),
            ClaimStatusChip(myClaim.status),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ClaimsScreen()),
              ),
              child: const Text('Taleplerim'),
            ),
          ],
        ),
      if (isOwner && incomingForItem.isNotEmpty)
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ClaimsScreen(initialTab: 1),
            ),
          ),
          icon: const Icon(Icons.move_to_inbox_outlined),
          label: Text('Gelen talepler (${incomingForItem.length})'),
        ),
      if (isOwner &&
          (item.status == ItemStatus.pending ||
              item.status == ItemStatus.rejected)) ...[
        FilledButton.icon(
          onPressed: items.busy
              ? null
              : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ItemFormScreen(existing: item),
                  ),
                ),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Düzenle'),
        ),
        OutlinedButton.icon(
          onPressed: items.busy ? null : () => _delete(context, item),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Sil'),
        ),
      ],
      if (isOwner && item.status == ItemStatus.active)
        OutlinedButton.icon(
          onPressed: items.busy ? null : () => _close(context, item),
          icon: const Icon(Icons.lock_outline),
          label: const Text('İlanı kapat'),
        ),
      if (isStaff && item.status == ItemStatus.pending) ...[
        FilledButton.icon(
          onPressed: items.busy
              ? null
              : () => _approve(context, item, profile!.uid),
          icon: const Icon(Icons.check),
          label: const Text('Onayla'),
        ),
        OutlinedButton.icon(
          onPressed: items.busy
              ? null
              : () => _reject(context, item, profile!.uid),
          icon: const Icon(Icons.close),
          label: const Text('Reddet'),
        ),
      ],
    ];

    return Scaffold(
      appBar: AppBar(title: Text('${item.type.label} ilanı')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(label: Text(item.type.label)),
                  StatusChip(item.status, expired: expired),
                ],
              ),
              const SizedBox(height: AppSpacing.fieldGap),
              Semantics(
                header: true,
                child: Text(item.title, style: theme.textTheme.headlineSmall),
              ),
              if (item.status == ItemStatus.rejected &&
                  item.rejectionReason != null) ...[
                const SizedBox(height: AppSpacing.fieldGap),
                ErrorBanner(message: 'Ret gerekçesi: ${item.rejectionReason}'),
              ],
              if (items.error != null) ...[
                const SizedBox(height: AppSpacing.fieldGap),
                ErrorBanner(message: items.error!),
              ],
              const SizedBox(height: AppSpacing.fieldGap),
              _Row(Icons.category_outlined, 'Kategori', item.categoryName),
              _Row(
                Icons.place_outlined,
                'Konum',
                item.neighborhoodId == null
                    ? item.districtName
                    : '${item.districtName} / ${ref.neighborhoodName(item.neighborhoodId!)}',
              ),
              _Row(
                Icons.event_outlined,
                item.type == ItemType.lost
                    ? 'Kaybolma tarihi'
                    : 'Bulunma tarihi',
                formatDate(item.eventDate),
              ),
              if (item.currentLocationNote != null)
                _Row(
                  Icons.inventory_2_outlined,
                  'Eşya şu an',
                  item.currentLocationNote!,
                ),
              if (item.createdAt != null)
                _Row(
                  Icons.schedule,
                  'İlan tarihi',
                  formatDate(item.createdAt!),
                ),
              if (item.status == ItemStatus.active)
                _Row(
                  Icons.timer_outlined,
                  'Geçerlilik bitişi',
                  formatDate(item.expiresAt),
                ),
              const Divider(height: 32),
              Text(item.description, style: theme.textTheme.bodyLarge),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.toButton),
                for (final a in actions)
                  Padding(padding: const EdgeInsets.only(bottom: 8), child: a),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirm(
    BuildContext context,
    String title,
    String message,
    String action,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _delete(BuildContext context, Item item) async {
    final items = context.read<ItemsProvider>();
    if (!await _confirm(
      context,
      'İlan silinsin mi?',
      'Bu işlem geri alınamaz.',
      'Sil',
    )) {
      return;
    }
    final ok = await items.delete(item.id);
    if (ok && context.mounted) Navigator.of(context).pop();
  }

  Future<void> _close(BuildContext context, Item item) async {
    final items = context.read<ItemsProvider>();
    if (!await _confirm(
      context,
      'İlan kapatılsın mı?',
      'Kapatılan ilan yayından kalkar ve yeniden açılamaz.',
      'Kapat',
    )) {
      return;
    }
    await items.close(item.id);
  }

  Future<void> _approve(BuildContext context, Item item, String uid) async {
    final items = context.read<ItemsProvider>();
    final claims = context.read<ClaimsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await items.approve(item.id, uid);
    if (ok) {
      // En iyi çaba: eşleşme yazımı başarısız olsa da onay geri alınmaz.
      await claims.suggestFor(item, items.activeItems);
      messenger.showSnackBar(const SnackBar(content: Text('İlan onaylandı.')));
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _reject(BuildContext context, Item item, String uid) async {
    final items = context.read<ItemsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _ReasonDialog(),
    );
    if (reason == null) return;
    final ok = await items.reject(item.id, uid, reason);
    if (ok) {
      messenger.showSnackBar(const SnackBar(content: Text('İlan reddedildi.')));
      if (context.mounted) Navigator.of(context).pop();
    }
  }
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(text: value),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog();

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _key = GlobalKey<FormState>();
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Ret gerekçesi'),
    content: Form(
      key: _key,
      child: TextFormField(
        controller: _c,
        autofocus: true,
        maxLines: 3,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: const InputDecoration(
          labelText: 'Gerekçe (ilan sahibine gösterilir)',
        ),
        validator: validateRejectionReason,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Vazgeç'),
      ),
      FilledButton(
        onPressed: () {
          if (_key.currentState!.validate()) {
            Navigator.pop(context, _c.text);
          }
        },
        child: const Text('Reddet'),
      ),
    ],
  );
}
