import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'action_tile.dart';
import 'guest_prompt.dart';

/// Giriş/Kayıt alt sayfası (AppBar kapsülünden açılır).
/// Şartname: `docs/prompts/home-redesign.md` §2.1.
Future<void> showGuestSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          0,
          AppSpacing.screenPadding,
          20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _SheetLogo(),
            const SizedBox(height: 14),
            Builder(
              builder: (context) {
                final theme = Theme.of(context);
                return Column(
                  children: [
                    Text(
                      'Aramıza katıl',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Bulan Var ile kaybolanları bulunanlara ulaştır.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            const _Benefit(
              Icons.campaign_outlined,
              ActionTone.primary,
              'İlan ver',
              'Kaybettiğin ya da bulduğun eşyayı paylaş.',
            ),
            const _Benefit(
              Icons.back_hand_outlined,
              ActionTone.accent,
              'Talep et',
              'Eşyanı sahiplen, güvenle teslim al.',
            ),
            const _Benefit(
              Icons.notifications_active_outlined,
              ActionTone.neutral,
              'Bildirim al',
              'Eşleşme ve durum haberleri anında sana ulaşsın.',
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: () {
                Navigator.of(sheet).pop();
                GuestPrompt.openLogin(context);
              },
              child: const Text('Giriş yap'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: () {
                Navigator.of(sheet).pop();
                GuestPrompt.openRegister(context);
              },
              child: const Text('Kayıt ol'),
            ),
            TextButton(
              onPressed: () => Navigator.of(sheet).pop(),
              child: const Text('Şimdilik göz atmaya devam et'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Logo, yumuşak teal hâle içinde.
class _SheetLogo extends StatelessWidget {
  const _SheetLogo();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Center(
      child: ExcludeSemantics(
        child: Container(
          width: 104,
          height: 104,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                s.primary.withValues(alpha: 0.18),
                s.primary.withValues(alpha: 0.04),
              ],
            ),
          ),
          child: Image.asset('assets/logo/logo.png', height: 72),
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.icon, this.tone, this.title, this.text);

  final IconData icon;
  final ActionTone tone;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon, tone: tone, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                Text(
                  text,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// AppBar'daki davet: ikonun solunda "Aramıza katıl" yazısı belirir, okunur,
/// sonra ikona doğru kayıp solar; ikonun zemini açık tondan ana renge geçer.
/// Zamanlayıcı yok; hareket azaltmada yazı statik, ikon son renkte.
class GuestJoinAction extends StatefulWidget {
  const GuestJoinAction({super.key});

  @override
  State<GuestJoinAction> createState() => _GuestJoinActionState();
}

class _GuestJoinActionState extends State<GuestJoinAction>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );
  bool _started = false;
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.of(context).disableAnimations;
    if (!_started && !_reduced) {
      _started = true;
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static double _seg(double v, double a, double b) =>
      ((v - a) / (b - a)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final v = _reduced ? 0.5 : _c.value;
        final inT = Curves.easeOutCubic.transform(_seg(v, 0, 0.11));
        final outT = Curves.easeInCubic.transform(_seg(v, 0.64, 0.86));
        final colorT = Curves.easeInOut.transform(_seg(v, 0.82, 1));
        final done = !_reduced && _c.isCompleted;
        final textOpacity = (inT * (1 - outT)).clamp(0.0, 1.0);
        final dx = -18 * (1 - inT) + 36 * outT;
        final pulse = 1 + 0.2 * math.sin(math.pi * _seg(v, 0.84, 1));
        final bg = Color.lerp(s.primaryContainer, s.primary, colorT)!;
        final fg = Color.lerp(s.onPrimaryContainer, s.onPrimary, colorT)!;
        final label = Text(
          'Aramıza katıl',
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.fade,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        );
        // Yazı + ikon tek bitişik kapsül; tek renk ailesi.
        return Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Transform.scale(
            scale: pulse,
            child: Material(
              color: bg,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => showGuestSheet(context),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!done)
                      Flexible(
                        child: ClipRect(
                          child: Align(
                            alignment: Alignment.centerRight,
                            widthFactor: 1 - outT,
                            child: Opacity(
                              opacity: textOpacity,
                              child: Transform.translate(
                                offset: Offset(dx, 0),
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 16),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 110,
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: label,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: 'Giriş yap veya kayıt ol',
                      color: fg,
                      icon: const Icon(Icons.person_add_alt_1),
                      onPressed: () => showGuestSheet(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
