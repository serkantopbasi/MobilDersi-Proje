import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/screens/claims/handover_screen.dart';
import 'package:mobil_ders_projesi/screens/moderation/claim_review_tabs.dart';

import 'claims_screens_test.dart' show kale, pt, pump;
import 'helpers/fake_claim_repositories.dart';
import 'helpers/fake_reference_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  ReferenceProvider ref() => ReferenceProvider(
    FakeReferenceRepository(districts: [kale], points: [pt('p1', 'Belediye')]),
  )..start();

  Handover planned() => testHandover(
    status: HandoverStatus.scheduled,
    method: HandoverMethod.dropOff,
    pointId: 'p1',
    pointName: 'Belediye',
    scheduledAt: DateTime(2030),
  );

  testWidgets('MD-T8 teslim noktasının adresi görünür', (t) async {
    // Katılımcı (düzenleme) ve katılımcı olmayan (özet) görünümleri.
    await pump(
      t,
      const HandoverScreen(handoverId: 'i1_u2'),
      ref: ref(),
      handoverRepo: FakeHandoverRepository(mine: [planned()]),
    );
    expect(find.text('Belediye adresi'), findsOneWidget);
    await pump(
      t,
      const HandoverScreen(handoverId: 'i1_u2'),
      uid: 'u9',
      role: UserRole.moderator,
      ref: ref(),
      handoverRepo: FakeHandoverRepository(open: [planned()]),
    );
    expect(find.text('Belediye adresi'), findsOneWidget);
  });

  testWidgets('MD-T9 küçük ekran ×2: inceleme sekmeleri ve teslim taşmaz', (
    t,
  ) async {
    for (final screen in <Widget>[
      const Scaffold(body: ClaimReviewTab()),
      const Scaffold(body: HandoverReviewTab()),
      const HandoverScreen(handoverId: 'i1_u2'),
    ]) {
      await pump(
        t,
        screen,
        uid: 'u1',
        role: UserRole.moderator,
        ref: ref(),
        scale: 2,
        claimRepo: FakeClaimRepository(pending: [testClaim()]),
        handoverRepo: FakeHandoverRepository(
          open: [planned()],
          mine: [planned()],
        ),
      );
      t.view.physicalSize = const Size(320, 640);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }
  });
}
