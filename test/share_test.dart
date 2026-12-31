import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';
import 'package:mobil_ders_projesi/services/share_service.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  test('PY-T1 metin açıklama ve konum içermez', () {
    final item = testItem(title: 'Siyah cüzdan', description: 'gizli ayrıntı');
    final text = itemShareText(item);
    expect(text, contains('Siyah cüzdan'));
    expect(text, contains(item.districtName));
    expect(text, isNot(contains('gizli ayrıntı')));
    expect(item.type, ItemType.lost);
    expect(text, startsWith(ItemType.lost.label));
  });

  testWidgets('PY-T2 yayındaki ilanda Paylaş metni gönderir', (t) async {
    final shared = <String>[];
    final items = ItemsProvider(
      FakeItemRepository(active: [testItem(id: 'a', createdBy: 'u2')]),
    )..start('u1', isStaff: false);
    await t.pumpWidget(
      Provider<TextSharer?>.value(
        value: (text, _) async => shared.add(text),
        child: wrapAll(
          const ItemDetailScreen(itemId: 'a'),
          FakeAuthProvider()..profile = testUser(),
          items: items,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Paylaş'));
    expect(shared.single, contains('Bulan Var'));
  });
}
