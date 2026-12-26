import 'package:flutter/material.dart';

/// Listeyi [pageSize]'arlık gösterir (docs/modules/items.md "Sayfalama").
/// Süzme veya sıralama değişince [key] değiştirilerek ilk sayfaya dönülür.
class PagedListView extends StatefulWidget {
  const PagedListView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.header = const [],
    this.padding = const EdgeInsets.all(16),
    this.total,
    this.hasMore = false,
    this.onLoadMore,
  });

  static const pageSize = 20;

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Listenin üstünde, sayfaya sayılmayan bileşenler.
  final List<Widget> header;
  final EdgeInsets padding;

  /// Sunucudaki toplam (biliniyorsa) ve yüklenmemiş kayıt olup olmadığı.
  final int? total;
  final bool hasMore;
  final VoidCallback? onLoadMore;

  @override
  State<PagedListView> createState() => _PagedListViewState();
}

class _PagedListViewState extends State<PagedListView> {
  int _limit = PagedListView.pageSize;

  @override
  Widget build(BuildContext context) {
    final shown = widget.itemCount < _limit ? widget.itemCount : _limit;
    final head = widget.header.length;
    final total = widget.total ?? widget.itemCount;
    final rest = (total > widget.itemCount ? total : widget.itemCount) - shown;
    final more = shown < widget.itemCount || widget.hasMore;
    return ListView.builder(
      padding: widget.padding,
      itemCount: head + shown + (more ? 1 : 0),
      itemBuilder: (context, i) {
        if (i < head) return widget.header[i];
        if (i < head + shown) return widget.itemBuilder(context, i - head);
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton(
            onPressed: () {
              setState(() => _limit += PagedListView.pageSize);
              if (_limit > widget.itemCount && widget.hasMore) {
                widget.onLoadMore?.call();
              }
            },
            child: Text(
              rest > 0 ? 'Daha fazla göster ($rest)' : 'Daha fazla göster',
            ),
          ),
        );
      },
    );
  }
}
