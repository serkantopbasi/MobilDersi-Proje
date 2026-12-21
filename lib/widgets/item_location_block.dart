import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/geo.dart';
import '../providers/location_provider.dart';

/// İlan detayında yaklaşık konum, uzaklık ve "Haritada aç" (docs/prompts/location.md §8.2).
/// Kullanıcının konumu otomatik alınmaz; "Uzaklığımı göster" ile istenir.
class ItemLocationBlock extends StatelessWidget {
  const ItemLocationBlock({super.key, required this.location});

  final GeoPos location;

  Future<void> _open(BuildContext context) async {
    final loc = context.read<LocationProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await loc.service.openMaps(location);
    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Harita açılamadı.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<LocationProvider>();
    final dist = loc.distanceTo(location);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.my_location, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(
                        text: 'Yaklaşık konum: ',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(text: formatCoord(location)),
                      if (dist != null)
                        TextSpan(text: ' · Size ${formatDistance(dist)}'),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: () => _open(context),
                icon: const Icon(Icons.map_outlined),
                label: const Text('Haritada aç'),
              ),
              if (dist == null)
                TextButton.icon(
                  onPressed: loc.locating ? null : loc.locate,
                  icon: const Icon(Icons.near_me_outlined),
                  label: Text(
                    loc.locating ? 'Konum alınıyor…' : 'Uzaklığımı göster',
                  ),
                ),
            ],
          ),
          if (loc.failureMessage != null)
            Text(
              loc.failureMessage!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
        ],
      ),
    );
  }
}
