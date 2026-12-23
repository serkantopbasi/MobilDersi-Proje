import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/voice_widgets.dart';
import 'chat_style.dart';

/// Kendi mesajımın durumu.
enum Delivery {
  sending(Icons.schedule, 'Gönderiliyor'),
  sent(Icons.check, 'Gönderildi'),
  read(Icons.done_all, 'Okundu');

  const Delivery(this.icon, this.label);
  final IconData icon;
  final String label;
}

class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    required this.text,
    required this.mine,
    this.time,
    this.delivery,
    this.failure,
    this.onRetry,
    this.tail = true,
    this.id,
    this.audio,
    this.durationSec = 0,
  });

  final String text;
  final bool mine;
  final DateTime? time;
  final Delivery? delivery;

  /// Gönderilemediyse gösterilecek açıklama.
  final String? failure;
  final VoidCallback? onRetry;

  /// Grubun son balonu: gönderen tarafın alt köşesi sivri.
  final bool tail;
  final String? id;
  final Uint8List? audio;
  final int durationSec;

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(const SnackBar(content: Text('Mesaj kopyalandı.')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final fg = mine ? s.onPrimary : s.onSurface;
    final meta = fg.withValues(alpha: 0.75);
    const r = Radius.circular(20);
    final sharp = tail ? const Radius.circular(4) : r;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: audio == null ? () => _copy(context) : null,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.76,
          ),
          margin: EdgeInsets.only(top: 1.5, bottom: tail ? 6 : 1.5),
          padding: const EdgeInsets.fromLTRB(14, 9, 12, 7),
          decoration: BoxDecoration(
            gradient: mine ? ownGradient(s) : null,
            color: mine ? null : s.surface,
            borderRadius: BorderRadius.only(
              topLeft: r,
              topRight: r,
              bottomLeft: mine ? r : sharp,
              bottomRight: mine ? sharp : r,
            ),
            boxShadow: [
              BoxShadow(
                color: (mine ? s.primary : s.shadow).withValues(alpha: 0.14),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Align(
                widthFactor: 1,
                alignment: Alignment.centerLeft,
                child: audio != null
                    ? VoicePlayButton(
                        id: id!,
                        audio: audio!,
                        durationSec: durationSec,
                        color: fg,
                      )
                    : Text(
                        text,
                        style: theme.textTheme.bodyLarge?.copyWith(color: fg),
                      ),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (time != null)
                    Text(
                      clockOf(time!),
                      style: theme.textTheme.labelSmall?.copyWith(color: meta),
                    ),
                  if (delivery != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      delivery!.icon,
                      size: 15,
                      color: delivery == Delivery.read
                          ? const Color(0xFFB6F3FF)
                          : meta,
                      semanticLabel: delivery!.label,
                    ),
                  ],
                ],
              ),
              if (failure != null)
                Text(
                  failure!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              if (onRetry != null)
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: fg),
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Yeniden dene'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
