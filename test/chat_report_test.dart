import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/chat_report.dart';
import 'package:mobil_ders_projesi/models/message_models.dart';
import 'package:mobil_ders_projesi/providers/chat_reports_provider.dart';
import 'package:mobil_ders_projesi/providers/messages_provider.dart';
import 'package:mobil_ders_projesi/repositories/chat_report_repository.dart';
import 'package:mobil_ders_projesi/repositories/report_repository.dart';
import 'package:mobil_ders_projesi/screens/items/report_dialog.dart';
import 'package:mobil_ders_projesi/screens/messages/chat_screen.dart';
import 'package:mobil_ders_projesi/screens/moderation/chat_review_screen.dart';
import 'package:mobil_ders_projesi/screens/moderation/report_review_tab.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_chat_repository.dart';
import 'helpers/pump_app.dart';

class FakeChatReports implements ChatReportRepository {
  FakeChatReports([this.open = const []]);

  final List<ChatReport> open;
  final sent = <(String, String, ChatReportReason, String?)>[];
  final closed = <(String, List<String>, String)>[];

  @override
  Stream<List<ChatReport>> watchOpen() => Stream.value(open);

  @override
  Future<void> submit({
    required String claimId,
    required String uid,
    required ChatReportReason reason,
    String? details,
  }) async {
    if (sent.any((s) => s.$1 == claimId && s.$2 == uid)) {
      throw AlreadyReported();
    }
    sent.add((claimId, uid, reason, details));
  }

  @override
  Future<void> close({
    required String claimId,
    required String itemTitle,
    required List<String> reportIds,
    required String reviewerUid,
    required String note,
  }) async => closed.add((claimId, reportIds, note));

  @override
  Future<List<ChatParticipant>> participants(String claimId) async => const [
    ChatParticipant(uid: 'finder', name: 'Bulan Kişi', isOwner: true),
    ChatParticipant(uid: 'u1', name: 'Talep Kişi', isOwner: false),
  ];
}

const report = ChatReport(
  id: 'i_u1_u1',
  claimId: 'i_u1',
  itemTitle: 'Siyah cüzdan',
  reason: ChatReportReason.harassment,
  createdBy: 'u1',
  details: 'Kaba konuştu',
);

const conversation = Conversation(
  id: 'i_u1',
  itemId: 'i',
  itemTitle: 'Siyah cüzdan',
  participantIds: ['finder', 'u1'],
);

void main() {
  Future<void> pump(
    WidgetTester t,
    Widget screen, {
    required FakeChatReports repo,
    UserRole role = UserRole.user,
    String uid = 'u1',
    Size size = const Size(400, 900),
    double scale = 1,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.reset);
    final messages = MessagesProvider(
      FakeChatRepository(
        conversations: const [conversation],
        messages: const [
          ChatMessage(id: 'm', senderId: 'finder', text: 'Merhaba'),
        ],
      ),
    )..start(uid);
    final chats = ChatReportsProvider(repo)
      ..start(uid, isStaff: role == UserRole.moderator);
    await t.pumpWidget(
      wrapAll(
        screen,
        FakeAuthProvider()..profile = testUser(role: role, uid: uid),
        messages: messages,
        chatReports: chats,
        textScale: scale,
      ),
    );
    await t.pumpAndSettle();
  }

  test('MD-T15 gönderim, tekrar engeli, doğrulama', () async {
    final repo = FakeChatReports();
    final p = ChatReportsProvider(repo)..start('u1', isStaff: false);
    expect(
      await p.submit('i_u1', ChatReportReason.other, '05321234567'),
      isNotNull,
    );
    expect(repo.sent, isEmpty);
    expect(await p.submit('i_u1', ChatReportReason.fraud, '  '), isNull);
    expect(repo.sent.single, ('i_u1', 'u1', ChatReportReason.fraud, null));
    expect(
      await p.submit('i_u1', ChatReportReason.fraud, ''),
      'Bu sohbeti zaten şikayet ettin.',
    );
  });

  testWidgets('MD-T16 sohbette bayrak ve uyarılı form', (t) async {
    final repo = FakeChatReports();
    await pump(t, const ChatScreen(claimId: 'i_u1'), repo: repo);
    await t.tap(find.byTooltip('Sohbeti şikayet et'));
    await t.pumpAndSettle();
    expect(find.text(chatReportNotice), findsOneWidget);
    await t.tap(find.text('Hakaret/taciz'));
    await t.tap(find.text('Gönder'));
    await t.pumpAndSettle();
    expect(repo.sent.single.$3, ChatReportReason.harassment);
  });

  testWidgets('MD-T17 kuyruk ve sonuçlandırma', (t) async {
    final repo = FakeChatReports([report]);
    await pump(
      t,
      const Scaffold(body: ReportReviewTab()),
      repo: repo,
      role: UserRole.moderator,
      uid: 'mod',
    );
    expect(find.text('• Hakaret/taciz: Kaba konuştu'), findsOneWidget);
    await t.tap(find.text('Sonuçlandır'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), 'Uyarı gerekli');
    await t.tap(find.widgetWithText(FilledButton, 'Sonuçlandır').last);
    await t.pumpAndSettle();
    expect(repo.closed.single.$1, 'i_u1');
    expect(repo.closed.single.$2, ['i_u1_u1']);
    expect(repo.closed.single.$3, 'Uyarı gerekli');
  });

  testWidgets('MD-T18 inceleme salt okunur', (t) async {
    await pump(
      t,
      const ChatReviewScreen(claimId: 'i_u1'),
      repo: FakeChatReports([report]),
      role: UserRole.moderator,
      uid: 'mod',
    );
    expect(find.text('İlan sahibi: Bulan Kişi'), findsOneWidget);
    expect(find.text('Talep eden: Talep Kişi'), findsOneWidget);
    expect(find.text('Merhaba'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('MD-T19 küçük ekran ×2 taşma yok', (t) async {
    for (final screen in const [
      ChatScreen(claimId: 'i_u1'),
      Scaffold(body: ReportReviewTab()),
      ChatReviewScreen(claimId: 'i_u1'),
    ]) {
      await pump(
        t,
        screen,
        repo: FakeChatReports([report]),
        role: UserRole.moderator,
        size: const Size(360, 640),
        scale: 2,
      );
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    }
  });
}
