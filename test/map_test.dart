import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/geo.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/screens/items/item_map_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  testWidgets('HR-T1 yalnız konumlu ilan işaretlenir, sayı yazılır', (t) async {
    final items = ItemsProvider(
      FakeItemRepository(
        active: [
          testItem(
            id: 'a',
            title: 'Konumlu',
            location: const GeoPos(38.355, 38.31),
          ),
          testItem(id: 'b', title: 'Konumsuz'),
        ],
      ),
    )..start('u1', isStaff: false);
    await t.pumpWidget(
      wrapAll(
        const ItemMapScreen(showTiles: false),
        FakeAuthProvider()..profile = testUser(),
        items: items,
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('1 ilan haritada · 1 ilanda konum yok'), findsOneWidget);
    expect(find.byIcon(Icons.location_on), findsOneWidget);
    expect(find.byTooltip('${ItemType.lost.label}: Konumlu'), findsOneWidget);
    expect(find.text('© OpenStreetMap katkıcıları'), findsOneWidget);
  });
}
