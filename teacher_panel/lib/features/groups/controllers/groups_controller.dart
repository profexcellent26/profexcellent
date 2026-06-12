import 'package:flutter/foundation.dart';

import '../services/groups_service.dart';

class GroupsController extends ChangeNotifier {
  GroupsController(this._service);

  final GroupsService _service;

  bool isLoading = false;
  String? error;
  List<Map<String, dynamic>> groups = const [];

  Future<void> loadData() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final raw = await _service.list();
      groups = raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(growable: false);
    } catch (e) {
      error = e.toString();
      groups = const [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
