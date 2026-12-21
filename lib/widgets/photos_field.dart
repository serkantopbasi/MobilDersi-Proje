import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/photo_compress.dart';
import '../providers/photo_provider.dart';
import '../services/photo_picker.dart';
import 'error_banner.dart';

/// Formdaki "Fotoğraflar (isteğe bağlı)" alanı (docs/prompts/photos.md §7).
/// Kamera/galeri yalnız kullanıcı "Ekle"ye basınca açılır.
class PhotosField extends StatelessWidget {
  const PhotosField({super.key, required this.draft, this.enabled = true});

  final PhotoDraft draft;
  final bool enabled;

  Future<void> _add(BuildContext context) async {
    final provider = context.read<PhotoProvider>();
    final source = await showModalBottomSheet<PhotoSource>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Kamera'),
              onTap: () => Navigator.pop(sheet, PhotoSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galeri'),
              onTap: () => Navigator.pop(sheet, PhotoSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    await provider.pickInto(draft, source);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PhotoProvider>();
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: draft,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Fotoğraflar (isteğe bağlı)', style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            'En çok $maxPhotos fotoğraf ekleyebilirsiniz. Eşyanın ayırt edici özelliğini '
            'göstermeyin; talep edenden doğrulama için kullanılacak. Kimlik veya kart içeren '
            'görsel yüklemeyin.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < draft.items.length; i++)
                _Thumb(
                  key: ValueKey('photo$i'),
                  bytes: draft.items[i].bytes,
                  onRemove: enabled ? () => draft.removeAt(i) : null,
                ),
              if (draft.canAdd)
                OutlinedButton.icon(
                  onPressed: enabled && !provider.busy
                      ? () => _add(context)
                      : null,
                  icon: provider.busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_a_photo_outlined),
                  label: Text(provider.busy ? 'İşleniyor…' : 'Fotoğraf ekle'),
                ),
            ],
          ),
          if (provider.error != null) ...[
            const SizedBox(height: 8),
            ErrorBanner(message: provider.error!),
            if (provider.error ==
                PhotoProvider.messageFor(PhotoFailure.deniedForever))
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: provider.picker.openSettings,
                  child: const Text("Ayarlar'ı aç"),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({super.key, required this.bytes, this.onRemove});

  final Uint8List bytes;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 88,
      height: 88,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              bytes,
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close, size: 16, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
