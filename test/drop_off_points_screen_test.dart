import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/screens/home/dashboard_screen.dart';
import 'package:mobil_ders_projesi/screens/reference/drop_off_point_form_screen.dart';
import 'package:mobil_ders_projesi/screens/reference/drop_off_points_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_reference_repository.dart';
import 'helpers/pump_app.dart';

const kale = District(id: 'kale', name: 'Kale', isActive: true);
const yesil = District(id: 'yesil', name: 'Yeşilyurt', isActive: true);

DropOffPoint pt(String id, String name, String d, {bool on = true}) =>
    DropOffPoint(
        id: id,
        name: name,
        type: DropOffType.municipality,
        districtId: d,
        address: '$name adresi',
        workingHours: '09:00-17:00',
        phone: '0422 123 45 67',
        isActive: on);

FakeAuthProvider as(UserRole r) => FakeAuthProvider()..profile = testUser(role: r);

Future<ReferenceProvider> pumpList(WidgetTester t, UserRole r,
    {FakeReferenceRepository? repo, double scale = 1}) async {
  final ref = ReferenceProvider(repo ??
      FakeReferenceRepository(districts: [kale, yesil], points: [
        pt('1', 'Kale Birimi', 'kale'),
        pt('2', 'Pasif Nokta', 'yesil', on: false),
        pt('3', 'Yeşil Birimi', 'yesil'),
      ]))
    ..start();
  await t.pumpWidget(
      wrapRef(const DropOffPointsScreen(), as(r), ref, textScale: scale));
  await t.pumpAndSettle();
  return ref;
}

