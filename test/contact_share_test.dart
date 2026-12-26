import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/providers/claims_provider.dart';
import 'package:mobil_ders_projesi/providers/contact_share_provider.dart';
import 'package:mobil_ders_projesi/repositories/contact_repository.dart';
import 'package:mobil_ders_projesi/screens/claims/handover_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_claim_repositories.dart';
import 'helpers/pump_app.dart';

/// Teslimde telefon paylaşımı — docs/modules/profile-settings.md §4.
class FakeContacts implements ContactRepository {
  FakeContacts([Map<String, String>? phones]) : phones = phones ?? {};

  final Map<String, String> phones;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<String?> watch(String handoverId, String uid) async* {
    yield phones[uid];
    yield* _changes.stream.map((_) => phones[uid]);
  }

  @override
  Future<void> share(String handoverId, String uid, String phone) async {
    phones[uid] = phone;
    _changes.add(null);
  }

  @override
  Future<void> stop(String handoverId, String uid) async {
    phones.remove(uid);
    _changes.add(null);
  }
}

AppUser _user({String uid = 'u2', String phone = '', bool visible = false}) =>
    AppUser(
      uid: uid,
      email: 'a@example.com',
      displayName: 'Ayşe Yılmaz',
      role: UserRole.user,
      phone: phone,
      phoneVisible: visible,
    );

Future<void> _pump(
  WidgetTester t,
  FakeContacts contacts,
  AppUser user, {
  HandoverStatus status = HandoverStatus.planning,
  double scale = 1,
  Size size = const Size(800, 2400),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final claims = ClaimsProvider(
    FakeClaimRepository(),
    FakeMatchRepository(),
    FakeHandoverRepository(mine: [testHandover(status: status)]),
  )..start(user.uid, isStaff: false);
  await t.pumpWidget(
    wrapAll(
      const HandoverScreen(handoverId: 'i1_u2'),
      FakeAuthProvider()..profile = user,
      claims: claims,
      contacts: contacts,
      textScale: scale,
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('P-T6 sağlayıcı paylaşır, durdurur ve karşı tarafı izler', () async {
    final repo = FakeContacts({'u1': '05320000001'});
    final p = ContactShareProvider(
      repo,
      handoverId: 'h',
      uid: 'u2',
      peerUid: 'u1',
    );
    await Future<void>.delayed(Duration.zero);
    expect((p.mine, p.peer), (null, '05320000001'));
    await p.share('05320000002');
    await Future<void>.delayed(Duration.zero);
    expect(p.mine, '05320000002');
    await p.stop();
    await Future<void>.delayed(Duration.zero);
    expect(p.mine, isNull);
    p.dispose();
  });

  testWidgets('P-T7 izin kapalıyken düğme yok, açıklama var', (t) async {
    await _pump(t, FakeContacts(), _user(phone: '05320000002'));
    expect(find.text('Telefonumu paylaş'), findsNothing);
    expect(find.text('Profili düzenle'), findsOneWidget);
    expect(find.text('Karşı taraf henüz paylaşmadı.'), findsOneWidget);
  });

  testWidgets('P-T7b düğmeye basmadan paylaşılmaz; paylaş ve durdur', (
    t,
  ) async {
    final repo = FakeContacts({'u1': '05320000001'});
    await _pump(t, repo, _user(phone: '05320000002', visible: true));
    expect(find.text('Karşı taraf: 05320000001'), findsOneWidget);
    expect(repo.phones.containsKey('u2'), isFalse);
    await t.tap(find.text('Telefonumu paylaş'));
    await t.pumpAndSettle();
    expect(repo.phones['u2'], '05320000002');
    expect(find.text('Numaranız paylaşılıyor: 05320000002'), findsOneWidget);
    await t.tap(find.text('Paylaşımı durdur'));
    await t.pumpAndSettle();
    expect(repo.phones.containsKey('u2'), isFalse);
  });

  testWidgets('P-T7c numara değiştiyse yeniden paylaşılır', (t) async {
    await _pump(
      t,
      FakeContacts({'u2': '05320000009'}),
      _user(phone: '05320000002', visible: true),
    );
    expect(find.text('Telefonumu paylaş'), findsOneWidget);
  });

  for (final (name, uid, status) in [
    ('tamamlanan teslim', 'u2', HandoverStatus.completed),
    ('katılımcı olmayan', 'u9', HandoverStatus.planning),
  ]) {
    testWidgets('P-T8 $name: kart yok', (t) async {
      await _pump(t, FakeContacts(), _user(uid: uid), status: status);
      expect(find.text('Telefon'), findsNothing);
    });
  }

  testWidgets('P-T9 küçük ekran ×2 taşma yok', (t) async {
    await _pump(
      t,
      FakeContacts({'u1': '05320000001'}),
      _user(phone: '05320000002', visible: true),
      scale: 2,
      size: const Size(320, 568),
    );
    await t.scrollUntilVisible(
      find.text('Telefonumu paylaş'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(t.takeException(), isNull);
  });

  test('P-T10 kural koşulları', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('match /contacts/{uid}'));
    expect(rules, contains("u.get('phoneVisible', false) == true"));
    expect(rules, contains('handoverOpen(id)'));
  });
}
