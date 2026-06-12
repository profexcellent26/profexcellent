import 'package:flutter/foundation.dart';

import '../../groups/services/groups_service.dart';
import '../services/lessons_service.dart';

class LessonsController extends ChangeNotifier {
  LessonsController(this._lessons, this._groups);

  final LessonsService _lessons;
  final GroupsService _groups;

  bool isLoading = false;
  String? error;
  List<Map<String, dynamic>> groupOptions = const [];
  List<Map<String, dynamic>> lessons = const [];
  int? filterGroupId;

  Future<void> loadData() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final gRaw = await _groups.list();
      groupOptions = gRaw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(growable: false);
      final lRaw = await _lessons.list(groupId: filterGroupId);
      lessons = lRaw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(growable: false);
    } catch (e) {
      error = e.toString();
      lessons = const [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setFilterGroup(int? id) {
    if (filterGroupId == id) {
      return;
    }
    filterGroupId = id;
    loadData();
  }

  String groupLabel(int? groupeId) {
    if (groupeId == null) {
      return '';
    }
    for (final g in groupOptions) {
      if (((g['id'] as num?) ?? 0).toInt() == groupeId) {
        return (g['nom'] as String?) ?? 'Group $groupeId';
      }
    }
    return 'Group $groupeId';
  }
}
