// Bileşik belge kimlikleri (docs/04 §4): yinelenen kayıt kimlik çakışmasıyla engellenir.

String claimId(String itemId, String claimantUid) => '${itemId}_$claimantUid';

String matchId(String lostItemId, String foundItemId) =>
    '${lostItemId}_$foundItemId';
