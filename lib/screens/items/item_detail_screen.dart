import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/category_icons.dart';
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
import '../../providers/reports_provider.dart';
import '../../services/share_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/guest_prompt.dart';
import '../../widgets/item_card.dart';
import '../../widgets/item_location_block.dart';
import '../../widgets/item_photo_gallery.dart';
import '../../widgets/item_resolver.dart';
import '../../providers/favorites_provider.dart';
import '../../widgets/status_chip.dart';
import 'item_form_screen.dart';
import 'report_dialog.dart';

/// İlan detayı (S-07). Eylemler role ve duruma göre gösterilir;
/// gerçek yetki `firestore.rules` içindedir.
class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context) {
    final cached = context.watch<ItemsProvider>().byId(itemId);
    if (cached != null) return _detail(context, cached);
    // Sayfalı listede olmayan ilan (bildirim, favori, talep bağlantısı).
    return ItemResolver(
      itemId: itemId,
      builder: (context, item, waiting) => item != null
          ? _detail(context, item)
          : Scaffold(
              appBar: AppBar(title: const Text('İlan')),
              body: waiting
                  ? const Center(child: CircularProgressIndicator())
                  : const EmptyState(
                      icon: Icons.search_off,
                      title: 'İlan bulunamadı.',
                    ),
            ),
    );
  }

  Widget _detail(BuildContext context, Item item) {
    final items = context.watch<ItemsProvider>();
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

    final reports = context.read<ReportsProvider?>();
    final favorites = context.watch<FavoritesProvider?>();
    final canReport =
        reports != null &&
        profile != null &&
        profile.role != UserRole.viewer &&
        !isOwner &&
        item.status == ItemStatus.active;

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
      if (isOwner && expired)
        FilledButton.icon(
          onPressed: items.busy ? null : () => _renew(context, item),
          icon: const Icon(Icons.refresh),
          label: const Text('Yeniden yayınla'),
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
      if (isStaff && !isOwner && item.status == ItemStatus.active)
        OutlinedButton.icon(
          onPressed: items.busy
              ? null
              : () => _remove(context, item, profile!.uid),
          style: OutlinedButton.styleFrom(
            foregroundColor: theme.colorScheme.error,
          ),
          icon: const Icon(Icons.block),
          label: const Text('Yayından kaldır'),
        ),
      if (canReport)
        TextButton.icon(
          onPressed: () => showReportDialog(context, reports, item.id),
          icon: const Icon(Icons.flag_outlined),
          label: const Text('Şikayet et'),
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('${item.type.label} ilanı'),
        actions: [
          if (item.status == ItemStatus.active)
            Builder(
              builder: (button) => IconButton(
                tooltip: 'Paylaş',
                icon: const Icon(Icons.share_outlined),
                onPressed: () {
                  final box = button.findRenderObject() as RenderBox?;
                  (button.read<TextSharer?>() ?? systemShare)(
                    itemShareText(item),
                    box == null ? null : box.localToGlobal(Offset.zero) & box.size,
                  );
                },
              ),
            ),
          // Yalnız yayındaki başka birinin ilanı eklenir; eklenen çıkarılabilir.
          if (favorites != null &&
              profile != null &&
              profile.role != UserRole.viewer &&
              !isOwner &&
              (item.status == ItemStatus.active || favorites.contains(item.id)))
            IconButton(
              tooltip: favorites.contains(item.id)
                  ? 'Favorilerden çıkar'
                  : 'Favorilere ekle',
              icon: Icon(
                favorites.contains(item.id)
                    ? Icons.favorite
                    : Icons.favorite_border,
              ),
              onPressed: favorites.busy
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final error = await favorites.toggle(item.id);
                      if (error != null) {
                        messenger.showSnackBar(SnackBar(content: Text(error)));
                      }
                    },
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              FadeSlideIn.staggered(
                0,
                child: _HeaderCard(
                  item: item,
                  iconKey: ref.categoryIconKey(item.categoryId),
                ),
              ),
              const SizedBox(height: 12),
              if (item.photoCount > 0)
                ItemPhotoGallery(itemId: item.id, count: item.photoCount),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(label: Text(item.type.label)),
                  StatusChip(item.status, expired: expired),
                ],
              ),
              if ((item.status == ItemStatus.rejected ||
                      item.status == ItemStatus.removed) &&
                  item.rejectionReason != null) ...[
                const SizedBox(height: AppSpacing.fieldGap),
                ErrorBanner(
                  message: item.status == ItemStatus.rejected
                      ? 'Ret gerekçesi: ${item.rejectionReason}'
                      : 'Kaldırma gerekçesi: ${item.rejectionReason}',
                ),
              ],
              if (items.error != null) ...[
                const SizedBox(height: AppSpacing.fieldGap),
                ErrorBanner(message: items.error!),
              ],
              const SizedBox(height: AppSpacing.fieldGap),
              FadeSlideIn.staggered(
                1,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.fieldGap),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Row(
                          Icons.category_outlined,
                          'Kategori',
                          item.categoryName,
                        ),
                        _Row(
                          Icons.place_outlined,
                          'Konum',
                          item.neighborhoodId == null
                              ? item.districtName
                              : '${item.districtName} / ${ref.neighborhoodName(item.neighborhoodId!)}',
                        ),
                        if (item.location != null)
                          ItemLocationBlock(location: item.location!),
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
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.fieldGap),
              FadeSlideIn.staggered(
                2,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.fieldGap),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.notes_outlined,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Açıklama',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.description,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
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

  Future<void> _renew(BuildContext context, Item item) async {
    final items = context.read<ItemsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    if (!await _confirm(
      context,
      'İlan yeniden yayınlansın mı?',
      'İlan moderatör onayından sonra tekrar yayına girer.',
      'Onaya gönder',
    )) {
      return;
    }
    final ok = await items.renew(item);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'İlanınız onaya gönderildi.' : items.error ?? 'Gönderilemedi.',
        ),
      ),
    );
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
      await claims.suggestFor(item, await items.allActive());
      messenger.showSnackBar(const SnackBar(content: Text('İlan onaylandı.')));
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _remove(BuildContext context, Item item, String uid) async {
    final items = context.read<ItemsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final reason = await showDialog<String>(
      context: context,
      builder: (_) =>
          const _ReasonDialog(title: 'Yayından kaldır', action: 'Kaldır'),
    );
    if (reason == null) return;
    final ok = await items.remove(item.id, uid, reason);
    if (ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('İlan yayından kaldırıldı.')),
      );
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

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.item, required this.iconKey});

  final Item item;
  final String? iconKey;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lost = item.type == ItemType.lost;
    final base = lost ? scheme.tertiary : scheme.primary;
    final dark = Color.alphaBlend(Colors.black.withValues(alpha: 0.22), base);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, dark],
        ),
        boxShadow: [
          BoxShadow(
            color: base.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: Color(0x2EFFFFFF),
                shape: BoxShape.circle,
              ),
              child: Icon(
                categoryIcon(iconKey ?? 'other'),
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                item.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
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
  const _ReasonDialog({this.title = 'Ret gerekçesi', this.action = 'Reddet'});

  final String title;
  final String action;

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
    title: Text(widget.title),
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
        child: Text(widget.action),
      ),
    ],
  );
}
