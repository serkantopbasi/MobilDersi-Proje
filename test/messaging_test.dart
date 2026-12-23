import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/models/message_models.dart';
import 'package:mobil_ders_projesi/providers/claims_provider.dart';
import 'package:mobil_ders_projesi/providers/messages_provider.dart';
import 'package:mobil_ders_projesi/screens/claims/claims_screen.dart';
import 'package:mobil_ders_projesi/screens/messages/chat_screen.dart';
import 'package:mobil_ders_projesi/screens/messages/conversations_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_chat_repository.dart';
import 'helpers/fake_claim_repositories.dart';
import 'helpers/pump_app.dart';

Conversation conv(
  String id, {
  String title = 'Bulunan cüzdan',
  DateTime? at,
  int unread = 0,
  DateTime? peerRead,
}) => Conversation(
  id: id,
  itemId: 'i1',
  itemTitle: title,
  participantIds: const ['u1', 'u2'],
  lastMessage: 'Merhaba',
  lastMessageAt: at ?? DateTime(2026, 12, 20),
  lastSenderId: 'u1',
  unreadCount: {'u2': unread},
  readAt: {'u1': ?peerRead},
);

final approved = testClaim(status: ClaimStatus.approved);

Future<MessagesProvider> started(FakeChatRepository repo) async {
  final p = MessagesProvider(repo)..start('u2');
  await Future<void>.value();
  await Future<void>.value();
  return p;
}

