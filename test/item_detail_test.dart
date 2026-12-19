import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/fake_reference_repository.dart';
import 'helpers/pump_app.dart';

FakeAuthProvider as(UserRole r) => FakeAuthProvider()..profile = testUser(role: r);

/// Detay ekranını başka bir ekrandan açar (pop davranışı gerçekçi olsun).
Future<(ItemsProvider, FakeItemRepository)> open(
  WidgetTester t,
  String id, {
  UserRole role = UserRole.user,
  List<Item> mine = const [],
  List<Item> active = const [],
  List<Item> pending = const [],
  double scale = 1,
}) async {
  t.view.physicalSize = const Size(800, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = FakeItemRepository(mine: mine, active: active, pending: pending);
  final staff = role == UserRole.moderator || role == UserRole.admin;
  final items = ItemsProvider(repo)..start('u1', isStaff: staff);
  final ref = ReferenceProvider(FakeReferenceRepository(
    districts: const [District(id: 'kale', name: 'Kale', isActive: true)],
    neighborhoods: const [
      Neighborhood(id: 'n1', name: 'Çarşı', districtId: 'kale', isActive: true)
    ],
  ))
    ..start();
  await t.pumpWidget(wrapAll(
      Builder(
          builder: (c) => Scaffold(
              body: TextButton(
                  onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(
                      builder: (_) => ItemDetailScreen(itemId: id))),
                  child: const Text('aç')))),
      as(role),
      ref: ref,
      items: items,
      textScale: scale));
  await t.pumpAndSettle();
  await t.tap(find.text('aç'));
  await t.pumpAndSettle();
  return (items, repo);
}