void main() {
  testWidgets('D-1 yükleniyor göstergesi', (t) async {
    final repo = FakeReferenceRepository()..streamGate = Completer<void>();
    final ref = ReferenceProvider(repo)..start();
    await t.pumpWidget(wrapRef(const DropOffPointsScreen(), as(UserRole.user), ref));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    repo.streamGate!.complete();
    await t.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('D-2 boş: user ekleme görmez', (t) async {
    await pumpList(t, UserRole.user, repo: FakeReferenceRepository());
    expect(find.text('Henüz teslim noktası eklenmedi.'), findsOneWidget);
    expect(find.text('Nokta ekle'), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('D-2b boş: moderatör "Nokta ekle" görür', (t) async {
    await pumpList(t, UserRole.moderator, repo: FakeReferenceRepository());
    expect(find.text('Nokta ekle'), findsOneWidget);
  });

  testWidgets('D-3 hata + yeniden dene', (t) async {
    final repo = FakeReferenceRepository()..streamError = true;
    await pumpList(t, UserRole.user, repo: repo);
    expect(find.text('Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.'),
        findsOneWidget);
    repo.streamError = false;
    repo.points = [pt('1', 'Kale Birimi', 'kale')];
    await t.tap(find.text('Yeniden dene'));
    await t.pumpAndSettle();
    expect(find.text('Kale Birimi'), findsOneWidget);
  });

  testWidgets('D-4 user pasif noktayı görmez', (t) async {
    await pumpList(t, UserRole.user);
    expect(find.text('Kale Birimi'), findsOneWidget);
    expect(find.text('Yeşil Birimi'), findsOneWidget);
    expect(find.text('Pasif Nokta'), findsNothing);
  });

  testWidgets('D-4b moderatör pasifi "Pasif" çipiyle görür', (t) async {
    await pumpList(t, UserRole.moderator);
    expect(find.text('Pasif Nokta'), findsOneWidget);
    expect(find.text('Pasif'), findsOneWidget);
  });

  testWidgets('D-5 ilçe filtresi', (t) async {
    await pumpList(t, UserRole.user);
    await t.tap(find.byType(DropdownButtonFormField<String?>));
    await t.pumpAndSettle();
    await t.tap(find.text('Kale').last);
    await t.pumpAndSettle();
    expect(find.text('Kale Birimi'), findsOneWidget);
    expect(find.text('Yeşil Birimi'), findsNothing);
  });

  testWidgets('D-6 karta dokununca detay', (t) async {
    await pumpList(t, UserRole.user);
    await t.tap(find.text('Kale Birimi'));
    await t.pumpAndSettle();
    expect(find.text('Kale Birimi adresi'), findsWidgets);
    expect(find.text('09:00-17:00'), findsOneWidget);
    expect(find.text('0422 123 45 67'), findsOneWidget);
  });

  testWidgets('D-7 FAB yalnız moderatör/admin için', (t) async {
    await pumpList(t, UserRole.user);
    expect(find.byType(FloatingActionButton), findsNothing);
    await pumpList(t, UserRole.viewer);
    expect(find.byType(FloatingActionButton), findsNothing);
    await pumpList(t, UserRole.moderator);
    expect(find.byType(FloatingActionButton), findsOneWidget);
    await pumpList(t, UserRole.admin);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('D-8 yazı %200: taşma yok', (t) async {
    await pumpList(t, UserRole.moderator, scale: 2);
    expect(t.takeException(), isNull);
  });

  testWidgets('D-9 ana sayfadaki "Teslim noktaları" kartı her rolde ekranı açar',
      (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final r in UserRole.values) {
      final ref = ReferenceProvider(FakeReferenceRepository(
          districts: [kale], points: [pt('1', 'Kale Birimi', 'kale')]))
        ..start();
      await t.pumpWidget(wrapRef(
          DashboardScreen(onOpenTab: (_) {}), as(r), ref));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Teslim noktaları'), 100,
          scrollable: find.byType(Scrollable).first);
      await t.tap(find.text('Teslim noktaları'));
      await t.pumpAndSettle();
      expect(find.byType(DropOffPointsScreen), findsOneWidget, reason: r.name);
    }
  });

  group('Form', () {
    Future<(FakeReferenceRepository, ReferenceProvider)> pumpForm(
        WidgetTester t,
        {DropOffPoint? existing,
        FakeReferenceRepository? repo}) async {
      t.view.physicalSize = const Size(800, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final r = repo ?? FakeReferenceRepository(districts: [kale, yesil]);
      final ref = ReferenceProvider(r)..start();
      await t.pumpWidget(wrapRef(
          DropOffPointFormScreen(existing: existing), as(UserRole.moderator), ref));
      await t.pumpAndSettle();
      return (r, ref);
    }

    testWidgets('F-1 boş gönder: hatalar, istek yok', (t) async {
      final (repo, _) = await pumpForm(t);
      await t.tap(find.text('Kaydet'));
      await t.pumpAndSettle();
      expect(find.text('Ad gerekli.'), findsOneWidget);
      expect(find.text('Adres gerekli.'), findsOneWidget);
      expect(find.text('İlçe seçin.'), findsOneWidget);
      expect(repo.saved, isEmpty);
    });

    testWidgets('F-2 geçerli gönderim kırpılmış nesneyi yazar', (t) async {
      final (repo, _) = await pumpForm(t);
      await t.enterText(find.widgetWithText(TextFormField, 'Ad'), '  Merkez   Birim ');
      await t.enterText(find.widgetWithText(TextFormField, 'Adres'), ' Atatürk Cad. No:1 ');
      await t.tap(find.byType(DropdownButtonFormField<String>));
      await t.pumpAndSettle();
      await t.tap(find.text('Kale').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Kaydet'));
      await t.pumpAndSettle();
      expect(repo.saved.length, 1);
      final p = repo.saved.single as DropOffPoint;
      expect(p.name, 'Merkez Birim');
      expect(p.address, 'Atatürk Cad. No:1');
      expect(p.districtId, 'kale');
      expect(p.phone, isNull);
      expect(p.id, '');
      expect(p.isActive, isTrue);
    });

    testWidgets('F-4 repo hatası: hata bandı, form açık kalır', (t) async {
      final repo = FakeReferenceRepository(districts: [kale])
        ..saveError = Exception('x');
      await pumpForm(t, existing: pt('1', 'Kale Birimi', 'kale'), repo: repo);
      await t.tap(find.text('Kaydet'));
      await t.pumpAndSettle();
      expect(find.text('Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.'),
          findsOneWidget);
      expect(find.byType(DropOffPointFormScreen), findsOneWidget);
    });

    testWidgets('F-5 kirli formla geri: onay penceresi; Çık formu kapatır', (t) async {
      final ref = ReferenceProvider(FakeReferenceRepository(districts: [kale]))..start();
      await t.pumpWidget(wrapRef(
          Builder(
              builder: (c) => Scaffold(
                  body: TextButton(
                      onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(
                          builder: (_) => const DropOffPointFormScreen())),
                      child: const Text('aç')))),
          as(UserRole.moderator),
          ref));
      await t.tap(find.text('aç'));
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextFormField, 'Ad'), 'Deneme');
      await t.pump();
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Değişiklikler silinecek'), findsOneWidget);
      await t.tap(find.text('Vazgeç'));
      await t.pumpAndSettle();
      expect(find.byType(DropOffPointFormScreen), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await t.tap(find.text('Çık'));
      await t.pumpAndSettle();
      expect(find.byType(DropOffPointFormScreen), findsNothing);
    });

    testWidgets('F-6 düzenleme mevcut değerleri doldurur', (t) async {
      await pumpForm(t, existing: pt('1', 'Kale Birimi', 'kale'));
      expect(find.text('Kale Birimi'), findsOneWidget);
      expect(find.text('0422 123 45 67'), findsOneWidget);
    });

    testWidgets('F-7 geçersiz telefon uyarısı', (t) async {
      await pumpForm(t);
      await t.enterText(find.widgetWithText(TextFormField, 'Telefon (isteğe bağlı)'), 'abc');
      await t.pump();
      expect(find.text('Geçerli bir telefon girin (7–20 karakter).'), findsOneWidget);
    });
  });
}
