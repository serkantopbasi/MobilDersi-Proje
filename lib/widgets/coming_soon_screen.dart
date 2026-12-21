import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'fade_slide_in.dart';
import 'section_header.dart';

/// "Yakında" ekranındaki, bugün çalışan bir sayfaya giden kısayol.
class ComingSoonShortcut {
  const ComingSoonShortcut({
    required this.icon,
    required this.label,
    required this.builder,
  });

  final IconData icon;
  final String label;
  final WidgetBuilder builder;
}

/// Henüz yapılmamış bölümler için dürüst yer tutucu: ne geleceğini söyler,
/// bugün aynı bilgiye nereden ulaşılacağını gösterir.
/// Şartname: `docs/prompts/user-role.md` §5g.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({
    super.key,
    required this.title,
    required this.description,
    this.icon = Icons.construction_outlined,
    this.hint,
    this.shortcuts = const [],
  });

  final String title;
  final String description;
  final IconData icon;

  /// Ne geleceğini anlatan kısa açıklama.
  final String? hint;
  final List<ComingSoonShortcut> shortcuts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              FadeSlideIn.staggered(
                0,
                child: Column(
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: scheme.primaryContainer,
                        ),
                        child: Icon(
                          icon,
                          size: 44,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      header: true,
                      child: Text(
                        description,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Bu bölüm bir sonraki sürümde eklenecek.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (hint != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        hint!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
              if (shortcuts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sectionGap),
                FadeSlideIn.staggered(
                  1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionHeader('Şimdilik buradan takip edebilirsin'),
                      Card(
                        child: Column(
                          children: [
                            for (final (i, s) in shortcuts.indexed) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                leading: Icon(s.icon, color: scheme.primary),
                                title: Text(s.label),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(builder: s.builder),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
