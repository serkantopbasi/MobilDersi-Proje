import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_notification.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/report.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/providers/reports_provider.dart';
import 'package:mobil_ders_projesi/repositories/report_repository.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';
import 'package:mobil_ders_projesi/screens/moderation/report_review_tab.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/fake_report_repository.dart';
import 'helpers/pump_app.dart';

Report report(String id, {String itemId = 'i1', ReportReason? reason}) =>
    Report(
      id: id,
      itemId: itemId,
      itemTitle: 'İlan $itemId',
      reason: reason ?? ReportReason.spam,
      createdBy: id,
    );

Future<void> pump(
  WidgetTester t,
  Widget home,
  FakeReportRepository repo, {
  UserRole role = UserRole.user,
  String uid = 'u1',
  Item? item,
  Size size = const Size(500, 1600),
  double scale = 1,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final items = ItemsProvider(
    FakeItemRepository(active: [item ?? testItem(createdBy: 'u9')]),
  )..start(uid, isStaff: role == UserRole.moderator);
  final reports = ReportsProvider(repo)
    ..start(uid, isStaff: role == UserRole.moderator);
  await t.pumpWidget(
    wrapAll(
      home,
      FakeAuthProvider()..profile = testUser(role: role, uid: uid),
      items: items,
      reports: reports,
      textScale: scale,
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  const detail = ItemDetailScreen(itemId: 'i1');

  test('MD-T1 bilinmeyen sebep "Diğer" olur', () {
    final r = Report.fromMap('x', {'reason': '???', 'itemId': 'i1'});
    expect(r.reason, ReportReason.other);
  });

  testWidgets('MD-T2 şikayet gönderilir; tekrarında uyarı', (t) async {
    final repo = FakeReportRepository();
    await pump(t, detail, repo);
    await t.tap(find.text('Şikayet et'));
    await t.pumpAndSettle();
    await t.tap(find.text('Gönder'));
    await t.pumpAndSettle();
    expect(find.text('Bir sebep seçin.'), findsOneWidget);
    await t.tap(find.text('Sahte ilan'));
    await t.tap(find.text('Gönder'));
    await t.pumpAndSettle();
    expect(repo.submitted.single, ('i1', 'u1', ReportReason.fake, null));
    expect(find.textContaining('Şikayetin alındı'), findsOneWidget);

    repo.writeError = AlreadyReported();
    await t.tap(find.text('Şikayet et'));
    await t.pumpAndSettle();
    await t.tap(find.text('Spam'));
    await t.tap(find.text('Gönder'));
    await t.pumpAndSettle();
    expect(find.text('Bu ilanı zaten şikayet ettin.'), findsOneWidget);
  });

  testWidgets('MD-T3 izleyici ve ilan sahibi şikayet edemez', (t) async {
    await pump(t, detail, FakeReportRepository(), role: UserRole.viewer);
    expect(find.text('Şikayet et'), findsNothing);
    await pump(t, detail, FakeReportRepository(), uid: 'u9');
    expect(find.text('Şikayet et'), findsNothing);
  });

  test('MD-T4 açıklama doğrulaması', () {
    expect(ReportsProvider.validateDetails(''), isNull);
    expect(ReportsProvider.validateDetails('a' * 301), isNotNull);
    expect(ReportsProvider.validateDetails('ara 0532 123 45 67'), isNotNull);
  });

  testWidgets('MD-T5 kuyruk ilana göre gruplar; reddet ve kaldır', (t) async {
    final repo = FakeReportRepository([
      report('a', itemId: 'i2'),
      report('b'),
      report('c', reason: ReportReason.fake),
    ]);
    await pump(
      t,
      const Scaffold(body: ReportReviewTab()),
      repo,
      role: UserRole.moderator,
    );
    expect(find.text('2 şikayet'), findsOneWidget);
    expect(
      t.getTopLeft(find.text('İlan i1')).dy,
      lessThan(t.getTopLeft(find.text('İlan i2')).dy),
    );
    await t.tap(find.text('Şikayeti reddet').first);
    await t.pumpAndSettle();
    expect(repo.resolved.single.$2, ['b', 'c']);
    expect(repo.resolved.single.$4, isFalse);
    await t.tap(find.text('İlanı kaldır').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Kaldır'));
    await t.pumpAndSettle();
    expect(repo.resolved.last.$4, isTrue);
  });

  test('MD-T6 kaldırılan ilan bildirim üretir', () {
    final list = buildNotifications(
      uid: 'u1',
      myItems: [testItem(status: ItemStatus.removed)],
    );
    expect(list.single.title, 'İlanın kaldırıldı');
  });

  testWidgets('MD-T7 küçük ekran ×2: kuyruk ve form taşmaz', (t) async {
    await pump(
      t,
      const Scaffold(body: ReportReviewTab()),
      FakeReportRepository([report('a')]),
      role: UserRole.moderator,
      size: const Size(320, 568),
      scale: 2,
    );
    expect(t.takeException(), isNull);
    await pump(
      t,
      detail,
      FakeReportRepository(),
      size: const Size(320, 1400),
      scale: 2,
    );
    await t.scrollUntilVisible(
      find.text('Şikayet et'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(find.text('Şikayet et'));
    await t.pumpAndSettle();
    await t.tap(find.text('Şikayet et'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
