import 'package:flutter/material.dart';

import '../../widgets/item_card.dart';

/// Sohbet ve mesaj listesinin ortak görünümü
/// (docs/modules/messaging-notifications.md §9).

String clockOf(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// "Bugün" / "Dün" / tarih.
String dayLabel(DateTime day, [DateTime? today]) {
  final now = today ?? DateTime.now();
  if (DateUtils.isSameDay(day, now)) return 'Bugün';
  if (DateUtils.isSameDay(day, DateTime(now.year, now.month, now.day - 1))) {
    return 'Dün';
  }
  return formatDate(day);
}

/// Benim balonumun ve ana düğmelerin gradyanı.
LinearGradient ownGradient(ColorScheme s) => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    s.primary,
    Color.alphaBlend(Colors.black.withValues(alpha: 0.18), s.primary),
  ],
);

class ChatAvatar extends StatelessWidget {
  const ChatAvatar(this.name, {super.key, this.size = 44});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = name.trim();
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: ownGradient(s),
        ),
        child: Text(
          t.isEmpty ? '?' : t.characters.first.toUpperCase(),
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            color: s.onPrimary,
            fontSize: size * 0.42,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

/// Yumuşak teal geçiş üzerinde soluk noktalar.
class ChatBackground extends StatelessWidget {
  const ChatBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(s.primary.withValues(alpha: 0.10), s.surface),
            Color.alphaBlend(s.primary.withValues(alpha: 0.03), s.surface),
          ],
        ),
      ),
      child: CustomPaint(
        painter: _Dots(s.primary.withValues(alpha: 0.10)),
        child: child,
      ),
    );
  }
}

class _Dots extends CustomPainter {
  const _Dots(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 28.0;
    var row = 0;
    for (var y = step / 2; y < size.height; y += step, row++) {
      for (var x = row.isEven ? step / 2 : step; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.4, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Dots old) => old.color != color;
}

/// Gün hapı ve "Yeni mesajlar" çizgisi.
class ChatDayChip extends StatelessWidget {
  const ChatDayChip(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class UnreadDivider extends StatelessWidget {
  const UnreadDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.tertiary;
    final line = Expanded(child: Divider(color: c.withValues(alpha: 0.5)));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          line,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              'Yeni mesajlar',
              style: TextStyle(color: c, fontWeight: FontWeight.w800),
            ),
          ),
          line,
        ],
      ),
    );
  }
}
