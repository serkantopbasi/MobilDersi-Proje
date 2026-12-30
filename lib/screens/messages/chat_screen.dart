import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/claim_models.dart';
import '../../models/message_models.dart';
import '../../providers/chat_reports_provider.dart';
import '../../providers/claims_provider.dart';
import '../../providers/messages_provider.dart';
import '../../services/voice_service.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/voice_widgets.dart';
import '../items/report_dialog.dart';
import 'chat_bubble.dart';
import 'chat_style.dart';

/// Sohbet (S-18): yalnız onaylı talepte yazılır; teslim kapanınca salt okunur.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.claimId});

  final String claimId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  late final MessagesProvider _messages;
  late final Stream<List<ChatMessage>> _stream;
  String? _inputError;
  int? _recordSeconds;
  VoicePlayer? _player;
  final _scroll = ScrollController();
  bool _showJump = false;

  /// Ekran açılırken okunmamış olan ilk mesaj bundan sonradır.
  DateTime? _readBefore;
  bool _hadUnread = false;

  @override
  void initState() {
    super.initState();
    _messages = context.read<MessagesProvider>();
    _stream = _messages.watchMessages(widget.claimId);
    _player = context.read<VoicePlayer?>();
    // Okundu işaretlenmeden önceki durum, "Yeni mesajlar" çizgisi için saklanır.
    final c = _messages.byId(widget.claimId);
    final uid = _messages.uid ?? '';
    _hadUnread = (c?.unreadFor(uid) ?? 0) > 0;
    _readBefore = c?.readAt[uid];
    _scroll.addListener(() {
      final show = _scroll.offset > 240;
      if (show != _showJump) setState(() => _showJump = show);
    });
  }

  @override
  void dispose() {
    // Ekrandan çıkınca ses susar (ağaç kapanırken bildirim yapılmaz).
    final player = _player;
    if (player != null) Future.microtask(player.stop);
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(Claim claim) {
    final error = MessagesProvider.validate(_text.text);
    setState(() => _inputError = error);
    if (error != null || _text.text.trim().isEmpty) return;
    final value = _text.text;
    _text.clear();
    _messages.send(claim, value);
  }

  List<Widget> _timeline(
    List<ChatMessage> list,
    String uid,
    DateTime? peerReadAt,
    List<FailedMessage> failed,
    Claim? claim,
  ) {
    final children = <Widget>[];
    DateTime? day;
    var unreadShown = false;
    for (var i = 0; i < list.length; i++) {
      final m = list[i];
      final at = m.createdAt ?? DateTime.now();
      if (day == null || !DateUtils.isSameDay(day, at)) {
        children.add(ChatDayChip(dayLabel(at)));
        day = at;
      }
      final mine = m.senderId == uid;
      if (_hadUnread &&
          !unreadShown &&
          !mine &&
          (_readBefore == null || at.isAfter(_readBefore!))) {
        children.add(const UnreadDivider());
        unreadShown = true;
      }
      final next = i + 1 < list.length ? list[i + 1] : null;
      final grouped =
          next != null &&
          next.senderId == m.senderId &&
          (next.createdAt ?? DateTime.now()).difference(at).inMinutes < 5 &&
          DateUtils.isSameDay(next.createdAt ?? DateTime.now(), at);
      children.add(
        ChatBubble(
          text: m.text,
          id: m.id,
          audio: m.audio,
          durationSec: m.durationSec,
          time: at,
          mine: mine,
          tail: !grouped,
          delivery: !mine
              ? null
              : m.pending
              ? Delivery.sending
              : peerReadAt != null && !at.isAfter(peerReadAt)
              ? Delivery.read
              : Delivery.sent,
        ),
      );
    }
    for (final f in failed) {
      children.add(
        ChatBubble(
          text: f.text,
          mine: true,
          failure: 'Gönderilemedi. ${f.error}',
          onRetry: claim == null ? null : () => _messages.retry(claim, f),
        ),
      );
    }
    return children;
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.watch<MessagesProvider>();
    final claims = context.watch<ClaimsProvider>();
    final uid = messages.uid ?? '';
    final conversation = messages.byId(widget.claimId);
    final theme = Theme.of(context);
    final chatReports = context.read<ChatReportsProvider?>();

    Claim? claim;
    for (final c in [...claims.myClaims, ...claims.incomingClaims]) {
      if (c.id == widget.claimId) claim = c;
    }
    var open = claim?.status == ClaimStatus.approved;
    for (final h in claims.myHandovers) {
      if (h.id == widget.claimId &&
          (h.status == HandoverStatus.completed ||
              h.status == HandoverStatus.cancelled)) {
        open = false;
      }
    }

    if ((conversation?.unreadFor(uid) ?? 0) > 0) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _messages.markRead(widget.claimId),
      );
    }
    final peerReadAt = conversation?.readAt[conversation.peerOf(uid)];
    final failed = messages.failedFor(widget.claimId);
    final recorder = context.read<VoiceRecorder?>();
    final peer = claim != null && claim.itemOwnerId == uid
        ? claim.claimantName
        : 'İlan sahibi';
    final item = conversation?.itemTitle ?? claim?.itemTitle ?? 'Sohbet';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        actions: [
          // Konuşma başlamadan şikayet edilecek bir şey yoktur.
          if (chatReports != null &&
              (conversation?.participantIds.contains(uid) ?? false))
            IconButton(
              tooltip: 'Sohbeti şikayet et',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () =>
                  showChatReportDialog(context, chatReports, widget.claimId),
            ),
        ],
        title: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Row(
            children: [
              ChatAvatar(peer, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      peer,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      item,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
        ),
      ),
      body: ChatBackground(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: StreamBuilder<List<ChatMessage>>(
                      stream: _stream,
                      builder: (context, snap) {
                        // Konuşma henüz yoksa okunacak mesaj da yoktur.
                        if (snap.hasError && conversation != null) {
                          return const Center(
                            child: Text('Mesajlar yüklenemedi.'),
                          );
                        }
                        if (!snap.hasData && !snap.hasError) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final list = snap.data ?? const <ChatMessage>[];
                        if (list.isEmpty && failed.isEmpty) {
                          return const _EmptyChat();
                        }
                        // Ters liste: en yeni altta ve görünürde.
                        return ListView(
                          controller: _scroll,
                          reverse: true,
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                          children: _timeline(
                            list,
                            uid,
                            peerReadAt,
                            failed,
                            claim,
                          ).reversed.toList(),
                        );
                      },
                    ),
                  ),
                  if (_showJump)
                    Positioned(
                      right: 12,
                      bottom: 8,
                      child: IconButton.filledTonal(
                        tooltip: 'En yeni mesaja in',
                        icon: const Icon(Icons.keyboard_double_arrow_down),
                        onPressed: () => _scroll.animateTo(
                          0,
                          duration: AppMotion.normal,
                          curve: AppMotion.enter,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                child: open && claim != null
                    ? _composer(claim, recorder)
                    : const _ReadOnlyBar(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _composer(Claim claim, VoiceRecorder? recorder) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final recording = _recordSeconds != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (recording)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Sesli mesajlar şikayet halinde moderatörce incelenebilir.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: AnimatedContainer(
                duration: AppMotion.fast,
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: s.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: recording ? s.error : s.outlineVariant,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: s.shadow.withValues(alpha: 0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: recording
                    ? _RecordingBar(_recordSeconds!)
                    : TextField(
                        controller: _text,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: 'Mesaj yaz',
                          hintMaxLines: 1,
                          errorText: _inputError,
                          errorMaxLines: 3,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 8),
            // Metin boşken mikrofon, doluyken gönder.
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _text,
              builder: (context, value, _) {
                final mic = recorder != null && value.text.trim().isEmpty;
                return AnimatedSwitcher(
                  duration: AppMotion.fast,
                  transitionBuilder: (child, a) => ScaleTransition(
                    scale: a,
                    child: FadeTransition(opacity: a, child: child),
                  ),
                  child: mic
                      ? VoiceRecordButton(
                          key: const ValueKey('mic'),
                          recorder: recorder,
                          onRecordingChanged: (v) =>
                              setState(() => _recordSeconds = v),
                          onSend: (audio, seconds) =>
                              _messages.sendVoice(claim, audio, seconds),
                        )
                      : IconButton.filled(
                          key: const ValueKey('send'),
                          tooltip: 'Gönder',
                          constraints: const BoxConstraints.tightFor(
                            width: 48,
                            height: 48,
                          ),
                          onPressed: () => _send(claim),
                          icon: const Icon(Icons.send_rounded),
                        ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat();

  @override
  Widget build(BuildContext context) => const Center(
    child: SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.screenPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconBadge(Icons.waving_hand_outlined, size: 56),
          SizedBox(height: 12),
          Text(
            'Henüz mesaj yok. Teslim için buradan yazışabilirsiniz.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class _ReadOnlyBar extends StatelessWidget {
  const _ReadOnlyBar();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(28),
    ),
    child: const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline, size: 18),
        SizedBox(width: 8),
        Flexible(child: Text('Bu konuşma salt okunur.')),
      ],
    ),
  );
}

class _RecordingBar extends StatelessWidget {
  const _RecordingBar(this.seconds);

  final int seconds;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: Row(
      children: [
        Icon(
          Icons.fiber_manual_record,
          color: Theme.of(context).colorScheme.error,
        ),
        const SizedBox(width: 6),
        Text(formatSeconds(seconds)),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            '‹ İptal için sola kaydır',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}