void main() {
  const actions = ['Düzenle', 'Sil', 'İlanı kapat', 'Onayla', 'Reddet'];
  void expectActions(List<String> shown) {
    for (final a in actions) {
      expect(find.text(a), shown.contains(a) ? findsOneWidget : findsNothing,
          reason: a);
    }
  }

  testWidgets('DT-1 sahibi, onay bekliyor: Düzenle + Sil', (t) async {
    await open(t, 'i1', mine: [testItem(status: ItemStatus.pending)]);
    expectActions(['Düzenle', 'Sil']);
  });

  testWidgets('DT-2 sahibi, reddedildi: gerekçe + Düzenle + Sil', (t) async {
    await open(t, 'i1',
        mine: [testItem(status: ItemStatus.rejected, rejectionReason: 'Fotoğraf eksik')]);
    expect(find.text('Ret gerekçesi: Fotoğraf eksik'), findsOneWidget);
    expectActions(['Düzenle', 'Sil']);
  });

  testWidgets('DT-3 sahibi, yayında: yalnız İlanı kapat', (t) async {
    await open(t, 'i1', mine: [testItem(status: ItemStatus.active)]);
    expectActions(['İlanı kapat']);
  });

  testWidgets('DT-4 sahibi, kapandı/eşleşti: eylem yok', (t) async {
    await open(t, 'i1', mine: [testItem(status: ItemStatus.closed)]);
    expectActions([]);
  });

  testWidgets('DT-5 başkasının yayındaki ilanı: eylem yok', (t) async {
    await open(t, 'i1', active: [testItem(createdBy: 'baska')]);
    expectActions([]);
  });

  testWidgets('DT-6 moderatör, başkasının bekleyen ilanı: Onayla + Reddet', (t) async {
    await open(t, 'i1',
        role: UserRole.moderator,
        pending: [testItem(status: ItemStatus.pending, createdBy: 'baska')]);
    expectActions(['Onayla', 'Reddet']);
  });

  testWidgets('DT-7 normal kullanıcı bekleyen ilanı onaylayamaz', (t) async {
    // Başkasının bekleyen ilanı zaten normal kullanıcıya hiç gelmez; yine de
    // elinde olsa eylem görünmez (kendisi sahibi olmadığı için).
    await open(t, 'i1', mine: [testItem(status: ItemStatus.pending, createdBy: 'baska')]);
    expectActions([]);
  });

  testWidgets('DT-8 ilan bulunamadı', (t) async {
    await open(t, 'yok');
    expect(find.text('İlan bulunamadı.'), findsOneWidget);
  });

  testWidgets('DT-9 alanlar: kayıp ilanı', (t) async {
    await open(t, 'i1',
        active: [testItem(neighborhoodId: 'n1', eventDate: DateTime(2026, 12, 10))]);
    expect(find.text('Siyah cüzdan'), findsOneWidget);
    expect(find.textContaining('Kaybolma tarihi'), findsOneWidget);
    expect(find.textContaining('10.12.2026'), findsOneWidget);
    expect(find.textContaining('Kale / Çarşı'), findsOneWidget);
    expect(find.textContaining('Geçerlilik bitişi'), findsOneWidget);
    expect(find.textContaining('Eşya şu an'), findsNothing);
  });

  testWidgets('DT-10 alanlar: bulunan ilanı notu gösterir', (t) async {
    await open(t, 'i1',
        active: [testItem(type: ItemType.found, note: 'Bende duruyor')]);
    expect(find.textContaining('Bulunma tarihi'), findsOneWidget);
    expect(find.textContaining('Bende duruyor'), findsOneWidget);
  });

  testWidgets('DT-11 onayla: repo çağrılır, bildirim, ekran kapanır', (t) async {
    final (_, repo) = await open(t, 'i1',
        role: UserRole.moderator,
        pending: [testItem(status: ItemStatus.pending, createdBy: 'baska')]);
    await t.tap(find.text('Onayla'));
    await t.pumpAndSettle();
    expect(repo.approved.single.$1, 'i1');
    expect(repo.approved.single.$2, 'u1');
    expect(find.text('İlan onaylandı.'), findsOneWidget);
    expect(find.byType(ItemDetailScreen), findsNothing);
  });

  testWidgets('DT-12 reddet: gerekçe zorunlu, geçerliyse repo çağrılır', (t) async {
    final (_, repo) = await open(t, 'i1',
        role: UserRole.admin,
        pending: [testItem(status: ItemStatus.pending, createdBy: 'baska')]);
    await t.tap(find.text('Reddet'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Reddet'));
    await t.pumpAndSettle();
    expect(find.text('Gerekçe gerekli.'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'ab');
    await t.tap(find.widgetWithText(FilledButton, 'Reddet'));
    await t.pumpAndSettle();
    expect(find.text('Gerekçe 3–300 karakter olmalı.'), findsOneWidget);
    expect(repo.rejected, isEmpty);
    await t.enterText(find.byType(TextFormField), 'Açıklama yetersiz');
    await t.tap(find.widgetWithText(FilledButton, 'Reddet'));
    await t.pumpAndSettle();
    expect(repo.rejected.single, ('i1', 'u1', 'Açıklama yetersiz'));
    expect(find.text('İlan reddedildi.'), findsOneWidget);
    expect(find.byType(ItemDetailScreen), findsNothing);
  });

  testWidgets('DT-13 reddet penceresinden vazgeçilirse repo çağrılmaz', (t) async {
    final (_, repo) = await open(t, 'i1',
        role: UserRole.moderator,
        pending: [testItem(status: ItemStatus.pending, createdBy: 'baska')]);
    await t.tap(find.text('Reddet'));
    await t.pumpAndSettle();
    await t.tap(find.text('Vazgeç'));
    await t.pumpAndSettle();
    expect(repo.rejected, isEmpty);
    expect(find.byType(ItemDetailScreen), findsOneWidget);
  });

  testWidgets('DT-14 sil: onay penceresi; vazgeçilirse silinmez', (t) async {
    final (_, repo) = await open(t, 'i1', mine: [testItem(status: ItemStatus.pending)]);
    await t.tap(find.text('Sil'));
    await t.pumpAndSettle();
    expect(find.text('İlan silinsin mi?'), findsOneWidget);
    await t.tap(find.text('Vazgeç'));
    await t.pumpAndSettle();
    expect(repo.deleted, isEmpty);
    await t.tap(find.text('Sil'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Sil'));
    await t.pumpAndSettle();
    expect(repo.deleted, ['i1']);
    expect(find.byType(ItemDetailScreen), findsNothing);
  });

  testWidgets('DT-15 kapat: onay penceresi sonrası repo çağrılır', (t) async {
    final (_, repo) = await open(t, 'i1', mine: [testItem(status: ItemStatus.active)]);
    await t.tap(find.text('İlanı kapat'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Kapat'));
    await t.pumpAndSettle();
    expect(repo.closed, ['i1']);
  });

  testWidgets('DT-16 yazma hatası: ekran açık kalır, hata bandı görünür', (t) async {
    final (items, repo) = await open(t, 'i1',
        role: UserRole.moderator,
        pending: [testItem(status: ItemStatus.pending, createdBy: 'baska')]);
    repo.writeError = FirebaseException(plugin: 'x', code: 'permission-denied');
    await t.tap(find.text('Onayla'));
    await t.pumpAndSettle();
    expect(items.error, 'Bu işlem için yetkiniz yok.');
    expect(find.text('Bu işlem için yetkiniz yok.'), findsOneWidget);
    expect(find.byType(ItemDetailScreen), findsOneWidget);
  });

  testWidgets('DT-17 yazı %200: taşma yok', (t) async {
    await open(t, 'i1', mine: [testItem(status: ItemStatus.pending)], scale: 2);
    expect(t.takeException(), isNull);
  });
}
