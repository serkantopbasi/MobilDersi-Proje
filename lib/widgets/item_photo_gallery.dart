import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/item_photo.dart';
import '../providers/photo_provider.dart';

/// İlan detayında fotoğraf galerisi (docs/prompts/photos.md §7). Yüklenemezse gizlenir.
class ItemPhotoGallery extends StatefulWidget {
  const ItemPhotoGallery({
    super.key,
    required this.itemId,
    required this.count,
  });

  final String itemId;
  final int count;

  @override
  State<ItemPhotoGallery> createState() => _ItemPhotoGalleryState();
}

class _ItemPhotoGalleryState extends State<ItemPhotoGallery> {
  late Future<List<ItemPhoto>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(ItemPhotoGallery old) {
    super.didUpdateWidget(old);
    if (old.itemId != widget.itemId || old.count != widget.count) {
      _future = _load();
    }
  }

  Future<List<ItemPhoto>> _load() => context
      .read<PhotoProvider>()
      .load(widget.itemId, widget.count)
      .catchError((Object _) => <ItemPhoto>[]);

  void _openFull(List<ItemPhoto> photos, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _FullScreenPhotos(photos: photos, initial: index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ItemPhoto>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        final photos = snap.data ?? const <ItemPhoto>[];
        if (photos.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => Semantics(
                button: true,
                label:
                    'Fotoğraf ${i + 1} / ${photos.length}, büyütmek için dokunun',
                child: GestureDetector(
                  onTap: () => _openFull(photos, i),
                  child: SizedBox(
                    width: 240,
                    height: 180,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        photos[i].bytes,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FullScreenPhotos extends StatelessWidget {
  const _FullScreenPhotos({required this.photos, required this.initial});

  final List<ItemPhoto> photos;
  final int initial;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Fotoğraf'),
      ),
      body: PageView.builder(
        controller: PageController(initialPage: initial),
        itemCount: photos.length,
        itemBuilder: (_, i) => InteractiveViewer(
          child: Center(
            child: Image.memory(photos[i].bytes, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
