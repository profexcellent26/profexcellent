import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/students_service.dart';

/// Loading / error / data state holder for the Students screen. Wraps
/// [StudentsService] and exposes a debounced search + group filter that are
/// safe to bind directly to text fields and dropdowns.
class StudentsController extends ChangeNotifier {
  StudentsController(this._service);

  final StudentsService _service;

  bool _loading = false;
  Object? _error;
  List<StudentDto> _items = const [];
  int? _groupFilter;
  String _search = '';
  Timer? _debounce;

  bool get loading => _loading;
  Object? get error => _error;
  List<StudentDto> get items => _items;
  int? get groupFilter => _groupFilter;
  String get search => _search;
  bool get isEmpty => !_loading && _error == null && _items.isEmpty;

  /// Distinct groups derived from currently loaded items — used by the
  /// summary line "X students across Y groups".
  Set<int> get distinctGroupIds {
    final out = <int>{};
    for (final s in _items) {
      for (final g in s.groups) {
        out.add(g.id);
      }
    }
    return out;
  }

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _items = await _service.getStudents(groupId: _groupFilter, search: _search);
    } catch (e) {
      _error = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void setGroupFilter(int? groupId) {
    if (_groupFilter == groupId) return;
    _groupFilter = groupId;
    load();
  }

  /// Schedules a search reload after a 300ms quiet window.
  void onSearchChanged(String text) {
    _search = text;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), load);
  }

  Future<void> remove(int id) async {
    await _service.removeStudent(id);
    await load();
  }

  Future<void> moveGroup(int id, int from, int to) async {
    await _service.moveStudentGroup(id, from, to);
    await load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
