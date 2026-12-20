import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/screens/admin/admin_hub_screen.dart';
import 'package:mobil_ders_projesi/screens/reference/reference_management_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_reference_repository.dart';
import 'helpers/pump_app.dart';

const kale = District(id: 'kale', name: 'Kale', isActive: true);
const yesil = District(id: 'yesil', name: 'Yeşilyurt', isActive: true);

FakeAuthProvider as(UserRole r) => FakeAuthProvider()..profile = testUser(role: r);

Future<(FakeReferenceRepository, ReferenceProvider)> pumpMgmt(WidgetTester t,
    {UserRole role = UserRole.admin,
    FakeReferenceRepository? repo,
    double scale = 1}) async {
  final r = repo ??
      FakeReferenceRepository(
        categories: const [
          ItemCategory(id: 'c', name: 'Cüzdan', icon: 'wallet', order: 1, isActive: true),
        ],
        districts: [kale, yesil],
        neighborhoods: const [
          Neighborhood(id: 'n1', name: 'Çarşı', districtId: 'kale', isActive: true),
          Neighborhood(id: 'n2', name: 'Fatih', districtId: 'yesil', isActive: true),
        ],
      );
  final ref = ReferenceProvider(r)..start();
  await t.pumpWidget(wrapRef(
      const ReferenceManagementScreen(), as(role), ref, textScale: scale));
  await t.pumpAndSettle();
  return (r, ref);
}

