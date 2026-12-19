import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/screens/items/item_form_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/fake_reference_repository.dart';
import 'helpers/pump_app.dart';

FakeAuthProvider as(UserRole r) => FakeAuthProvider()..profile = testUser(role: r);

FakeReferenceRepository fullRefs() => FakeReferenceRepository(
      categories: const [
        ItemCategory(id: 'cuzdan', name: 'Cüzdan', icon: 'wallet', order: 1, isActive: true),
        ItemCategory(id: 'telefon', name: 'Telefon', icon: 'phone', order: 2, isActive: true),
      ],
      districts: const [
        District(id: 'kale', name: 'Kale', isActive: true),
        District(id: 'yesil', name: 'Yeşilyurt', isActive: true),
      ],
      neighborhoods: const [
        Neighborhood(id: 'n1', name: 'Çarşı', districtId: 'kale', isActive: true),
      ],
    );

Future<FakeItemRepository> pumpForm(
  WidgetTester t, {
  Item? existing,
  FakeReferenceRepository? refs,
  FakeItemRepository? repo,
  double scale = 1,
}) async {
  t.view.physicalSize = const Size(800, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final r = repo ?? FakeItemRepository();
  final items = ItemsProvider(r)..start('u1', isStaff: false);
  final ref = ReferenceProvider(refs ?? fullRefs())..start();
  final Widget home = existing == null
      ? const ItemFormScreen()
      : Builder(
          builder: (c) => Scaffold(
              body: TextButton(
                  onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(
                      builder: (_) => ItemFormScreen(existing: existing))),
                  child: const Text('aç'))));
  await t.pumpWidget(
      wrapAll(home, as(UserRole.user), ref: ref, items: items, textScale: scale));
  await t.pumpAndSettle();
  if (existing != null) {
    await t.tap(find.text('aç'));
    await t.pumpAndSettle();
  }
  return r;
}

Future<void> pick(WidgetTester t, String dropdownLabel, String option) async {
  await t.tap(find.widgetWithText(DropdownButtonFormField<String>, dropdownLabel));
  await t.pumpAndSettle();
  await t.tap(find.text(option).last);
  await t.pumpAndSettle();
}

Future<void> fill(WidgetTester t, {String title = 'Siyah cüzdan', String desc = 'Siyah deri cüzdan, içinde kartlar var.'}) async {
  await t.enterText(find.widgetWithText(TextFormField, 'Başlık'), title);
  await t.enterText(find.widgetWithText(TextFormField, 'Açıklama'), desc);
  await t.pump();
}

