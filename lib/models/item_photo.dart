import 'dart:convert';
import 'dart:typed_data';

/// `item_photos/{itemId}_{order}`: ilana ait tek fotoğraf (base64 JPEG).
class ItemPhoto {
  const ItemPhoto({
    required this.id,
    required this.itemId,
    required this.order,
    required this.bytes,
    required this.createdBy,
  });

  final String id;
  final String itemId;
  final int order;
  final Uint8List bytes;
  final String createdBy;

  /// Bozuk/eksik kayıt `null` döner: atlanır, çökmez.
  static ItemPhoto? fromMap(String id, Map<String, dynamic> m) {
    final data = m['inlineData'];
    final order = m['order'];
    if (data is! String || data.isEmpty || order is! int) return null;
    try {
      final bytes = base64Decode(data);
      if (bytes.isEmpty) return null;
      return ItemPhoto(
        id: id,
        itemId: m['itemId'] is String ? m['itemId'] as String : '',
        order: order,
        bytes: bytes,
        createdBy: m['createdBy'] is String ? m['createdBy'] as String : '',
      );
    } catch (_) {
      return null;
    }
  }
}

String encodePhoto(Uint8List bytes) => base64Encode(bytes);
