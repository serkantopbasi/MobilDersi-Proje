import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/geo.dart';
import '../providers/location_provider.dart';
import 'error_banner.dart';

/// İlana isteğe bağlı **yaklaşık** konum ekleme alanı (docs/prompts/location.md §8.1).
/// Konum yalnız düğmeye basılınca alınır ve ≈110 m'ye yuvarlanarak tutulur.
class LocationField extends StatelessWidget {
  const LocationField({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.isFound = false,
  });

  final GeoPos? value;
  final ValueChanged<GeoPos?> onChanged;
  final bool enabled;

  /// Bulunan eşyada kullanıcının kendi yerini işaretlememesi için ek uyarı.
  final bool isFound;

  Future<void> _use(BuildContext context) async {
    final loc = context.read<LocationProvider>();
    final ok = await loc.locate();
    if (ok && loc.lastFix != null) {
      onChanged(approximate(loc.lastFix!.pos));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<LocationProvider>();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Konum (isteğe bağlı)', style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(
          'Eşyanın kaybolduğu/bulunduğu yeri yaklaşık (~100 m) olarak ekleyebilirsiniz. '
          'Konum, ilanı gören herkese gösterilir; ilan yayından kalkınca silinir.'
          '${isFound ? ' Kendi evinizin/iş yerinizin konumunu işaretlemeyin.' : ''}',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        if (value != null)
          Row(
            children: [
              const Icon(Icons.place, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Yaklaşık konum eklendi: ${formatCoord(value!)}'),
              ),
              TextButton(
                onPressed: enabled ? () => onChanged(null) : null,
                child: const Text('Kaldır'),
              ),
            ],
          )
        else
          OutlinedButton.icon(
            onPressed: enabled && !loc.locating ? () => _use(context) : null,
            icon: loc.locating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            label: Text(loc.locating ? 'Konum alınıyor…' : 'Konumumu kullan'),
          ),
        if (loc.failureMessage != null) ...[
          const SizedBox(height: 8),
          ErrorBanner(message: loc.failureMessage!),
          if (loc.needsSettings)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: loc.service.openSettings,
                child: const Text("Ayarlar'ı aç"),
              ),
            ),
        ],
      ],
    );
  }
}