Future<MessagesProvider> pump(
  WidgetTester t,
  Widget screen,
  FakeChatRepository repo, {
  Claim? claim,
  List<Handover> handovers = const [],
  double scale = 1,
  Size size = const Size(800, 1600),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final claims = ClaimsProvider(
    FakeClaimRepository(mine: [claim ?? approved]),
    FakeMatchRepository(),
    FakeHandoverRepository(mine: handovers),
  )..start('u2', isStaff: false);
  final messages = MessagesProvider(repo)..start('u2');
  await t.pumpWidget(
    wrapAll(
      screen,
      FakeAuthProvider()..profile = testUser(uid: 'u2'),
      claims: claims,
      messages: messages,
      textScale: scale,
    ),
  );
  await t.pumpAndSettle();
  return messages;
}

void main() {
  test('MS-1 model okuma; bozuk veri güvenli', () {
    final c = Conversation.fromMap('x', {
      'participantIds': ['u1', 5, 'u2'],
      'unreadCount': {'u1': 'a', 'u2': 3},
      'readAt': {'u1': 'bozuk'},
    });
    expect(c.participantIds, ['u1', 'u2']);
    expect(c.unreadFor('u2'), 3);
    expect(c.unreadFor('u1'), 0);
    expect(c.readAt, isEmpty);
    expect(c.peerOf('u1'), 'u2');
    expect(ChatMessage.fromMap('m', {'text': 7}).text, '');
  });

  test('MS-2 en yeni önce; okunmamış toplamı; stop temizler', () async {
    final p = await started(
      FakeChatRepository(
        conversations: [
          conv('eski', at: DateTime(2026, 12, 1), unread: 2),
          conv('yeni', at: DateTime(2026, 12, 9), unread: 1),
        ],
      ),
    );
    expect(p.conversations.map((c) => c.id), ['yeni', 'eski']);
    expect(p.totalUnread, 3);
    p.stop();
    expect(p.conversations, isEmpty);
    expect(p.totalUnread, 0);
  });

  test('MS-4 gönderme kırpar, boş/geçersiz gönderilmez', () async {
    final repo = FakeChatRepository();
    final p = await started(repo);
    await p.send(approved, '   ');
    await p.send(approved, 'a' * 1001);
    await p.send(approved, '  Selam  ');
    expect(repo.sent, [('i1_u2', 'Selam', true)]);
  });

  test('MS-5 telefon/IBAN içeren metin reddedilir', () async {
    final repo = FakeChatRepository();
    final p = await started(repo);
    expect(MessagesProvider.validate('Ara: 0532 123 45 67'), isNotNull);
    await p.send(approved, 'Ara: 0532 123 45 67');
    expect(repo.sent, isEmpty);
  });

  test('MS-6 başarısız mesaj saklanır, yeniden denenir', () async {
    final repo = FakeChatRepository()..sendError = Exception('ağ');
    final p = await started(repo);
    await p.send(approved, 'Selam');
    expect(p.failedFor('i1_u2').single.text, 'Selam');
    repo.sendError = null;
    await p.retry(approved, p.failedFor('i1_u2').single);
    expect(p.failedFor('i1_u2'), isEmpty);
    expect(repo.sent.single.$2, 'Selam');
  });

  testWidgets('MS-3 liste boş durumu', (t) async {
    await pump(t, const ConversationsScreen(), FakeChatRepository());
    expect(find.text('Henüz mesaj yok.'), findsOneWidget);
  });

  testWidgets('MS-3b liste hatası ve yeniden dene', (t) async {
    await pump(
      t,
      const ConversationsScreen(),
      FakeChatRepository()..streamError = true,
    );
    expect(find.text('Yeniden dene'), findsOneWidget);
  });

  testWidgets('MS-7 Okundu/Gönderildi/Gönderiliyor ve gün ayırıcı', (t) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 0, 1);
    await pump(
      t,
      const ChatScreen(claimId: 'i1_u2'),
      FakeChatRepository(
        conversations: [
          conv('i1_u2', peerRead: today.add(const Duration(minutes: 1))),
        ],
        messages: [
          ChatMessage(
            id: '1',
            senderId: 'u2',
            text: 'eski',
            createdAt: DateTime(2026, 1, 5, 10),
          ),
          ChatMessage(
            id: '2',
            senderId: 'u2',
            text: 'yeni',
            createdAt: today.add(const Duration(minutes: 5)),
          ),
          const ChatMessage(id: '3', senderId: 'u2', text: 'x', pending: true),
        ],
      ),
    );
    expect(
      find.byWidgetPredicate((w) => w is Icon && w.semanticLabel == 'Okundu'),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is Icon && w.semanticLabel == 'Gönderildi',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is Icon && w.semanticLabel == 'Gönderiliyor',
      ),
      findsOneWidget,
    );
    expect(find.text('Bugün'), findsOneWidget);
    expect(find.text('05.01.2026'), findsOneWidget);
  });

  testWidgets('MS-8 teslim tamamlanınca salt okunur', (t) async {
    await pump(
      t,
      const ChatScreen(claimId: 'i1_u2'),
      FakeChatRepository(),
      handovers: [testHandover(status: HandoverStatus.completed)],
    );
    expect(find.text('Bu konuşma salt okunur.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('MS-8b onaylı olmayan talepte yazılamaz', (t) async {
    await pump(
      t,
      const ChatScreen(claimId: 'i1_u2'),
      FakeChatRepository(),
      claim: testClaim(),
    );
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('MS-4b ekrandan gönderme ve hassas veri uyarısı', (t) async {
    final repo = FakeChatRepository();
    await pump(t, const ChatScreen(claimId: 'i1_u2'), repo);
    await t.enterText(find.byType(TextField), '05321234567');
    await t.tap(find.byTooltip('Gönder'));
    await t.pump();
    expect(find.textContaining('telefon numarası yazmayın'), findsOneWidget);
    expect(repo.sent, isEmpty);
    await t.enterText(find.byType(TextField), 'Yarın uygun');
    await t.tap(find.byTooltip('Gönder'));
    await t.pumpAndSettle();
    expect(repo.sent.single.$2, 'Yarın uygun');
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, '');
  });

  testWidgets('MS-9 okunmamış varsa açılışta okundu işaretlenir', (t) async {
    final repo = FakeChatRepository(conversations: [conv('i1_u2', unread: 2)]);
    await pump(t, const ChatScreen(claimId: 'i1_u2'), repo);
    expect(repo.read, contains(('i1_u2', 'u2')));
  });

  testWidgets('MS-10 "Mesaj" yalnız onaylı talepte', (t) async {
    await pump(
      t,
      const ClaimsScreen(),
      FakeChatRepository(),
      claim: testClaim(),
    );
    expect(find.text('Mesaj'), findsNothing);
  });

  testWidgets('MS-10b onaylı talepte "Mesaj" sohbeti açar', (t) async {
    await pump(t, const ClaimsScreen(), FakeChatRepository());
    await t.tap(find.text('Mesaj'));
    await t.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(360, 640), 2.0),
  ]) {
    testWidgets('MS-11 taşma yok $size ×$scale', (t) async {
      final repo = FakeChatRepository(
        conversations: [
          conv('i1_u2', title: 'Çok uzun eşya başlığı ' * 3, unread: 120),
        ],
        messages: [
          ChatMessage(
            id: '1',
            senderId: 'u1',
            text: 'Uzun mesaj ' * 20,
            createdAt: DateTime(2026, 12, 1),
          ),
        ],
      );
      await pump(
        t,
        const ConversationsScreen(),
        repo,
        size: size,
        scale: scale,
      );
      expect(t.takeException(), isNull);
      await t.tap(find.byType(ConversationCard).first);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
