import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/models/message_models.dart';
import 'package:mobil_ders_projesi/providers/claims_provider.dart';
import 'package:mobil_ders_projesi/providers/messages_provider.dart';
import 'package:mobil_ders_projesi/screens/messages/chat_screen.dart';
import 'package:mobil_ders_projesi/services/voice_service.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_chat_repository.dart';
import 'helpers/fake_claim_repositories.dart';
import 'helpers/pump_app.dart';

class FakeRecorder implements VoiceRecorder {
  bool allowed = true;
  int cancelled = 0;
  int stopped = 0;

  @override
  Future<bool> start() async => allowed;

  @override
  Future<Uint8List?> stop() async {
    stopped++;
    return Uint8List.fromList([1, 2, 3]);
  }

  @override
  Future<void> cancel() async => cancelled++;
}

class FakePlayer extends VoicePlayer {
  String? _id;

  @override
  String? get playingId => _id;

  @override
  Future<void> play(String id, Uint8List bytes) async {
    _id = id;
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    _id = null;
    notifyListeners();
  }
}

final approved = testClaim(status: ClaimStatus.approved);

Future<void> pump(
  WidgetTester t, {
  required FakeChatRepository repo,
  FakeRecorder? recorder,
  FakePlayer? player,
  double scale = 1,
  Size size = const Size(800, 1600),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final claims = ClaimsProvider(
    FakeClaimRepository(mine: [approved]),
    FakeMatchRepository(),
    FakeHandoverRepository(),
  )..start('u2', isStaff: false);
  await t.pumpWidget(
    wrapAll(
      const ChatScreen(claimId: 'i1_u2'),
      FakeAuthProvider()..profile = testUser(uid: 'u2'),
      claims: claims,
      messages: MessagesProvider(repo)..start('u2'),
      recorder: recorder ?? FakeRecorder(),
      player: player ?? FakePlayer(),
      textScale: scale,
    ),
  );
  await t.pumpAndSettle();
}

/// Mikrofona basılı tutar, [seconds] bekler, [dx] kaydırıp bırakır.
Future<void> hold(WidgetTester t, int seconds, {double dx = 0}) async {
  final g = await t.startGesture(t.getCenter(find.byIcon(Icons.mic)));
  await t.pump(const Duration(milliseconds: 600));
  for (var i = 0; i < seconds; i++) {
    await t.pump(const Duration(seconds: 1));
  }
  if (dx != 0) await g.moveBy(Offset(dx, 0));
  await g.up();
  await t.pump();
}

void main() {
  test('MS-30 sesli mesaj okuma; bozuk base64 ve yazı güvenli', () {
    final v = ChatMessage.fromMap('1', {
      'type': 'voice',
      'inlineAudio': 'AQID',
      'durationSec': 7,
    });
    expect(v.isVoice, isTrue);
    expect(v.audio, [1, 2, 3]);
    expect(v.durationSec, 7);
    expect(
      ChatMessage.fromMap('2', {'type': 'voice', 'inlineAudio': '%%'}).isVoice,
      isFalse,
    );
    expect(ChatMessage.fromMap('3', {'type': 'text'}).isVoice, isFalse);
  });

  test('MS-31 süre sınırlanır; başarısız ses yeniden denenir', () async {
    final repo = FakeChatRepository()..sendError = Exception('x');
    final p = MessagesProvider(repo)..start('u2');
    await Future<void>.value();
    await p.sendVoice(approved, Uint8List(3), 75);
    final failed = p.failedFor('i1_u2').single;
    expect(failed.durationSec, 60);
    repo.sendError = null;
    await p.retry(approved, failed);
    expect(repo.voices, [('i1_u2', 3, 60, true)]);
    expect(p.failedFor('i1_u2'), isEmpty);
    await p.sendVoice(approved, Uint8List(0), 3);
    expect(repo.voices, hasLength(1));
  });

  testWidgets('MS-32 basılı tut-bırak gönderir; yazı varken mikrofon yok', (
    t,
  ) async {
    final repo = FakeChatRepository();
    await pump(t, repo: repo);
    await hold(t, 3);
    await t.pumpAndSettle();
    expect(repo.voices.single.$3, 3);
    await t.enterText(find.byType(TextField), 'selam');
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.mic), findsNothing);
    expect(find.byTooltip('Gönder'), findsOneWidget);
  });

  testWidgets('MS-32b sola kaydır iptal; çok kısa kayıt atılır', (t) async {
    final repo = FakeChatRepository();
    final recorder = FakeRecorder();
    await pump(t, repo: repo, recorder: recorder);
    await hold(t, 2, dx: -150);
    expect(recorder.cancelled, 1);
    await hold(t, 0);
    expect(recorder.cancelled, 2);
    expect(find.text('Kayıt çok kısa.'), findsOneWidget);
    expect(repo.voices, isEmpty);
  });

  testWidgets('MS-32c kayıt sırasında sayaç ve uyarı; kısa dokunuş ipucu', (
    t,
  ) async {
    await pump(t, repo: FakeChatRepository());
    await t.tap(find.byIcon(Icons.mic));
    await t.pump();
    expect(find.text('Kaydetmek için basılı tutun.'), findsOneWidget);
    final g = await t.startGesture(t.getCenter(find.byIcon(Icons.mic)));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('0:02'), findsOneWidget);
    expect(find.textContaining('moderatörce incelenebilir'), findsOneWidget);
    await g.up();
    await t.pumpAndSettle();
    expect(find.textContaining('moderatörce incelenebilir'), findsNothing);
  });

  testWidgets('MS-33 mikrofon izni yoksa açıklama, gönderim yok', (t) async {
    final repo = FakeChatRepository();
    await pump(t, repo: repo, recorder: FakeRecorder()..allowed = false);
    await hold(t, 2);
    expect(find.textContaining('mikrofon izni gerekli'), findsOneWidget);
    expect(repo.voices, isEmpty);
  });

  testWidgets('MS-34 60 saniyede kendiliğinden bir kez gönderilir', (t) async {
    final repo = FakeChatRepository();
    final recorder = FakeRecorder();
    await pump(t, repo: repo, recorder: recorder);
    await hold(t, 62);
    await t.pumpAndSettle();
    expect(repo.voices.single.$3, 60);
    expect(recorder.stopped, 1);
  });

  testWidgets('MS-35 balonda süre; oynat ve durdur', (t) async {
    final player = FakePlayer();
    await pump(
      t,
      repo: FakeChatRepository(
        messages: [
          ChatMessage(
            id: 'v1',
            senderId: 'u1',
            text: '',
            audio: Uint8List(3),
            durationSec: 12,
            createdAt: DateTime(2026, 12, 20),
          ),
        ],
      ),
      player: player,
    );
    expect(find.text('0:12'), findsOneWidget);
    await t.tap(find.byTooltip('Sesli mesajı oynat'));
    await t.pumpAndSettle();
    expect(player.playingId, 'v1');
    await t.tap(find.byTooltip('Durdur'));
    await t.pumpAndSettle();
    expect(player.playingId, isNull);
  });

  testWidgets('MS-36 küçük ekran ve büyük yazıda kayıt taşmaz', (t) async {
    await pump(
      t,
      repo: FakeChatRepository(),
      size: const Size(320, 568),
      scale: 2,
    );
    final g = await t.startGesture(t.getCenter(find.byIcon(Icons.mic)));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
    await g.up();
    await t.pumpAndSettle();
  });
}
