import 'package:mobil_ders_projesi/repositories/notification_repository.dart';

class FakeNotificationRepository implements NotificationRepository {
  FakeNotificationRepository({this.read = const {}});

  Set<String> read;
  Object? saveError;
  final saved = <List<String>>[];

  @override
  Stream<Set<String>> watchRead(String uid) => Stream.value(read);

  @override
  Future<void> saveRead(String uid, List<String> ids) async {
    if (saveError != null) throw saveError!;
    saved.add(ids);
  }
}
