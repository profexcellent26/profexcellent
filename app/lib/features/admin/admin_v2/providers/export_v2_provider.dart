import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/export_v2_repository.dart';

class ExportV2Provider extends ChangeNotifier {
  ExportV2Provider(this.repo);
  final ExportV2Repository repo;

  bool loading = false;

  Future<ExportFileResult> run(
      Future<ExportFileResult> Function() action) async {
    loading = true;
    notifyListeners();
    try {
      return await action();
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