void main() {
  testWidgets('T-1 üç sekme ve kategori listesi', (t) async {
    await pumpMgmt(t);
    expect(find.text('Kategoriler'), findsOneWidget);
    expect(find.text('İlçeler'), findsOneWidget);
    expect(find.text('Mahalleler'), findsOneWidget);
    expect(find.text('Cüzdan'), findsOneWidget);
  });

  testWidgets('T-2 Switch aktifliği değiştirilmiş nesneyle kaydeder', (t) async {
    final (repo, _) = await pumpMgmt(t);
    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    expect(repo.saved.length, 1);
    final c = repo.saved.single as ItemCategory;
    expect(c.id, 'c');
    expect(c.isActive, isFalse);
  });

  testWidgets('T-2b Switch hatasında SnackBar', (t) async {
    final (repo, _) = await pumpMgmt(t);
    repo.saveError = Exception('x');
    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    expect(find.text('Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.'),
        findsOneWidget);
  });

  testWidgets('T-3 kategori ekleme: ad + sıra doğrulanır ve kaydedilir', (t) async {
    final (repo, _) = await pumpMgmt(t);
    await t.tap(find.text('Ekle'));
    await t.pumpAndSettle();
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(find.text('Ad gerekli.'), findsOneWidget);
    expect(find.text('0–999 arası bir sayı girin.'), findsOneWidget);
    expect(repo.saved, isEmpty);
    await t.enterText(find.widgetWithText(TextFormField, 'Ad'), 'Gözlük');
    await t.enterText(find.widgetWithText(TextFormField, 'Sıra (0–999)'), '5');
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    final c = repo.saved.single as ItemCategory;
    expect(c.name, 'Gözlük');
    expect(c.order, 5);
    expect(c.isActive, isTrue);
    expect(c.id, '');
  });

  testWidgets('T-3b tekrarlı ad dialogda hata bandı gösterir', (t) async {
    final (repo, _) = await pumpMgmt(t);
    await t.tap(find.text('Ekle'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'Ad'), 'cüzdan');
    await t.enterText(find.widgetWithText(TextFormField, 'Sıra (0–999)'), '2');
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(find.text('Bu ad zaten kayıtlı.'), findsOneWidget);
    expect(repo.saved, isEmpty);
  });

  testWidgets('T-4 mahalle sekmesi ilçe adını gösterir ve filtreler', (t) async {
    await pumpMgmt(t);
    await t.tap(find.text('Mahalleler'));
    await t.pumpAndSettle();
    expect(find.text('Çarşı'), findsOneWidget);
    expect(find.text('Fatih'), findsOneWidget);
    expect(find.text('Yeşilyurt'), findsOneWidget); // fatih'in ilçesi (altyazı)
    await t.tap(find.byType(DropdownButtonFormField<String?>));
    await t.pumpAndSettle();
    await t.tap(find.text('Kale').last);
    await t.pumpAndSettle();
    expect(find.text('Çarşı'), findsOneWidget);
    expect(find.text('Fatih'), findsNothing);
  });

  testWidgets('T-4b mahalle eklerken ilçe zorunlu', (t) async {
    final (repo, _) = await pumpMgmt(t);
    await t.tap(find.text('Mahalleler'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ekle'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'Ad'), 'Yeni Mahalle');
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(find.text('İlçe seçin.'), findsOneWidget);
    expect(repo.saved, isEmpty);
  });

  testWidgets('T-5 varsayılanları yükle: onay → sayı bildirimi', (t) async {
    final (repo, _) = await pumpMgmt(t);
    repo.seedResult = 22;
    await t.tap(find.byType(PopupMenuButton<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('Varsayılan verileri yükle'));
    await t.pumpAndSettle();
    expect(find.textContaining('resmî kaynakla doğruladınız mı'), findsOneWidget);
    await t.tap(find.text('Yükle'));
    await t.pumpAndSettle();
    expect(repo.seedCalls, 1);
    expect(find.text('22 kayıt eklendi.'), findsOneWidget);
  });

  testWidgets('T-5b vazgeçilirse yükleme yapılmaz; 0 ise "Zaten yüklü"', (t) async {
    final (repo, _) = await pumpMgmt(t);
    await t.tap(find.byType(PopupMenuButton<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('Varsayılan verileri yükle'));
    await t.pumpAndSettle();
    await t.tap(find.text('Vazgeç'));
    await t.pumpAndSettle();
    expect(repo.seedCalls, 0);
    await t.tap(find.byType(PopupMenuButton<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('Varsayılan verileri yükle'));
    await t.pumpAndSettle();
    await t.tap(find.text('Yükle'));
    await t.pumpAndSettle();
    expect(find.text('Zaten yüklü.'), findsOneWidget);
  });

  testWidgets('T-6 yönetici olmayan "erişim izniniz yok" görür', (t) async {
    for (final r in [UserRole.user, UserRole.viewer, UserRole.moderator]) {
      await pumpMgmt(t, role: r);
      expect(find.text('Bu sayfaya erişim izniniz yok.'), findsOneWidget,
          reason: r.name);
      expect(find.byType(TabBar), findsNothing);
    }
  });

  testWidgets('T-7 boş kategori: varsayılan yükleme önerisi', (t) async {
    await pumpMgmt(t, repo: FakeReferenceRepository());
    expect(find.text('Henüz kategori yok.'), findsOneWidget);
  });

  testWidgets('T-8 yazı %200: taşma yok', (t) async {
    await pumpMgmt(t, scale: 2);
    expect(t.takeException(), isNull);
  });

  testWidgets('H-1 yönetim ana ekranı: Tanımlar S-26\'yı açar', (t) async {
    final ref = ReferenceProvider(FakeReferenceRepository())..start();
    // Kartlar ferah yerleşimde uzadı; tüm satırlar oluşsun diye pencere uzatılır.
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(wrapRef(const AdminHubScreen(), as(UserRole.admin), ref));
    for (final l in ['Tanımlar', 'Kullanıcılar', 'Roller ve yetkiler', 'Raporlar',
        'İşlem günlüğü', 'Ayarlar']) {
      expect(find.text(l), findsOneWidget, reason: l);
    }
    await t.tap(find.text('Tanımlar'));
    await t.pumpAndSettle();
    expect(find.byType(ReferenceManagementScreen), findsOneWidget);
  });
}
