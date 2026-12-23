import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/data_errors.dart';
import '../core/sensitive_data.dart';
import '../models/claim_models.dart';
import '../models/message_models.dart';
import '../repositories/chat_repository.dart';

/// Gönderim sonucu başarısız olan mesaj; "Yeniden dene" için tutulur.
class FailedMessage {
  const FailedMessage(
    this.text,
    this.error, {
    this.audio,
    this.durationSec = 0,
  });
  final String text;
  final String error;
  final Uint8List? audio;
  final int durationSec;
}

/// Konuşma listesi ve mesaj gönderimi (docs/modules/messaging-notifications.md).
class MessagesProvider extends ChangeNotifier {
  MessagesProvider(this._repo);

  final ChatRepository _repo;
  StreamSubscription<List<Conversation>>? _sub;
  String? _uid;

  List<Conversation> conversations = const [];
  bool loading = false;
  String? error;
  final _failed = <String, List<FailedMessage>>{};

  String? get uid => _uid;

  int get totalUnread => conversations.fold(
    0,
    (n, c) => n + (_uid == null ? 0 : c.unreadFor(_uid!)),
  );

  Conversation? byId(String claimId) {
    for (final c in conversations) {
      if (c.id == claimId) return c;
    }
    return null;
  }

  List<FailedMessage> failedFor(String claimId) => _failed[claimId] ?? const [];

  void start(String uid) {
    if (_sub != null && _uid == uid) return;
    stop();
    _uid = uid;
    loading = true;
    _sub = _repo
        .watchConversations(uid)
        .listen(
          (list) {
            // Zamanı henüz gelmemiş (gönderilmekte olan) mesaj en yenidir.
            final latest = DateTime(9999);
            conversations = [...list]
              ..sort(
                (a, b) => (b.lastMessageAt ?? latest).compareTo(
                  a.lastMessageAt ?? latest,
                ),
              );
            loading = false;
            error = null;
            notifyListeners();
          },
          onError: (Object e) {
            error = dataErrorMessage(e);
            loading = false;
            notifyListeners();
          },
        );
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    _uid = null;
    loading = false;
    conversations = const [];
    error = null;
    _failed.clear();
  }

  void restart() {
    final uid = _uid;
    if (uid == null) return;
    stop();
    start(uid);
    notifyListeners();
  }

  Stream<List<ChatMessage>> watchMessages(String claimId) =>
      _repo.watchMessages(claimId);

  /// Metni doğrular; sorun varsa kullanıcıya gösterilecek mesajı döndürür.
  static String? validate(String text) {
    final t = text.trim();
    if (t.length > maxMessageLength) {
      return 'Mesaj en fazla $maxMessageLength karakter olabilir.';
    }
    if (containsSensitiveData(t)) {
      return 'Kimlik, kart, IBAN veya telefon numarası yazmayın.';
    }
    return null;
  }

  /// Boş ya da geçersiz metin gönderilmez. Sunucu reddederse mesaj
  /// [failedFor] listesine alınır.
  Future<void> send(Claim claim, String text) async {
    final uid = _uid;
    final t = text.trim();
    if (uid == null || t.isEmpty || validate(t) != null) return;
    try {
      await _repo.send(
        claim: claim,
        uid: uid,
        text: t,
        isNew: byId(claim.id) == null,
      );
    } catch (e) {
      _fail(claim.id, FailedMessage(t, dataErrorMessage(e)));
    }
  }

  Future<void> sendVoice(Claim claim, Uint8List audio, int durationSec) async {
    final uid = _uid;
    if (uid == null || audio.isEmpty) return;
    final seconds = durationSec.clamp(1, maxVoiceSeconds);
    try {
      await _repo.sendVoice(
        claim: claim,
        uid: uid,
        audio: audio,
        durationSec: seconds,
        isNew: byId(claim.id) == null,
      );
    } catch (e) {
      _fail(
        claim.id,
        FailedMessage(
          voicePreview,
          dataErrorMessage(e),
          audio: audio,
          durationSec: seconds,
        ),
      );
    }
  }

  void _fail(String claimId, FailedMessage message) {
    (_failed[claimId] ??= []).add(message);
    notifyListeners();
  }

  Future<void> retry(Claim claim, FailedMessage message) async {
    _failed[claim.id]?.remove(message);
    notifyListeners();
    final audio = message.audio;
    if (audio != null) {
      await sendVoice(claim, audio, message.durationSec);
    } else {
      await send(claim, message.text);
    }
  }

  Future<void> markRead(String claimId) async {
    final uid = _uid;
    if (uid == null || (byId(claimId)?.unreadFor(uid) ?? 0) == 0) return;
    try {
      await _repo.markRead(claimId, uid);
    } catch (_) {
      // Okundu bilgisi en iyi çabadır; bir sonraki açılışta yeniden denenir.
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
