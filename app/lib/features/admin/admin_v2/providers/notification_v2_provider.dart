import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/notification_v2_repository.dart';

class NotificationV2Provider extends ChangeNotifier {
  NotificationV2Provider(this._repo);
  final NotificationV2Repository _repo;

  bool loading = false;
  String? error;
  List<Map<String, dynamic>> items = [];

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _repo.list();
      final raw = data['data'];
      items = raw is Map && raw['notifications'] is List
          ? (raw['notifications'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList()
          : [];
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }
}
