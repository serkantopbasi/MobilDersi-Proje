import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/geo.dart';
import '../models/claim_models.dart';
import '../providers/live_share_provider.dart';
import '../providers/location_provider.dart';
import 'claim_widgets.dart';
import 'error_banner.dart';

/// Teslim ekranındaki "Canlı konum" kartı (docs/prompts/location.md §8.4).
/// Yalnız `scheduled` teslimde ve katılımcıya gösterilir.
class LiveLocationCard extends StatelessWidget {
  const LiveLocationCard({super.key, required this.handover, this.now});

  final Handover handover;

  /// Testte sabit saat; null ise `DateTime.now()`.
  final DateTime? now;

  Future<void> _start(BuildContext context) async {
    final live = context.read<LiveShareProvider>();
    final ok = await confirmDialog(
      context,
      title: 'Konumunuz paylaşılsın mı?',
      message:
          'Konumunuz yalnızca bu teslimin diğer tarafıyla, en çok $liveShareMinutes dakika '
          'paylaşılır. İstediğiniz an durdurabilirsiniz. Uygulama arka plana giderse '
          'paylaşım durur.',
      action: 'Paylaş',
    );
    if (!ok) return;
    await live.startSharing(handover);
  }

  Future<void> _open(BuildContext context, GeoPos p) async {
    final service = context.read<LocationProvider>().service;
    final messenger = ScaffoldMessenger.of(context);
    if (!await service.openMaps(p)) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Harita açılamadı.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = context.watch<LiveShareProvider>();
    final myLoc = context.watch<LocationProvider>().lastFix;
    final theme = Theme.of(context);
    final t = now ?? DateTime.now();
    final peer = live.peerVisible() ? live.peer : null;
    final mine = live.myFix ?? myLoc;
    final dist = peer != null && mine != null
        ? distanceMeters(mine.pos, peer.pos)
        : null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.share_location, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Flexible(
                  child: Text('Canlı konum', style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (live.sharing) ...[
              Text('Paylaşılıyor · kalan ${live.remainingMinutes ?? 0} dk'),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: live.stopSharing,
                icon: const Icon(Icons.stop_circle_outlined),
                label: const Text('Durdur'),
              ),
            ] else
              FilledButton.tonalIcon(
                onPressed: live.busy ? null : () => _start(context),
                icon: live.busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
                label: const Text('Konumumu paylaş ($liveShareMinutes dk)'),
              ),
            const Divider(height: 24),
            if (peer == null)
              const Text('Karşı taraf konum paylaşmıyor.')
            else ...[
              Text(
                'Karşı tarafın konumu · ${agoText(peer.updatedAt ?? peer.startedAt, t)}',
              ),
              if (peer.isStale(t))
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Chip(
                    avatar: const Icon(Icons.history, size: 16),
                    label: const Text('Konum güncel değil'),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              if (dist != null) Text('Size yaklaşık ${formatDistance(dist)}'),
              TextButton.icon(
                onPressed: () => _open(context, peer.pos),
                icon: const Icon(Icons.map_outlined),
                label: const Text('Haritada aç'),
              ),
            ],
            if (live.error != null) ...[
              const SizedBox(height: 8),
              ErrorBanner(message: live.error!),
            ],
          ],
        ),
      ),
    );
  }
}
