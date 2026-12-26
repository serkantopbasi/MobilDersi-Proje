import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/item_stats.dart';
import 'package:mobil_ders_projesi/providers/stats_provider.dart';
import 'package:mobil_ders_projesi/repositories/stats_repository.dart';
import 'package:mobil_ders_projesi/screens/admin/admin_hub_screen.dart';
import 'package:mobil_ders_projesi/screens/admin/statistics_screen.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

class FakeStats implements StatsRepository {
  FakeStats([this.items = const []]);

  List<Item> items;
  bool fail = false;

  @override
  Future<List<Item>> fetchAllItems() async {
    if (fail) throw Exception('x');
    return items;
  }
}

final _now = DateTime(2026, 12, 25);

Item _item(
  String id,
  ItemType type,
  ItemStatus status, {
  String district = 'Kale',
  DateTime? expiresAt,
}) => testItem(
  id: id,
  type: type,
  status: status,
  districtId: district,
  districtName: district,
  expiresAt: expiresAt ?? DateTime(2027, 2),
);

List<Item> _items() => [
  _item('1', ItemType.found, ItemStatus.returned, district: 'Yeşilyurt'),
  _item('2', ItemType.found, ItemStatus.active, district: 'Yeşilyurt'),
  _item('3', ItemType.found, ItemStatus.pending),
  _item('4', ItemType.found, ItemStatus.rejected, district: 'Battalgazi'),
  _item('5', ItemType.lost, ItemStatus.active, expiresAt: DateTime(2026, 12)),
  _item('6', ItemType.lost, ItemStatus.active, district: 'Yeşilyurt'),
];

Future<void> _pump(
  WidgetTester t,
  FakeStats repo, {
  Widget home = const StatisticsScreen(),
  UserRole role = UserRole.admin,
  double scale = 1,
  Size size = const Size(800, 2400),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    Provider<StatsRepository>.value(
      value: repo,
      child: wrap(
        home,
        FakeAuthProvider()..profile = testUser(role: role),
        textScale: scale,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('RS-1 sayımlar; süresi geçen yayın "Süresi doldu"', () {
    final s = ItemStats.from(_items(), _now);
    expect((s.total, s.lost, s.found), (6, 2, 4));
    expect(s.count(ItemStatus.active), 2);
    expect(s.count(ItemStatus.expired), 1);
    expect(s.publishedFound, 2);
  });

  test('RS-2 çözülme oranı; payda yoksa null', () {
    expect(ItemStats.from(_items(), _now).resolutionRate, 0.5);
    expect(
      ItemStats.from([
        _item('1', ItemType.lost, ItemStatus.active),
        _item('2', ItemType.found, ItemStatus.pending),
      ], _now).resolutionRate,
      isNull,
    );
  });

  test('RS-3 dağılım çoktan aza, eşitlikte Türkçe ada göre', () {
    final s = ItemStats.from(_items(), _now);
    expect(
      [for (final g in s.districts) g.name],
      ['Yeşilyurt', 'Kale', 'Battalgazi'],
    );
    expect((s.districts.first.lost, s.districts.first.found), (1, 2));
    final tie = ItemStats.from([
      _item('1', ItemType.lost, ItemStatus.active, district: 'Darende'),
      _item('2', ItemType.lost, ItemStatus.active, district: 'Akçadağ'),
    ], _now);
    expect([for (final g in tie.districts) g.name], ['Akçadağ', 'Darende']);
  });

  test(
    'RS-4 sağlayıcı: hata, yeniden deneme, başarısız yenilemede eski rapor',
    () async {
      final repo = FakeStats(_items())..fail = true;
      final p = StatsProvider(repo, now: () => _now);
      await Future<void>.delayed(Duration.zero);
      expect(
        (p.loading, p.error, p.stats),
        (false, 'Raporlar yüklenemedi.', null),
      );
      repo.fail = false;
      await p.load();
      expect((p.error, p.stats!.total), (null, 6));
      repo.fail = true;
      await p.load();
      expect((p.error != null, p.stats!.total), (true, 6));
      p.dispose();
    },
  );

  testWidgets('RS-5 ekran içeriği', (t) async {
    await _pump(t, FakeStats(_items()));
    expect(find.text('%50'), findsOneWidget);
    expect(
      find.text('1 / 2 bulunan ilan sahibine teslim edildi'),
      findsOneWidget,
    );
    expect(find.text('İlçe dağılımı'), findsOneWidget);
    expect(find.text('1 kayıp · 2 bulunan'), findsOneWidget);
    expect(find.text('Onay bekliyor'), findsOneWidget);
  });

  testWidgets('RS-6 boş ve hata durumu', (t) async {
    await _pump(t, FakeStats());
    expect(find.text('Henüz ilan yok.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    final repo = FakeStats(_items())..fail = true;
    await _pump(t, repo);
    expect(find.text('Raporlar yüklenemedi.'), findsOneWidget);
    repo.fail = false;
    await t.tap(find.text('Yeniden dene'));
    await t.pumpAndSettle();
    expect(find.text('%50'), findsOneWidget);
  });

  testWidgets('RS-7 yönetici olmayan göremez', (t) async {
    await _pump(t, FakeStats(_items()), role: UserRole.moderator);
    expect(find.text('Bu sayfaya erişim izniniz yok.'), findsOneWidget);
  });

  testWidgets('RS-8 küçük ekran ×2 taşma yok', (t) async {
    await _pump(t, FakeStats(_items()), scale: 2, size: const Size(320, 568));
    await t.drag(find.byType(ListView), const Offset(0, -3000));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('RS-9 Yönetim ekranındaki "Raporlar" ekranı açar', (t) async {
    await _pump(t, FakeStats(), home: const AdminHubScreen());
    await t.tap(find.text('Raporlar'));
    await t.pumpAndSettle();
    expect(find.byType(StatisticsScreen), findsOneWidget);
  });
}
