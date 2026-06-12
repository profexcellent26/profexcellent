import 'package:flutter/foundation.dart';

import '../../groups/services/groups_service.dart';
import '../services/homework_service.dart';

class HomeworkListController extends ChangeNotifier {
  HomeworkListController(this._homework, this._groups);

  final HomeworkService _homework;
  final GroupsService _groups;

  bool isLoading = false;
  String? error;
  List<Map<String, dynamic>> items = const [];
  List<Map<String, dynamic>> groupOptions = const [];

  Future<void> loadData() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final gRaw = await _groups.list();
      groupOptions = gRaw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(growable: false);
      final data = await _homework.list();
      items = data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(growable: false);
    } catch (e) {
      error = e.toString();
      items = const [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  String groupName(int? groupeId) {
    if (groupeId == null) {
      return '';
    }
    for (final g in groupOptions) {
      if (((g['id'] as num?) ?? 0).toInt() == groupeId) {
        return (g['nom'] as String?) ?? '';
      }
    }
    return 'Group $groupeId';
  }
}
