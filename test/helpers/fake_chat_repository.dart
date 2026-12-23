import 'dart:async';
import 'dart:typed_data';

import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/models/message_models.dart';
import 'package:mobil_ders_projesi/repositories/chat_repository.dart';

class FakeChatRepository implements ChatRepository {
  FakeChatRepository({this.conversations = const [], this.messages = const []});

  List<Conversation> conversations;
  List<ChatMessage> messages;
  bool streamError = false;
  Object? sendError;

  final sent = <(String, String, bool)>[];
  final read = <(String, String)>[];

  @override
  Stream<List<Conversation>> watchConversations(String uid) => streamError
      ? Stream.error(Exception('x'))
      : Stream.value(conversations);

  @override
  Stream<List<ChatMessage>> watchMessages(String claimId) =>
      Stream.value(messages);

  @override
  Future<void> send({
    required Claim claim,
    required String uid,
    required String text,
    required bool isNew,
  }) async {
    if (sendError != null) throw sendError!;
    sent.add((claim.id, text, isNew));
  }

  final voices = <(String, int, int, bool)>[];

  @override
  Future<void> sendVoice({
    required Claim claim,
    required String uid,
    required Uint8List audio,
    required int durationSec,
    required bool isNew,
  }) async {
    if (sendError != null) throw sendError!;
    voices.add((claim.id, audio.length, durationSec, isNew));
  }

  @override
  Future<void> markRead(String claimId, String uid) async =>
      read.add((claimId, uid));
}
