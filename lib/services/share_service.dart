import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

import '../models/item.dart';
import '../widgets/item_card.dart';

/// Metni sistemin paylaşım sayfasına verir; [origin] iPad'de gerekir.
typedef TextSharer = Future<void> Function(String text, Rect? origin);

Future<void> systemShare(String text, Rect? origin) => SharePlus.instance.share(
  ShareParams(text: text, sharePositionOrigin: origin),
);

/// Paylaşılan metin: açıklama, konum ve kişi bilgisi eklenmez (US-17).
String itemShareText(Item i) =>
    '${i.type.label} ilanı: ${i.title}\n'
    '${i.districtName} · ${i.categoryName} · ${formatDate(i.eventDate)}\n'
    'Bulan Var uygulamasında.';
