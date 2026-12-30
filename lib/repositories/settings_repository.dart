import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';
import '../models/app_settings.dart';
import '../models/app_user.dart';

abstract class SettingsRepository {
  Stream<AppSettings> watch();

  /// Tüm ayarları yazar; yalnız değişenler günlüğe geçer.
  Future<void> save(AppUser actor, AppSettings before, AppSettings after);
}

class FirestoreSettingsRepository implements SettingsRepository {
  FirestoreSettingsRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<AppSettings> watch() => _db
      .collection('app_settings')
      .doc('global')
      .snapshots()
      .map((d) => AppSettings.fromMap(d.data()));

  @override
  Future<void> save(AppUser actor, AppSettings before, AppSettings after) =>
      whenOnline(_db, () {
        final changed = [
          for (final k in SettingKey.values)
            if (before[k] != after[k]) k,
        ];
        final batch = _db.batch()
          ..set(_db.collection('app_settings').doc('global'), {
            for (final k in SettingKey.values) k.field: after[k],
            'updatedBy': actor.uid,
            'updatedAt': FieldValue.serverTimestamp(),
          })
          ..set(_db.collection('audit_logs').doc(), {
            'actorId': actor.uid,
            'actorRole': actor.role.name,
            'action': 'settings.update',
            'targetCollection': 'app_settings',
            'targetId': 'global',
            'before': {for (final k in changed) k.field: before[k]},
            'after': {for (final k in changed) k.field: after[k]},
            'createdAt': FieldValue.serverTimestamp(),
          });
        return batch.commit();
      });
}
