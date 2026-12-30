import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/data_errors.dart';
import 'package:mobil_ders_projesi/core/validators.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/repositories/profile_repository.dart';
import 'package:mobil_ders_projesi/screens/profile/profile_edit_screen.dart';
import 'package:mobil_ders_projesi/screens/profile/profile_stub_screen.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_reference_repository.dart';
import 'helpers/pump_app.dart';

class FakeProfiles implements ProfileRepository {
  final saved = <List<Object?>>[];
  bool fail = false;
  Object? error;

  @override
  Future<void> update(
    String uid, {
    required String displayName,
    required String phone,
    required bool phoneVisible,
    String? districtId,
  }) async {
    if (error != null) throw error!;
    if (fail) throw Exception('x');
    saved.add([uid, displayName, phone, phoneVisible, districtId]);
  }
}

Future<void> pump(
  WidgetTester t,
  Widget home,
  FakeProfiles r, {
  AppUser? as,
  double scale = 1,
  Size size = const Size(800, 2400),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    Provider<ProfileRepository>.value(
      value: r,
      child: wrapRef(
        home,
        FakeAuthProvider()..profile = as ?? testUser(),
        ReferenceProvider(FakeReferenceRepository())..start(),
        textScale: scale,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('P-T1 telefon doğrulama ve sadeleştirme', () {
    expect(normalizeMobile('0532 123 45 67'), '05321234567');
    expect(normalizeMobile('+90 (532) 123-45-67'), '05321234567');
    expect(normalizeMobile('5321234567'), '05321234567');
    expect(validateMobile(''), isNull);
    expect(validateMobile('05321234567'), isNull);
    expect(validateMobile('12345'), isNotNull);
    expect(validateMobile('abc'), isNotNull);
  });

  testWidgets('P-T2 geçersiz telefon kaydedilmez, geçerli kaydedilir', (
    t,
  ) async {
    final r = FakeProfiles();
    await pump(t, ProfileEditScreen(profile: testUser()), r);
    await t.enterText(find.byKey(const ValueKey('phone')), '123');
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(r.saved, isEmpty);
    await t.enterText(find.byKey(const ValueKey('phone')), '0532 123 45 67');
    await t.tap(find.byType(Switch));
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(r.saved.single, ['u1', 'Ayşe Yılmaz', '05321234567', true, null]);
  });

  testWidgets('P-T3 hata iletisi, ekran açık kalır', (t) async {
    final r = FakeProfiles()..fail = true;
    await pump(t, ProfileEditScreen(profile: testUser()), r);
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(find.text('Profil kaydedilemedi. Tekrar deneyin.'), findsOneWidget);
  });

  testWidgets('CD-T4 bağlantı yokken profil kaydı açık mesaj verir', (t) async {
    final r = FakeProfiles()
      ..error = FirebaseException(plugin: 'x', code: 'unavailable');
    await pump(t, ProfileEditScreen(profile: testUser()), r);
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(find.text(offlineText), findsOneWidget);
  });

  testWidgets('P-T4 düzenle düğmesi: user görür, viewer görmez', (t) async {
    await pump(t, const ProfileStubScreen(), FakeProfiles());
    expect(find.text('Profili düzenle'), findsOneWidget);
    await pump(
      t,
      const ProfileStubScreen(),
      FakeProfiles(),
      as: testUser(role: UserRole.viewer),
    );
    expect(find.text('Profili düzenle'), findsNothing);
  });

  testWidgets('P-T5 küçük ekran ×2 taşma yok', (t) async {
    await pump(
      t,
      ProfileEditScreen(profile: testUser()),
      FakeProfiles(),
      scale: 2,
      size: const Size(320, 568),
    );
    expect(t.takeException(), isNull);
  });
}