void main() {
  testWidgets('IF-1 tanım yoksa açıklayıcı durum', (t) async {
    await pumpForm(t, refs: FakeReferenceRepository());
    expect(find.text('İlan vermek için tanımlar gerekli.'), findsOneWidget);
    expect(find.text('Onaya gönder'), findsNothing);
  });

  testWidgets('IF-2 uyarı kutusu görünür', (t) async {
    await pumpForm(t);
    expect(find.textContaining('telefon numarası yazmayın'), findsOneWidget);
  });

  testWidgets('IF-3 boş gönder: hatalar, istek yok', (t) async {
    final repo = await pumpForm(t);
    await t.tap(find.text('Onaya gönder'));
    await t.pumpAndSettle();
    expect(find.text('Başlık gerekli.'), findsOneWidget);
    expect(find.text('Açıklama gerekli.'), findsOneWidget);
    expect(find.text('Kategori seçin.'), findsOneWidget);
    expect(find.text('İlçe seçin.'), findsOneWidget);
    expect(repo.created, isEmpty);
  });

  testWidgets('IF-4 Buldum seçilince konum notu alanı çıkar', (t) async {
    await pumpForm(t);
    expect(find.textContaining('Eşya şu an nerede'), findsNothing);
    await t.tap(find.text('Buldum'));
    await t.pumpAndSettle();
    expect(find.textContaining('Eşya şu an nerede'), findsOneWidget);
    expect(find.text('Bulunma tarihi'), findsOneWidget);
    await t.tap(find.text('Kaybettim'));
    await t.pumpAndSettle();
    expect(find.textContaining('Eşya şu an nerede'), findsNothing);
  });

  testWidgets('IF-5 mahalle yalnız mahallesi olan ilçede çıkar; ilçe değişince sıfırlanır', (t) async {
    await pumpForm(t);
    expect(find.text('Mahalle (isteğe bağlı)'), findsNothing);
    await pick(t, 'İlçe', 'Kale');
    expect(find.text('Mahalle (isteğe bağlı)'), findsOneWidget);
    await t.tap(find.widgetWithText(DropdownButtonFormField<String?>, 'Mahalle (isteğe bağlı)'));
    await t.pumpAndSettle();
    await t.tap(find.text('Çarşı').last);
    await t.pumpAndSettle();
    await pick(t, 'İlçe', 'Yeşilyurt');
    expect(find.text('Mahalle (isteğe bağlı)'), findsNothing);
  });

  testWidgets('IF-6 hassas veri: açıklamada telefon reddedilir', (t) async {
    final repo = await pumpForm(t);
    await pick(t, 'Kategori', 'Cüzdan');
    await pick(t, 'İlçe', 'Kale');
    await fill(t, desc: 'Bulursanız 0532 123 45 67 arayın lütfen');
    await t.tap(find.text('Onaya gönder'));
    await t.pumpAndSettle();
    expect(find.text('Kimlik, kart, IBAN veya telefon numarası yazmayın.'), findsWidgets);
    expect(repo.created, isEmpty);
  });

  testWidgets('IF-7 geçerli gönderim: taslak doğru, bildirim, form temizlenir', (t) async {
    final repo = await pumpForm(t);
    await pick(t, 'Kategori', 'Cüzdan');
    await pick(t, 'İlçe', 'Kale');
    await fill(t, title: '  Siyah   cüzdan ');
    await t.tap(find.text('Onaya gönder'));
    await t.pumpAndSettle();
    final (d, uid, _, _) = repo.created.single;
    expect(uid, 'u1');
    expect(d.type, ItemType.lost);
    expect(d.title, 'Siyah cüzdan');
    expect(d.categoryId, 'cuzdan');
    expect(d.categoryName, 'Cüzdan');
    expect(d.districtName, 'Kale');
    expect(d.currentLocationNote, isNull);
    expect(find.text('İlanınız onaya gönderildi.'), findsOneWidget);
    // Temizlendi ve "gerekli" hatası görünmüyor.
    expect(find.text('Başlık gerekli.'), findsNothing);
    expect(find.text('Açıklama gerekli.'), findsNothing);
    expect(find.text('Siyah cüzdan'), findsNothing);
  });

  testWidgets('IF-8 bulunan ilan: konum notu taslağa girer', (t) async {
    final repo = await pumpForm(t);
    await t.tap(find.text('Buldum'));
    await t.pumpAndSettle();
    await pick(t, 'Kategori', 'Telefon');
    await pick(t, 'İlçe', 'Yeşilyurt');
    await fill(t, title: 'Bulunan telefon', desc: 'Mavi kılıflı telefon buldum.');
    await t.enterText(find.widgetWithText(TextFormField, 'Eşya şu an nerede? (isteğe bağlı)'), 'Bende duruyor');
    await t.tap(find.text('Onaya gönder'));
    await t.pumpAndSettle();
    final d = repo.created.single.$1;
    expect(d.type, ItemType.found);
    expect(d.currentLocationNote, 'Bende duruyor');
  });

  testWidgets('IF-9 repo hatası: hata bandı, alanlar korunur', (t) async {
    final repo = FakeItemRepository()
      ..writeError = FirebaseException(plugin: 'x', code: 'permission-denied');
    await pumpForm(t, repo: repo);
    await pick(t, 'Kategori', 'Cüzdan');
    await pick(t, 'İlçe', 'Kale');
    await fill(t);
    await t.tap(find.text('Onaya gönder'));
    await t.pumpAndSettle();
    expect(find.text('Bu işlem için yetkiniz yok.'), findsOneWidget);
    expect(find.text('Siyah cüzdan'), findsOneWidget);
  });

  testWidgets('IF-10 5 bekleyen sınırı bandı gösterir', (t) async {
    final repo = FakeItemRepository(mine: [
      for (var i = 0; i < 5; i++) testItem(id: 'p$i', status: ItemStatus.pending)
    ]);
    await pumpForm(t, repo: repo);
    await pick(t, 'Kategori', 'Cüzdan');
    await pick(t, 'İlçe', 'Kale');
    await fill(t);
    await t.tap(find.text('Onaya gönder'));
    await t.pumpAndSettle();
    expect(find.text('En fazla 5 onay bekleyen ilanınız olabilir.'), findsOneWidget);
    expect(repo.created, isEmpty);
  });

  testWidgets('IF-11 tarih alanı seçiciyi açar', (t) async {
    await pumpForm(t);
    await t.tap(find.widgetWithText(TextFormField, 'Kaybolma tarihi'));
    await t.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });

  group('Düzenleme', () {
    final existing = testItem(
        status: ItemStatus.rejected,
        rejectionReason: 'Eksik',
        title: 'Eski başlık',
        description: 'Eski açıklama metni yeterince uzun.');

    testWidgets('IF-12 mevcut değerler dolu, tür kilitli, buton "Yeniden gönder"', (t) async {
      await pumpForm(t, existing: existing);
      expect(find.text('Eski başlık'), findsOneWidget);
      expect(find.text('Yeniden gönder'), findsOneWidget);
      await t.tap(find.text('Buldum'));
      await t.pumpAndSettle();
      expect(find.textContaining('Eşya şu an nerede'), findsNothing); // tür değişmedi
    });

    testWidgets('IF-13 gönderim update çağırır ve ekranı kapatır', (t) async {
      final repo = await pumpForm(t, existing: existing);
      await t.enterText(find.widgetWithText(TextFormField, 'Başlık'), 'Yeni başlık');
      await t.tap(find.text('Yeniden gönder'));
      await t.pumpAndSettle();
      final (id, d, _) = repo.updated.single;
      expect(id, 'i1');
      expect(d.title, 'Yeni başlık');
      expect(find.byType(ItemFormScreen), findsNothing);
    });

    testWidgets('IF-14 kirli formla geri: onay penceresi', (t) async {
      await pumpForm(t, existing: existing);
      await t.enterText(find.widgetWithText(TextFormField, 'Başlık'), 'Değişti');
      await t.pump();
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Değişiklikler silinecek'), findsOneWidget);
      await t.tap(find.text('Vazgeç'));
      await t.pumpAndSettle();
      expect(find.byType(ItemFormScreen), findsOneWidget);
    });

    testWidgets('IF-15 temiz formla geri: soru sormadan kapanır', (t) async {
      await pumpForm(t, existing: existing);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.byType(ItemFormScreen), findsNothing);
    });
  });

  testWidgets('IF-16 yazı %200: taşma yok', (t) async {
    await pumpForm(t, scale: 2);
    expect(t.takeException(), isNull);
  });
}
