import 'package:flutter/material.dart';

import 'empty_state.dart';

/// Henüz yazılmamış modüllerin sekmeleri için geçici sayfa.
/// İlgili modül gelince gerçek ekranla değiştirilir.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({
    super.key,
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: EmptyState(
        icon: Icons.construction_outlined,
        title: description,
        message: 'Bu bölüm bir sonraki sürümde eklenecek.',
      ),
    );
  }
}
