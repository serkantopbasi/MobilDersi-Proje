import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/item_photo.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/providers/photo_provider.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';
import 'package:mobil_ders_projesi/screens/items/item_form_screen.dart';
import 'package:mobil_ders_projesi/services/photo_picker.dart';
import 'package:mobil_ders_projesi/widgets/item_card.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/fake_photos.dart';
import 'helpers/fake_reference_repository.dart';
import 'helpers/pump_app.dart';

FakeAuthProvider user([String uid = 'u1']) =>
    FakeAuthProvider()..profile = testUser(role: UserRole.user, uid: uid);

ReferenceProvider refs() => ReferenceProvider(FakeReferenceRepository(
      categories: const [
        ItemCategory(id: 'cuzdan', name: 'Cüzdan', icon: 'wallet', order: 1, isActive: true),
      ],
      districts: const [District(id: 'kale', name: 'Kale', isActive: true)],
    ))
  ..start();

void big(WidgetTester t) {
  t.view.physicalSize = const Size(800, 3200);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  group('İlan formu fotoğraf alanı', () {
    Future<(FakeItemRepository, FakePhotoRepository, FakePhotoPicker)> pumpForm(
      WidgetTester t, {
      Item? existing,
      FakePhotoRepository? photoRepo,
      FakePhotoPicker? picker,
    }) async {
      big(t);
      final repo = FakeItemRepository();
      final pr = photoRepo ?? FakePhotoRepository();
      final pk = picker ?? FakePhotoPicker();
      final items = ItemsProvider(repo)..start('u1', isStaff: false);
      await t.pumpWidget(wrapAll(ItemFormScreen(existing: existing), user(),
          ref: refs(), items: items, photos: PhotoProvider(pr, pk)));
      await t.pumpAndSettle();
      return (repo, pr, pk);
    }

    Future<void> fillAndSend(WidgetTester t) async {
      await t.tap(find.widgetWithText(DropdownButtonFormField<String>, 'Kategori'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cüzdan').last);
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(DropdownButtonFormField<String>, 'İlçe'));
      await t.pumpAndSettle();
      await t.tap(find.text('Kale').last);
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextFormField, 'Başlık'), 'Siyah cüzdan');
      await t.enterText(find.widgetWithText(TextFormField, 'Açıklama'), 'Siyah deri cüzdan, içinde kartlar var.');
      await t.tap(find.text('Onaya gönder'));
      await t.pumpAndSettle();
    }

    Future<void> addVia(WidgetTester t, String source) async {
      await t.ensureVisible(find.text('Fotoğraf ekle'));
      await t.tap(find.text('Fotoğraf ekle'));
      await t.pumpAndSettle();
      await t.tap(find.text(source));
      await t.pumpAndSettle();
    }

    testWidgets('PS-1 kamera/galeri seçimi, önizleme, 3\'te "ekle" kaybolur, kaldır', (t) async {
      final (_, _, pk) = await pumpForm(t);
      expect(find.text('Fotoğraf ekle'), findsOneWidget);
      await addVia(t, 'Kamera');
      await addVia(t, 'Galeri');
      expect(pk.picked, [PhotoSource.camera, PhotoSource.gallery]);
      expect(find.byType(Image), findsNWidgets(2));
      await addVia(t, 'Galeri');
      expect(find.byType(Image), findsNWidgets(3));
      expect(find.text('Fotoğraf ekle'), findsNothing);
      await t.tap(find.byIcon(Icons.close).first);
      await t.pumpAndSettle();
      expect(find.byType(Image), findsNWidgets(2));
      expect(find.text('Fotoğraf ekle'), findsOneWidget);
    });

    testWidgets('PS-2 izin reddi: mesaj; kalıcı redde ayarlar; liste değişmez', (t) async {
      final (_, _, pk) = await pumpForm(t, picker: FakePhotoPicker(failure: PhotoFailure.denied));
      await addVia(t, 'Kamera');
      expect(find.text('Kamera/galeri izni verilmedi.'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      pk.failure = PhotoFailure.deniedForever;
      await addVia(t, 'Kamera');
      expect(find.text('İzin kapalı. Ayarlardan izin verin.'), findsOneWidget);
      await t.tap(find.text("Ayarlar'ı aç"));
      expect(pk.settingsOpened, 1);
    });

    testWidgets('PS-3 sheet kapatılırsa seçici açılmaz', (t) async {
      final (_, _, pk) = await pumpForm(t);
      await t.ensureVisible(find.text('Fotoğraf ekle'));
      await t.tap(find.text('Fotoğraf ekle'));
      await t.pumpAndSettle();
      await t.tapAt(const Offset(10, 10)); // sheet dışı
      await t.pumpAndSettle();
      expect(pk.picked, isEmpty);
    });

    testWidgets('PS-4 gönderim: ilan sonra fotoğraflar; yeni ilan kimliğiyle', (t) async {
      final (repo, pr, _) = await pumpForm(t);
      await addVia(t, 'Galeri');
      await addVia(t, 'Kamera');
      await fillAndSend(t);
      expect(repo.created.length, 1);
      final s = pr.saves.single;
      expect(s.itemId, 'new1');
      expect(s.uid, 'u1');
      expect(s.photos.length, 2);
      expect(s.previous, 0);
      expect(find.text('İlanınız onaya gönderildi.'), findsOneWidget);
      expect(find.byType(Image), findsNothing); // form temizlendi
    });

    testWidgets('PS-5 fotoğrafsız gönderimde fotoğraf yazımı olmaz', (t) async {
      final (repo, pr, _) = await pumpForm(t);
      await fillAndSend(t);
      expect(repo.created.length, 1);
      expect(pr.saves, isEmpty);
    });

    testWidgets('PS-6 fotoğraf yazımı başarısızsa ilan gönderilmiş kalır, açık mesaj', (t) async {
      final pr = FakePhotoRepository()..writeError = Exception('yazılamadı');
      final (repo, _, _) = await pumpForm(t, photoRepo: pr);
      await addVia(t, 'Galeri');
      await fillAndSend(t);
      expect(repo.created.length, 1);
      expect(find.textContaining('İlan gönderildi, fotoğraflar yüklenemedi'), findsOneWidget);
    });

    testWidgets('PS-7 düzenleme: mevcut fotoğraflar yüklenir; kaldırınca save doğru', (t) async {
      final pr = FakePhotoRepository(stored: [testPhoto(0), testPhoto(1)]);
      final existing = testItem(id: 'i1', status: ItemStatus.rejected, photoCount: 2);
      final (repo, _, _) = await pumpForm(t, existing: existing, photoRepo: pr);
      expect(pr.loads.single, ('i1', 2));
      expect(find.byType(Image), findsNWidgets(2));
      await t.tap(find.byIcon(Icons.close).first);
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Yeniden gönder'));
      await t.tap(find.text('Yeniden gönder'));
      await t.pumpAndSettle();
      expect(repo.updated.length, 1);
      final s = pr.saves.single;
      expect(s.itemId, 'i1');
      expect(s.previous, 2);
      expect(s.photos.length, 1);
      expect(s.photos.single.originalOrder, 1); // 1. yuva 0'a kayacak
    });

    testWidgets('PS-8 düzenlemede fotoğrafa dokunulmadıysa save çağrılmaz', (t) async {
      final pr = FakePhotoRepository(stored: [testPhoto(0)]);
      final existing = testItem(id: 'i1', status: ItemStatus.rejected, photoCount: 1);
      final (repo, _, _) = await pumpForm(t, existing: existing, photoRepo: pr);
      await t.ensureVisible(find.text('Yeniden gönder'));
      await t.tap(find.text('Yeniden gönder'));
      await t.pumpAndSettle();
      expect(repo.updated.length, 1);
      expect(pr.saves, isEmpty);
    });
  });

  group('Detay galerisi ve kart rozeti', () {
    Future<FakePhotoRepository> pumpDetail(WidgetTester t, {int count = 2, List? stored}) async {
      big(t);
      final pr = FakePhotoRepository(stored: [
        for (var i = 0; i < (stored?.length ?? count); i++) testPhoto(i),
      ]);
      final items = ItemsProvider(FakeItemRepository(active: [
        testItem(id: 'i1', type: ItemType.found, photoCount: count),
      ]))
        ..start('u9', isStaff: false);
      await t.pumpWidget(wrapAll(const ItemDetailScreen(itemId: 'i1'), user('u9'),
          ref: refs(), items: items, photos: PhotoProvider(pr, FakePhotoPicker())));
      await t.pumpAndSettle();
      return pr;
    }

    testWidgets('PG-1 fotoğraflı ilan: galeri yüklenir, dokununca tam ekran', (t) async {
      final pr = await pumpDetail(t);
      expect(pr.loads.single, ('i1', 2));
      expect(find.byType(Image), findsNWidgets(2));
      await t.tap(find.byType(Image).first);
      await t.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.text('Fotoğraf'), findsOneWidget);
    });

    testWidgets('PG-2 fotoğrafsız ilan galeri oluşturmaz, okuma yapmaz', (t) async {
      final pr = await pumpDetail(t, count: 0, stored: []);
      expect(pr.loads, isEmpty);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('PG-3 okuma hatasında galeri sessizce gizlenir, ekran çökmez', (t) async {
      big(t);
      final pr = _FailingRepo();
      final items = ItemsProvider(FakeItemRepository(active: [
        testItem(id: 'i1', type: ItemType.found, photoCount: 2),
      ]))
        ..start('u9', isStaff: false);
      await t.pumpWidget(wrapAll(const ItemDetailScreen(itemId: 'i1'), user('u9'),
          ref: refs(), items: items, photos: PhotoProvider(pr, FakePhotoPicker())));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(Image), findsNothing);
      expect(find.text('Siyah cüzdan'), findsWidgets);
    });

    testWidgets('PG-4 kart: fotoğraflıda rozet, fotoğrafsızda yok', (t) async {
      Future<void> card(Item i) async {
        await t.pumpWidget(wrap(
            Scaffold(body: ItemCard(item: i, categoryIconKey: 'wallet', onTap: () {})), user()));
        await t.pumpAndSettle();
      }

      await card(testItem(photoCount: 2));
      expect(find.byIcon(Icons.photo_camera_outlined), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      await card(testItem(photoCount: 0));
      expect(find.byIcon(Icons.photo_camera_outlined), findsNothing);
    });
  });
}

class _FailingRepo extends FakePhotoRepository {
  @override
  Future<List<ItemPhoto>> load(String itemId, int count) => throw Exception('izin yok');
}
