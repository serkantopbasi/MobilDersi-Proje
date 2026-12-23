import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/message_models.dart';
import 'package:mobil_ders_projesi/screens/messages/chat_screen.dart';
import 'package:mobil_ders_projesi/screens/messages/chat_style.dart';
import 'package:mobil_ders_projesi/screens/messages/conversations_screen.dart';

import 'helpers/fake_chat_repository.dart';
import 'messaging_test.dart' show conv, pump;

ChatMessage msg(String id, String from, String text, DateTime at) =>
    ChatMessage(id: id, senderId: from, text: text, createdAt: at);

void main() {
  final base = DateTime(2026, 12, 20, 10);

  testWidgets('MS-40 okunmamışlardan önce "Yeni mesajlar" çizgisi', (t) async {
    await pump(
      t,
      const ChatScreen(claimId: 'i1_u2'),
      FakeChatRepository(
        conversations: [conv('i1_u2', unread: 1)],
        messages: [msg('1', 'u1', 'selam', base)],
      ),
    );
    expect(find.text('Yeni mesajlar'), findsOneWidget);
  });

  testWidgets('MS-41 uzun basınca mesaj kopyalanır', (t) async {
    await pump(
      t,
      const ChatScreen(claimId: 'i1_u2'),
      FakeChatRepository(messages: [msg('1', 'u1', 'kopyala beni', base)]),
    );
    expect(find.text('Yeni mesajlar'), findsNothing);
    final copied = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    await t.longPress(find.text('kopyala beni'));
    await t.pump();
    expect(find.text('Mesaj kopyalandı.'), findsOneWidget);
    expect(copied, ['kopyala beni']);
  });

  testWidgets('MS-42 yukarı kaydırınca aşağı in düğmesi çıkar ve iner', (
    t,
  ) async {
    await pump(
      t,
      const ChatScreen(claimId: 'i1_u2'),
      FakeChatRepository(
        messages: [
          for (var i = 0; i < 40; i++)
            msg('$i', 'u1', 'mesaj $i', base.add(Duration(minutes: i))),
        ],
      ),
      size: const Size(400, 700),
    );
    expect(find.byTooltip('En yeni mesaja in'), findsNothing);
    await t.drag(find.byType(ListView), const Offset(0, 600));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('En yeni mesaja in'));
    await t.pumpAndSettle();
    expect(find.text('mesaj 39'), findsOneWidget);
    expect(find.byTooltip('En yeni mesaja in'), findsNothing);
  });

  testWidgets('MS-43 arama ve "Okunmamış" süzgeci', (t) async {
    await pump(
      t,
      const ConversationsScreen(),
      FakeChatRepository(
        conversations: [
          conv('a', title: 'Siyah cüzdan'),
          conv('b', title: 'Anahtarlık', unread: 2),
        ],
      ),
    );
    await t.tap(find.text('Okunmamış'));
    await t.pumpAndSettle();
    expect(find.byType(ConversationCard), findsOneWidget);
    expect(find.text('Anahtarlık'), findsOneWidget);
    await t.tap(find.text('Tümü'));
    await t.enterText(find.byType(TextField), 'cüzdan');
    await t.pumpAndSettle();
    expect(find.text('Siyah cüzdan'), findsOneWidget);
    expect(find.text('Anahtarlık'), findsNothing);
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pumpAndSettle();
    expect(find.text('Eşleşen konuşma yok.'), findsOneWidget);
  });

  testWidgets('MS-44 başlıkta karşı taraf ve eşya adı', (t) async {
    await pump(t, const ChatScreen(claimId: 'i1_u2'), FakeChatRepository());
    final bar = find.byType(AppBar);
    expect(
      find.descendant(of: bar, matching: find.text('İlan sahibi')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bar, matching: find.text('Bulunan cüzdan')),
      findsOneWidget,
    );
    expect(find.byType(ChatAvatar), findsOneWidget);
  });

  testWidgets('MS-45 küçük ekran ×2: sohbet ve liste taşmaz', (t) async {
    final repo = FakeChatRepository(
      conversations: [conv('i1_u2', title: 'Uzun başlık ' * 6, unread: 3)],
      messages: [msg('1', 'u1', 'Uzun mesaj ' * 30, base)],
    );
    for (final screen in [
      const ConversationsScreen(),
      const ChatScreen(claimId: 'i1_u2'),
    ]) {
      await pump(t, screen, repo, size: const Size(320, 568), scale: 2);
      final e = t.takeException();
      expect(e, isNull);
    }
  });

  test('gün etiketi', () {
    final today = DateTime(2026, 12, 23);
    expect(dayLabel(DateTime(2026, 12, 23, 9), today), 'Bugün');
    expect(dayLabel(DateTime(2026, 12, 22), today), 'Dün');
    expect(dayLabel(DateTime(2026, 1, 5), today), '05.01.2026');
  });
}
