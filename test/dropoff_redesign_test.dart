import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/screens/reference/drop_off_points_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_reference_repository.dart';
import 'helpers/pump_app.dart';

/// Teslim noktaları görünümü. Şartname: `docs/prompts/dropoff-redesign.md`.
const kale = District(id: 'kale', name: 'Kale', isActive: true);
const yesil = District(id: 'yesil', name: 'Yeşilyurt', isActive: true);
const pasifIlce = District(id: 'x', name: 'Pasif İlçe', isActive: false);

DropOffPoint pt(
  String id,
  String name,
  String d, {
  DropOffType type = DropOffType.municipality,
  String? hours = '09:00-17:00',
  String? phone = '0422 123 45 67',
}) => DropOffPoint(
  id: id,
  name: name,
  type: type,
  districtId: d,
  address: '$name adresi',
  workingHours: hours,
  phone: phone,
  isActive: true,
);

FakeAuthProvider as(UserRole r) =>
    FakeAuthProvider()..profile = testUser(role: r);

Future<void> pump(
  WidgetTester t, {
  UserRole role = UserRole.user,
  List<DropOffPoint>? points,
  double scale = 1,
  Size size = const Size(800, 2400),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final ref = ReferenceProvider(
    FakeReferenceRepository(
      districts: [kale, yesil, pasifIlce],
      points:
          points ??
          [
            pt('1', 'Kale Birimi', 'kale'),
            pt('2', 'Emniyet Noktası', 'yesil', type: DropOffType.police),
            pt('3', 'Otobüs Durağı', 'yesil', type: DropOffType.transport),
            pt('4', 'Diğer Yer', 'kale', type: DropOffType.other),
          ],
    ),
  )..start();
  await t.pumpWidget(
    wrapRef(const DropOffPointsScreen(), as(role), ref, textScale: scale),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('P-1 tanıtım şeridi sayıyı gösterir ve filtreyle güncellenir', (
    t,
  ) async {
    await pump(t);
    expect(find.text('Eşyanı güvenle teslim et'), findsOneWidget);
    expect(find.textContaining('4 nokta'), findsOneWidget);
    await t.tap(find.widgetWithText(ChoiceChip, 'Yeşilyurt'));
    await t.pumpAndSettle();
    expect(find.textContaining('2 nokta'), findsOneWidget);
  });

  testWidgets('P-2 ilçe çipleri: varsayılan "Tüm ilçeler", pasif ilçe yok', (
    t,
  ) async {
    await pump(t);
    final all = t.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Tüm ilçeler'),
    );
    expect(all.selected, isTrue);
    expect(find.widgetWithText(ChoiceChip, 'Pasif İlçe'), findsNothing);
    await t.tap(find.widgetWithText(ChoiceChip, 'Kale'));
    await t.pumpAndSettle();
    expect(find.text('Kale Birimi'), findsOneWidget);
    expect(find.text('Emniyet Noktası'), findsNothing);
    await t.tap(find.widgetWithText(ChoiceChip, 'Tüm ilçeler'));
    await t.pumpAndSettle();
    expect(find.text('Emniyet Noktası'), findsOneWidget);
  });

  testWidgets('P-3 tür etiketi ve ikonu türe göre', (t) async {
    await pump(t);
    for (final l in ['Belediye', 'Emniyet/Jandarma', 'Toplu taşıma', 'Diğer']) {
      expect(find.text(l), findsWidgets, reason: l);
    }
    expect(find.byIcon(Icons.account_balance), findsOneWidget);
    expect(find.byIcon(Icons.local_police_outlined), findsOneWidget);
    expect(find.byIcon(Icons.directions_bus_outlined), findsOneWidget);
  });

  testWidgets(
    'P-4 detay: ayrı satırlar, telefon yoksa gizli, adres panoya kopyalanır',
    (t) async {
      String? clip;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clip = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pump(t, points: [pt('1', 'Kale Birimi', 'kale', phone: null)]);
      await t.tap(find.text('Kale Birimi'));
      await t.pumpAndSettle();
      expect(find.text('09:00-17:00'), findsOneWidget);
      expect(find.text('Telefon'), findsNothing);
      await t.tap(find.text('Adresi kopyala'));
      await t.pumpAndSettle();
      expect(clip, 'Kale Birimi adresi');
      expect(find.text('Adres kopyalandı'), findsOneWidget);
    },
  );

  testWidgets('P-5 kartta çalışma saati görünmez', (t) async {
    await pump(t);
    expect(find.text('09:00-17:00'), findsNothing);
  });

  for (final role in [UserRole.user, UserRole.moderator]) {
    for (final (size, scale) in [
      (const Size(320, 568), 1.0),
      (const Size(360, 640), 2.0),
    ]) {
      testWidgets('P-6 taşma yok ${role.name} $size ×$scale', (t) async {
        await pump(
          t,
          role: role,
          scale: scale,
          size: size,
          points: [pt('1', 'Kale Birimi', 'kale')],
        );
        expect(t.takeException(), isNull);
        // Tek kart; küçük ekranda tanıtım şeridi/çipler altında kalabilir.
        await t.drag(find.byType(ListView).last, const Offset(0, -300));
        await t.pumpAndSettle();
        final card = find.text('Kale Birimi');
        if (card.evaluate().isNotEmpty) {
          await t.tap(card, warnIfMissed: false);
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull);
      });
    }
  }
}
