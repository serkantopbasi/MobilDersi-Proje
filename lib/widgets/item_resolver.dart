import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/item.dart';
import '../providers/items_provider.dart';

/// Yüklü listelerde olmayan bir ilanı tek başına okur. `snapshot` beklerken
/// boştur; ilan silinmiş veya okunamıyorsa veri `null` kalır.
class ItemResolver extends StatefulWidget {
  const ItemResolver({super.key, required this.itemId, required this.builder});

  final String itemId;
  final Widget Function(BuildContext context, Item? item, bool waiting) builder;

  @override
  State<ItemResolver> createState() => _ItemResolverState();
}

class _ItemResolverState extends State<ItemResolver> {
  late final Stream<Item?> _stream = context.read<ItemsProvider>().watchItem(
    widget.itemId,
  );

  @override
  Widget build(BuildContext context) => StreamBuilder<Item?>(
    stream: _stream,
    builder: (context, snap) => widget.builder(
      context,
      snap.data,
      snap.connectionState == ConnectionState.waiting,
    ),
  );
}
