import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/hr/data/models/leave_balance_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/leave_request_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/leave_type_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/payroll_run_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/payslip_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/salary_structure_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/staff_attendance_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/staff_profile_model.dart';
import 'package:profexcellent/features/shared/hr/data/repositories/hr_repository.dart';

enum HrUiState { idle, loading, loaded, error, empty }

class HrProvider extends ChangeNotifier {
  HrProvider(this._repository);

  final HrRepository _repository;

  // ── Global UI state ───────────────────────────────────────────────────────────

  HrUiState _state = HrUiState.idle;
  HrUiState get state => _state;

  String? _errorKey;
  String? get errorKey => _errorKey;

  // ── Staff ────────────────────────────────────────────────────────────────────

  List<StaffProfileModel> _staff = [];
  List<StaffProfileModel> get staff => List.unmodifiable(_staff);

  bool _loadingMore = false;
  bool get loadingMore => _loadingMore;
  int _page = 1;
  int? _lastPage;
  static const _perPage = 20;
  bool get hasMore =>
      _lastPage != null ? _page < _lastPage! : _staff.length >= _perPage;

  String? _staffSearch;
  String? _staffDepartment;
  String? _staffStatus;

  StaffProfileModel? _staffDetail;
  StaffProfileModel? get staffDetail => _staffDetail;

