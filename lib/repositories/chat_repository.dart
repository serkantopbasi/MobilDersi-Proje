import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';
import '../models/claim_models.dart';
import '../models/message_models.dart';

/// Talebe bağlı yazışma (docs/modules/messaging-notifications.md).
abstract class ChatRepository {
  Stream<List<Conversation>> watchConversations(String uid);

  /// Eskiden yeniye.
  Stream<List<ChatMessage>> watchMessages(String claimId);

  /// [isNew]: konuşma belgesi henüz yoksa ilk mesajla birlikte oluşturulur.
  Future<void> send({
    required Claim claim,
    required String uid,
    required String text,
    required bool isNew,
  });

  Future<void> sendVoice({
    required Claim claim,
    required String uid,
    required Uint8List audio,
    required int durationSec,
    required bool isNew,
  });

  Future<void> markRead(String claimId, String uid);
}

class FirestoreChatRepository implements ChatRepository {
  FirestoreChatRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _conversations =>
      _db.collection('conversations');

  @override
  Stream<List<Conversation>> watchConversations(String uid) => _conversations
      .where('participantIds', arrayContains: uid)
      .snapshots()
      .map(
        (s) => [for (final d in s.docs) Conversation.fromMap(d.id, d.data())],
      );

  @override
  Stream<List<ChatMessage>> watchMessages(String claimId) => _conversations
      .doc(claimId)
      .collection('messages')
      .orderBy('createdAt')
      .snapshots(includeMetadataChanges: true)
      .map(
        (s) => [
          for (final d in s.docs)
            ChatMessage.fromMap(
              d.id,
              d.data(),
              pending: d.metadata.hasPendingWrites,
            ),
        ],
      );

  @override
  Future<void> send({
    required Claim claim,
    required String uid,
    required String text,
    required bool isNew,
  }) => _post(
    claim,
    uid,
    isNew,
    text.length > maxPreviewLength ? text.substring(0, maxPreviewLength) : text,
    {'type': 'text', 'text': text},
  );

  @override
  Future<void> sendVoice({
    required Claim claim,
    required String uid,
    required Uint8List audio,
    required int durationSec,
    required bool isNew,
  }) => _post(claim, uid, isNew, voicePreview, {
    'type': 'voice',
    'inlineAudio': base64Encode(audio),
    'durationSec': durationSec,
  });

  /// Konuşma özeti ve mesaj tek toplu yazımda.
  Future<void> _post(
    Claim claim,
    String uid,
    bool isNew,
    String preview,
    Map<String, Object> content,
  ) => whenOnline(_db, () {
    final doc = _conversations.doc(claim.id);
    final now = FieldValue.serverTimestamp();
    final peer = uid == claim.itemOwnerId
        ? claim.claimantId
        : claim.itemOwnerId;
    final batch = _db.batch();
    if (isNew) {
      batch.set(doc, {
        'claimId': claim.id,
        'itemId': claim.itemId,
        'itemTitle': claim.itemTitle,
        'participantIds': [claim.itemOwnerId, claim.claimantId],
        'lastMessage': preview,
        'lastMessageAt': now,
        'lastSenderId': uid,
        'unreadCount': {uid: 0, peer: 1},
        'readAt': {uid: now},
        'createdAt': now,
      });
    } else {
      batch.update(doc, {
        'lastMessage': preview,
        'lastMessageAt': now,
        'lastSenderId': uid,
        'unreadCount.$uid': 0,
        'unreadCount.$peer': FieldValue.increment(1),
        'readAt.$uid': now,
      });
    }
    batch.set(doc.collection('messages').doc(), {
      'senderId': uid,
      ...content,
      'createdAt': now,
    });
    return batch.commit();
  });

  @override
  Future<void> markRead(String claimId, String uid) =>
      _conversations.doc(claimId).update({
        'unreadCount.$uid': 0,
        'readAt.$uid': FieldValue.serverTimestamp(),
      });
}
