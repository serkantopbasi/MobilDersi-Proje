import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../models/item.dart';
import '../../providers/items_provider.dart';
import 'item_detail_screen.dart';

/// Konumlu ilanların haritası (docs/modules/location.md "Harita görünümü").
class ItemMapScreen extends StatelessWidget {
  const ItemMapScreen({super.key, this.showTiles = true});

  /// Testlerde ağ isteği olmasın diye kapatılır.
  final bool showTiles;

  static const _malatya = LatLng(38.355, 38.31);

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ItemsProvider>();
    final all = [
      ...items.filtered(ItemType.lost),
      ...items.filtered(ItemType.found),
    ];
    final located = [
      for (final i in all)
        if (i.location != null) i,
    ];
    final scheme = Theme.of(context).colorScheme;
    final missing = all.length - located.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Harita')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              '${located.length} ilan haritada'
              '${missing > 0 ? ' · $missing ilanda konum yok' : ''}',
            ),
          ),
          Expanded(
            child: FlutterMap(
              options: const MapOptions(
                initialCenter: _malatya,
                initialZoom: 11,
              ),
              children: [
                if (showTiles)
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.serkantopbasi.mobilders',
                  ),
                MarkerLayer(
                  markers: [
                    for (final i in located)
                      Marker(
                        point: LatLng(i.location!.lat, i.location!.lng),
                        width: 48,
                        height: 48,
                        alignment: Alignment.topCenter,
                        child: IconButton(
                          tooltip: '${i.type.label}: ${i.title}',
                          padding: EdgeInsets.zero,
                          iconSize: 40,
                          color: i.type == ItemType.lost
                              ? scheme.error
                              : scheme.primary,
                          icon: const Icon(Icons.location_on),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ItemDetailScreen(itemId: i.id),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const Align(
                  alignment: Alignment.bottomRight,
                  child: ColoredBox(
                    color: Color(0xCCFFFFFF),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Text(
                        '© OpenStreetMap katkıcıları',
                        style: TextStyle(fontSize: 11, color: Colors.black87),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
