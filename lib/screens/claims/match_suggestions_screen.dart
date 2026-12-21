import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/claims_provider.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/fade_slide_in.dart';
import '../items/item_detail_screen.dart';

/// Eşleşme önerileri (S-13): kayıp ilanlarıma gelen öneriler.
class MatchSuggestionsScreen extends StatelessWidget {
  const MatchSuggestionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final claims = context.watch<ClaimsProvider>();
    final theme = Theme.of(context);
    final matches = claims.visibleMyMatches;
    return Scaffold(
      appBar: AppBar(title: const Text('Eşleşme önerileri')),
      body: StateListBody(
        loading: claims.loading,
        error: claims.error,
        onRetry: claims.restart,
        isEmpty: matches.isEmpty,
        emptyIcon: Icons.link_off,
        emptyTitle: 'Henüz eşleşme önerisi yok.',
        children: [
          for (final (n, m) in matches.indexed)
            FadeSlideIn.staggered(
              n,
              key: ValueKey(m.id),
              child: Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ItemDetailScreen(itemId: m.foundItemId),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const IconBadge(Icons.link, size: 36),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                m.foundTitle,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Kayıp ilanınız: ${m.lostTitle}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        MatchScoreBar(m.score),
                        const SizedBox(height: 8),
                        MatchReasonChips(m.reasons),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
