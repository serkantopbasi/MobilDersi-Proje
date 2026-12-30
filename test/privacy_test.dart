import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/privacy_notice.dart';
import 'package:mobil_ders_projesi/providers/live_share_provider.dart';
import 'package:mobil_ders_projesi/screens/auth/register_screen.dart';
import 'package:mobil_ders_projesi/screens/legal/privacy_screen.dart';
import 'package:mobil_ders_projesi/screens/profile/profile_stub_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_location.dart';
import 'helpers/pump_app.dart';

void main() {
  testWidgets('KV-T1 kayıt ekranından aydınlatma metni açılır', (t) async {
    await t.pumpWidget(wrap(const RegisterScreen(), FakeAuthProvider()));
    await t.pumpAndSettle();
    final link = find.textContaining('KVKK Aydınlatma Metni');
    await t.ensureVisible(link);
    await t.tap(link);
    await t.pumpAndSettle();
    expect(find.byType(PrivacyScreen), findsOneWidget);
    expect(find.text('Veri sorumlusu'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Haklarınız (KVKK m.11)'), 200);
    expect(find.text('Ne kadar saklanır'), findsOneWidget);
  });

  testWidgets('KV-T1 profilden aydınlatma metni açılır', (t) async {
    await t.pumpWidget(
      wrap(const ProfileStubScreen(), FakeAuthProvider()..profile = testUser()),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text(privacyTitle), 200);
    await t.ensureVisible(find.text(privacyTitle));
    await t.pumpAndSettle();
    await t.tap(find.text(privacyTitle));
    await t.pumpAndSettle();
    expect(find.byType(PrivacyScreen), findsOneWidget);
  });

  testWidgets('KV-T2 küçük ekran ×2 yazıda taşma yok', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      wrap(const PrivacyScreen(), FakeAuthProvider(), textScale: 2),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Haklarınız (KVKK m.11)'), 300);
    expect(t.takeException(), isNull);
  });

  test('KV-T3 ekran açılınca kendi artakalan konumum temizlenir', () {
    final repo = FakeLiveLocationRepository();
    final live = LiveShareProvider(repo, FakeLocationService());
    live.bind('h1', 'u1', 'u2');
    expect(repo.purged, [('h1', 'u1')]);
    expect(repo.stopped, isEmpty);
    live.dispose();
  });
}
