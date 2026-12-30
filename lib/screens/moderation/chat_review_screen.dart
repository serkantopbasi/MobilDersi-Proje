import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/chat_report.dart';
import '../../models/message_models.dart';
import '../../providers/chat_reports_provider.dart';
import '../../providers/messages_provider.dart';
import '../messages/chat_bubble.dart';

/// Şikayet edilen sohbetin salt okunur görünümü (docs/modules/moderation.md §6).
class ChatReviewScreen extends StatefulWidget {
  const ChatReviewScreen({super.key, required this.claimId});

  final String claimId;

  @override
  State<ChatReviewScreen> createState() => _ChatReviewScreenState();
}

class _ChatReviewScreenState extends State<ChatReviewScreen> {
  late final Stream<List<ChatMessage>> _messages = context
      .read<MessagesProvider>()
      .watchMessages(widget.claimId);
  late final Future<List<ChatParticipant>> _people = context
      .read<ChatReportsProvider>()
      .participants(widget.claimId);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sohbet incelemesi')),
    body: FutureBuilder<List<ChatParticipant>>(
      future: _people,
      builder: (context, people) => StreamBuilder<List<ChatMessage>>(
        stream: _messages,
        builder: (context, snap) {
          if (snap.hasError || people.hasError) {
            return const Center(child: Text('Sohbet açılamadı.'));
          }
          if (!snap.hasData || !people.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final byUid = {for (final p in people.data!) p.uid: p};
          // Sağdaki balonlar talep edenindir.
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.fieldGap),
            children: [
              for (final p in people.data!) Text('${p.role}: ${p.name}'),
              const SizedBox(height: AppSpacing.fieldGap),
              for (final m in snap.data!)
                Column(
                  crossAxisAlignment: (byUid[m.senderId]?.isOwner ?? true)
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.end,
                  children: [
                    Text(
                      byUid[m.senderId]?.role ?? '',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    ChatBubble(
                      text: m.text,
                      id: m.id,
                      audio: m.audio,
                      durationSec: m.durationSec,
                      time: m.createdAt ?? DateTime.now(),
                      mine: !(byUid[m.senderId]?.isOwner ?? true),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    ),
  );
}
