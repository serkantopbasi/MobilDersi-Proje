import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

// Konuşma ve mesaj modelleri (docs/modules/messaging-notifications.md §3).

DateTime? _ts(Object? v) => v is Timestamp ? v.toDate() : null;
String _s(Object? v) => v is String ? v : '';

/// Bozuk base64 güvenli tarafta kalır: ses yok.
Uint8List? _audio(Object? v) {
  if (v is! String || v.isEmpty) return null;
  try {
    return base64Decode(v);
  } on FormatException {
    return null;
  }
}

/// En uzun mesaj ve liste önizlemesi.
const maxMessageLength = 1000;
const maxPreviewLength = 120;
const maxVoiceSeconds = 60;
const voicePreview = '🎤 Sesli mesaj';

/// `conversations/{claimId}`
class Conversation {
  const Conversation({
    required this.id,
    required this.itemId,
    required this.itemTitle,
    required this.participantIds,
    this.lastMessage = '',
    this.lastMessageAt,
    this.lastSenderId = '',
    this.unreadCount = const {},
    this.readAt = const {},
  });

  final String id;
  final String itemId;
  final String itemTitle;
  final List<String> participantIds;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final String lastSenderId;
  final Map<String, int> unreadCount;
  final Map<String, DateTime> readAt;

  int unreadFor(String uid) => unreadCount[uid] ?? 0;

  String peerOf(String uid) =>
      participantIds.firstWhere((p) => p != uid, orElse: () => '');

  factory Conversation.fromMap(String id, Map<String, dynamic> m) {
    final ids = m['participantIds'];
    final unread = m['unreadCount'];
    final read = m['readAt'];
    return Conversation(
      id: id,
      itemId: _s(m['itemId']),
      itemTitle: _s(m['itemTitle']),
      participantIds: ids is List ? ids.whereType<String>().toList() : const [],
      lastMessage: _s(m['lastMessage']),
      lastMessageAt: _ts(m['lastMessageAt']),
      lastSenderId: _s(m['lastSenderId']),
      unreadCount: {
        if (unread is Map)
          for (final e in unread.entries)
            if (e.value is int) '${e.key}': e.value as int,
      },
      readAt: {
        if (read is Map)
          for (final e in read.entries)
            if (e.value is Timestamp)
              '${e.key}': (e.value as Timestamp).toDate(),
      },
    );
  }
}

/// `conversations/{id}/messages/{mid}`
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    this.createdAt,
    this.pending = false,
    this.audio,
    this.durationSec = 0,
  });

  final String id;
  final String senderId;
  final String text;

  /// Sesli mesaj verisi; yazılı mesajda `null`.
  final Uint8List? audio;
  final int durationSec;

  bool get isVoice => audio != null;
  final DateTime? createdAt;

  /// Sunucuya henüz ulaşmadı.
  final bool pending;

  factory ChatMessage.fromMap(
    String id,
    Map<String, dynamic> m, {
    bool pending = false,
  }) => ChatMessage(
    id: id,
    senderId: _s(m['senderId']),
    text: _s(m['text']),
    createdAt: _ts(m['createdAt']),
    pending: pending,
    audio: m['type'] == 'voice' ? _audio(m['inlineAudio']) : null,
    durationSec: m['durationSec'] is int ? m['durationSec'] as int : 0,
  );
}