  Future<void> loadStaff({
    String? search,
    String? department,
    String? status,
    bool append = false,
  }) async {
    _staffSearch = search;
    _staffDepartment = department;
    _staffStatus = status;
    _errorKey = null;
    if (!append) {
      _state = HrUiState.loading;
      _page = 1;
      notifyListeners();
    } else {
      _loadingMore = true;
      notifyListeners();
    }
    try {
      final nextPage = append ? _page + 1 : 1;
      final r = await _repository.fetchStaff(
        search: _staffSearch,
        department: _staffDepartment,
        status: _staffStatus,
        page: nextPage,
        perPage: _perPage,
      );
      _lastPage = r.lastPage;
      _page = r.currentPage ?? nextPage;
      _staff = append ? [..._staff, ...r.items] : r.items;
      _state = _staff.isEmpty ? HrUiState.empty : HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
      if (!append) _staff = [];
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
      if (!append) _staff = [];
    }
    _loadingMore = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_loadingMore || _state == HrUiState.loading || !hasMore) return;
    await loadStaff(
      search: _staffSearch,
      department: _staffDepartment,
      status: _staffStatus,
      append: true,
    );
  }

  Future<void> loadStaffById(String id) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _staffDetail = await _repository.fetchStaffById(id);
      _state = HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
      _staffDetail = null;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
      _staffDetail = null;
    }
    notifyListeners();
  }

  Future<String?> createStaff(Map<String, dynamic> data) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final id = await _repository.createStaff(data);
      _state = HrUiState.loaded;
      notifyListeners();
      return id;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
    return null;
  }

  Future<void> updateStaff(String id, Map<String, dynamic> data) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.updateStaff(id, data);
      _state = HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
  }

  Future<void> deleteStaff(String id) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.deleteStaff(id);
      _staff = _staff.where((s) => s.id != id).toList();
      _state = _staff.isEmpty ? HrUiState.empty : HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
  }

  // ── Attendance ────────────────────────────────────────────────────────────────

  List<StaffAttendanceModel> _dailyAttendance = [];
  List<StaffAttendanceModel> get dailyAttendance =>
      List.unmodifiable(_dailyAttendance);

  List<StaffAttendanceModel> _monthlyAttendance = [];
  List<StaffAttendanceModel> get monthlyAttendance =>
      List.unmodifiable(_monthlyAttendance);

  AttendanceSummary _attendanceSummary = const AttendanceSummary();
  AttendanceSummary get attendanceSummary => _attendanceSummary;

  bool _attendanceAlreadyMarked = false;
  bool get attendanceAlreadyMarked => _attendanceAlreadyMarked;

  Future<void> loadDailyAttendance({
    required String date,
    String? department,
    String? employeeType,
  }) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _dailyAttendance = await _repository.fetchDailyAttendance(
        date: date,
        department: department,
        employeeType: employeeType,
      );
      _attendanceAlreadyMarked = _dailyAttendance.isNotEmpty &&
          _dailyAttendance.any((a) => a.markedBy != null);
      _state = _dailyAttendance.isEmpty
          ? HrUiState.empty
          : HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
  }

  Future<void> markBulkAttendance(
    String date,
    List<Map<String, dynamic>> records,
  ) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.markBulkAttendance(date, records);
      _state = HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadEmployeeAttendance(
    String employeeId, {
    required int month,
    required int year,
  }) async {
    try {
      final r = await _repository.fetchEmployeeMonthlyAttendance(
        employeeId,
        month: month,
        year: year,
      );
      _monthlyAttendance = r.records;
      _attendanceSummary = r.summary;
      notifyListeners();
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  // ── Leave types ───────────────────────────────────────────────────────────────

  List<LeaveTypeModel> _leaveTypes = [];
  List<LeaveTypeModel> get leaveTypes => List.unmodifiable(_leaveTypes);

  Future<void> loadLeaveTypes() async {
    try {
      _leaveTypes = await _repository.fetchLeaveTypes();
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  // ── Leave requests ─────────────────────────────────────────────────────────────

  List<LeaveRequestModel> _leaveRequests = [];
  List<LeaveRequestModel> get leaveRequests =>
      List.unmodifiable(_leaveRequests);

  List<LeaveRequestModel> get pendingLeaveRequests =>
      _leaveRequests.where((r) => r.status == 'pending').toList();

  Future<void> loadLeaveRequests({
    String? status,
    String? employeeId,
  }) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _leaveRequests = await _repository.fetchLeaveRequests(
        status: status,
        employeeId: employeeId,
      );
      _state = _leaveRequests.isEmpty ? HrUiState.empty : HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
  }

  Future<void> submitLeaveRequest(Map<String, dynamic> data) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final req = await _repository.submitLeaveRequest(data);
      _leaveRequests = [req, ..._leaveRequests];
      _state = HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
  }

  Future<void> reviewLeaveRequest(
      String id, String status, String? note) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.reviewLeaveRequest(id, status, note);
      _leaveRequests = _leaveRequests.map((r) {
        if (r.id == id) {
          return LeaveRequestModel.fromJson({
            ...r.toJsonForUpdate(),
            'status': status,
            'review_note': note,
          });
        }
        return r;
      }).toList();
      _state = HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
  }

  Future<void> cancelLeaveRequest(String id) async {
    try {
      await _repository.cancelLeaveRequest(id);
      _leaveRequests =
          _leaveRequests.where((r) => r.id != id).toList();
      notifyListeners();
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  // ── Leave balance ─────────────────────────────────────────────────────────────

  List<LeaveBalanceModel> _leaveBalances = [];
  List<LeaveBalanceModel> get leaveBalances =>
      List.unmodifiable(_leaveBalances);

  Future<void> loadLeaveBalance(String employeeId,
      {String? academicYear}) async {
    try {
      _leaveBalances = await _repository.fetchLeaveBalance(
        employeeId,
        academicYear: academicYear,
      );
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  // ── Salary structures ─────────────────────────────────────────────────────────

  List<SalaryStructureModel> _salaryStructures = [];
  List<SalaryStructureModel> get salaryStructures =>
      List.unmodifiable(_salaryStructures);

  EmployeeSalaryAssignment? _employeeSalary;
  EmployeeSalaryAssignment? get employeeSalary => _employeeSalary;

  Future<void> loadSalaryStructures() async {
    try {
      _salaryStructures = await _repository.fetchSalaryStructures();
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  Future<void> createSalaryStructure(Map<String, dynamic> data) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.createSalaryStructure(data);
      await loadSalaryStructures();
      _state = HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
  }

  Future<void> assignSalary(Map<String, dynamic> data) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.assignSalary(data);
      _state = HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadEmployeeSalary(String employeeId) async {
    try {
      _employeeSalary =
          await _repository.fetchEmployeeSalary(employeeId);
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  // ── Payroll ───────────────────────────────────────────────────────────────────

  List<PayrollRunModel> _payrollRuns = [];
  List<PayrollRunModel> get payrollRuns =>
      List.unmodifiable(_payrollRuns);

  PayrollRunModel? _currentPayrollRun;
  PayrollRunModel? get currentPayrollRun => _currentPayrollRun;

  List<PayslipModel> _payslips = [];
  List<PayslipModel> get payslips => List.unmodifiable(_payslips);

  List<PayslipModel> _employeePayslips = [];
  List<PayslipModel> get employeePayslips =>
      List.unmodifiable(_employeePayslips);

  Future<void> loadPayrollRuns() async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _payrollRuns = await _repository.fetchPayrollRuns();
      _state =
          _payrollRuns.isEmpty ? HrUiState.empty : HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadPayrollRunDetail(String runId) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final r = await _repository.fetchPayrollRunDetail(runId);
      _currentPayrollRun = r.run;
      _payslips = r.payslips;
      _state = HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
  }

  Future<PayrollRunModel?> runPayroll(int month, int year) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final run = await _repository.runPayroll(month, year);
      _currentPayrollRun = run;
      if (!_payrollRuns.any((r) => r.id == run.id)) {
        _payrollRuns = [run, ..._payrollRuns];
      }
      _state = HrUiState.loaded;
      notifyListeners();
      return run;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
    return null;
  }

  Future<void> approvePayroll(String runId) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.approvePayroll(runId);
      if (_currentPayrollRun?.id == runId) {
        _currentPayrollRun = PayrollRunModel.fromJson({
          ..._currentPayrollRun!._toJson(),
          'status': 'approved',
        });
      }
      _state = HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
  }

  Future<void> sendPayslips(String runId) async {
    _state = HrUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.sendPayslips(runId);
      if (_currentPayrollRun?.id == runId) {
        _currentPayrollRun = PayrollRunModel.fromJson({
          ..._currentPayrollRun!._toJson(),
          'status': 'paid',
        });
      }
      _state = HrUiState.loaded;
    } on HrRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = HrUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = HrUiState.error;
    }
    notifyListeners();
  }

  Future<List<int>> downloadPayslip(String payslipId) {
    return _repository.downloadPayslipPdf(payslipId);
  }

  Future<PayslipModel?> loadPayslipById(String payslipId) async {
    try {
      return await _repository.fetchPayslipById(payslipId);
    } on HrRepositoryException catch (_) {
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> loadEmployeePayslips(String employeeId) async {
    try {
      _employeePayslips =
          await _repository.fetchEmployeePayslips(employeeId);
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  void resetState() {
    _state = HrUiState.idle;
    notifyListeners();
  }
}

// Extension for internal JSON conversion of models
extension on PayrollRunModel {
  Map<String, dynamic> _toJson() => {
        'id': id,
        'school_id': schoolId,
        'month': month,
        'year': year,
        'status': status,
        'total_gross': totalGross,
        'total_deductions': totalDeductions,
        'total_net': totalNet,
        'employees_count': employeesCount,
        'run_by': runBy,
        'approved_by': approvedBy,
        'created_at': createdAt?.toIso8601String(),
        'approved_at': approvedAt?.toIso8601String(),
      };
}

extension on LeaveRequestModel {
  Map<String, dynamic> toJsonForUpdate() => {
        'id': id,
        'school_id': schoolId,
        'employee_id': employeeId,
        'employee_type': employeeType,
        'leave_type_id': leaveTypeId,
        'leave_type_name': leaveTypeName,
        'leave_type_color': leaveTypeColor,
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'total_days': totalDays,
        'reason': reason,
        'supporting_doc_url': supportingDocUrl,
        'status': status,
        'review_note': reviewNote,
        'employee_name': employeeName,
        'created_at': createdAt.toIso8601String(),
      };
}
