import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/timetable/data/models/room_model.dart';
import 'package:profexcellent/features/shared/timetable/data/models/subject_model.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_change_model.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_conflict_model.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_slot_model.dart';
import 'package:profexcellent/features/shared/timetable/data/repositories/timetable_repository.dart';

enum TimetableUiState { idle, loading, loaded, error, conflict }

class TimetableProvider extends ChangeNotifier {
  TimetableProvider(this._repository);

  final TimetableRepository _repository;

  TimetableUiState _state = TimetableUiState.idle;
  TimetableUiState get state => _state;

  String? _errorKey;
  String? get errorKey => _errorKey;

  List<TimetableSlotModel> _slots = [];
  List<TimetableSlotModel> get slots => List.unmodifiable(_slots);

  List<TimetableSlotModel> _substitutionDaySlots = [];
  List<TimetableSlotModel> get substitutionDaySlots =>
      List.unmodifiable(_substitutionDaySlots);

  List<SubjectModel> _subjects = [];
  List<SubjectModel> get subjects => List.unmodifiable(_subjects);

  List<RoomModel> _rooms = [];
  List<RoomModel> get rooms => List.unmodifiable(_rooms);

  List<TimetableConflictModel> _conflicts = [];
  List<TimetableConflictModel> get conflicts => List.unmodifiable(_conflicts);

  List<({String id, String name})> _staff = [];
  List<({String id, String name})> get staff => List.unmodifiable(_staff);

  List<TimetableChangeModel> _changes = [];
  List<TimetableChangeModel> get changes => List.unmodifiable(_changes);

  Future<void> loadTimetable({
    String? classId,
    String? teacherId,
    String? studentId,
    String? academicYear,
  }) async {
    _state = TimetableUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      if (teacherId != null && teacherId.isNotEmpty) {
        _slots = await _repository.fetchTeacherTimetable(teacherId);
      } else if (studentId != null && studentId.isNotEmpty) {
        _slots = await _repository.fetchStudentTimetable(studentId);
      } else {
        _slots = await _repository.fetchTimetable(
          classId: classId,
          academicYear: academicYear,
        );
      }
      _state = _slots.isEmpty ? TimetableUiState.loaded : TimetableUiState.loaded;
    } on TimetableRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TimetableUiState.error;
      _slots = [];
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TimetableUiState.error;
      _slots = [];
    }
    notifyListeners();
  }

  Future<void> loadSubjects() async {
    _state = TimetableUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _subjects = await _repository.fetchSubjects();
      _state = TimetableUiState.loaded;
    } on TimetableRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TimetableUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TimetableUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadRooms() async {
    _state = TimetableUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _rooms = await _repository.fetchRooms();
      _state = TimetableUiState.loaded;
    } on TimetableRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TimetableUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TimetableUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadStaffPickers() async {
    try {
      _staff = await _repository.fetchStaffPickers();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> addSlot(TimetableSlotModel slot) async {
    _state = TimetableUiState.loading;
    notifyListeners();
    try {
      await _repository.addSlot(slot);
      _state = TimetableUiState.loaded;
    } on TimetableRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TimetableUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TimetableUiState.error;
    }
    notifyListeners();
  }

  Future<void> updateSlot(String id, TimetableSlotModel slot) async {
    _state = TimetableUiState.loading;
    notifyListeners();
    try {
      await _repository.updateSlot(id, slot);
      _state = TimetableUiState.loaded;
    } on TimetableRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TimetableUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TimetableUiState.error;
    }
    notifyListeners();
  }

  Future<void> deleteSlot(String id) async {
    _state = TimetableUiState.loading;
    notifyListeners();
    try {
      await _repository.deleteSlot(id);
      _slots = _slots.where((s) => s.id != id).toList();
      _state = TimetableUiState.loaded;
    } on TimetableRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TimetableUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TimetableUiState.error;
    }
    notifyListeners();
  }

  Future<List<TimetableConflictModel>> validateSlot(TimetableSlotModel slot) async {
    _conflicts = [];
    _state = TimetableUiState.loading;
    notifyListeners();
    try {
      _conflicts = await _repository.validateSlot(slot);
      _state = _conflicts.isEmpty ? TimetableUiState.loaded : TimetableUiState.conflict;
      notifyListeners();
      return _conflicts;
    } on TimetableRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TimetableUiState.error;
      notifyListeners();
      return [];
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TimetableUiState.error;
      notifyListeners();
      return [];
    }
  }

  void clearConflictState() {
    _conflicts = [];
    if (_state == TimetableUiState.conflict) {
      _state = TimetableUiState.loaded;
      notifyListeners();
    }
  }

  Future<List<int>> exportToPdf(String classId) {
    return _repository.exportClassTimetablePdf(classId);
  }

  Future<void> assignSubstitute(
    String slotId,
    DateTime date,
    String substituteId, {
    String? reason,
  }) async {
    _state = TimetableUiState.loading;
    notifyListeners();
    try {
      await _repository.assignSubstitute(
        slotId: slotId,
        changeDate: date,
        substituteTeacherId: substituteId,
        reason: reason,
      );
      _state = TimetableUiState.loaded;
    } on TimetableRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TimetableUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TimetableUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadSubstitutionsForDate(DateTime date) async {
    _state = TimetableUiState.loading;
    notifyListeners();
    try {
      _changes = await _repository.fetchSubstitutions(date);
      _state = TimetableUiState.loaded;
    } on TimetableRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TimetableUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TimetableUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadSlotsForSubstitutionDate(DateTime date) async {
    try {
      _substitutionDaySlots = await _repository.fetchSlotsForDate(date);
      notifyListeners();
    } on TimetableRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TimetableUiState.error;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TimetableUiState.error;
      notifyListeners();
    }
  }

  Future<void> createSubject(SubjectModel s) async {
    await _repository.createSubject(s);
    await loadSubjects();
  }

  Future<void> updateSubject(String id, SubjectModel s) async {
    await _repository.updateSubject(id, s);
    await loadSubjects();
  }

  Future<void> deleteSubject(String id) async {
    await _repository.deleteSubject(id);
    await loadSubjects();
  }

  Future<void> createRoom(RoomModel r) async {
    await _repository.createRoom(r);
    await loadRooms();
  }

  Future<void> updateRoom(String id, RoomModel r) async {
    await _repository.updateRoom(id, r);
    await loadRooms();
  }

  Future<void> deleteRoom(String id) async {
    await _repository.deleteRoom(id);
    await loadRooms();
  }
}
