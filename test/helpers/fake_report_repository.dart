import 'package:mobil_ders_projesi/models/report.dart';
import 'package:mobil_ders_projesi/repositories/report_repository.dart';

class FakeReportRepository implements ReportRepository {
  FakeReportRepository([this.open = const []]);

  List<Report> open;
  Object? writeError;
  final submitted = <(String, String, ReportReason, String?)>[];
  final resolved = <(String, List<String>, String, bool)>[];

  @override
  Stream<List<Report>> watchOpen() => Stream.multi((c) => c.add(open));

  @override
  Future<void> submit({
    required String itemId,
    required String uid,
    required ReportReason reason,
    String? details,
  }) async {
    if (writeError != null) throw writeError!;
    submitted.add((itemId, uid, reason, details));
  }

  @override
  Future<void> resolve({
    required String itemId,
    required List<String> reportIds,
    required String reviewerUid,
    required bool remove,
  }) async {
    if (writeError != null) throw writeError!;
    resolved.add((itemId, reportIds, reviewerUid, remove));
  }
}
