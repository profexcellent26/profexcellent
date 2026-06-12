import 'dart:convert';

import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/features/shared/hr/data/models/leave_balance_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/leave_request_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/leave_type_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/payroll_run_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/payslip_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/salary_structure_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/staff_attendance_model.dart';
import 'package:profexcellent/features/shared/hr/data/models/staff_profile_model.dart';

class HrRepositoryException implements Exception {
  HrRepositoryException(this.messageKey);
  final String messageKey;
}

class HrRepository {
  String get _base => Constants.baseUrl;

  // ── Staff ────────────────────────────────────────────────────────────────────

  Future<({List<StaffProfileModel> items, int? lastPage, int? currentPage})>
      fetchStaff({
    String? search,
    String? department,
    String? status,
    int page = 1,
    int perPage = 20,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (search != null && search.isNotEmpty) 'search': search,
      if (department != null && department.isNotEmpty)
        'department': department,
      if (status != null && status.isNotEmpty) 'status': status,
    };
    final uri =
        Uri.parse('${_base}staff').replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    dynamic raw =
        map['data'] is Map ? map['data']['staff'] ?? map['data']['items'] : [];
    if (raw is! List) raw = [];
    final items = raw
        .whereType<Map>()
        .map((e) => StaffProfileModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final meta = map['data'] is Map ? map['data']['meta'] as Map? : null;
    return (
      items: items,
      lastPage: meta != null ? int.tryParse('${meta['last_page'] ?? ''}') : null,
      currentPage: meta != null ? int.tryParse('${meta['current_page'] ?? ''}') : page,
    );
  }

  Future<StaffProfileModel> fetchStaffById(String id) async {
    final res = await httpGetWithToken('${_base}staff/$id');
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    if (data is! Map) throw HrRepositoryException('app.error.server');
    final sMap = data['staff'] ?? data;
    if (sMap is! Map) throw HrRepositoryException('app.error.server');
    return StaffProfileModel.fromJson(Map<String, dynamic>.from(sMap));
  }

  Future<String?> createStaff(Map<String, dynamic> body) async {
    final res = await httpPostWithToken('${_base}staff', body);
    final map = _decode(res.body, res.statusCode, created: true);
    final data = map['data'];
    if (data is Map) {
      final s = data['staff'] ?? data;
      if (s is Map) return s['id']?.toString();
    }
    return null;
  }

  Future<void> updateStaff(String id, Map<String, dynamic> body) async {
    final res = await httpPutWithToken('${_base}staff/$id', body);
    _decode(res.body, res.statusCode);
  }

  Future<void> deleteStaff(String id) async {
    final res = await httpDeleteWithToken('${_base}staff/$id', {});
    _decode(res.body, res.statusCode);
  }

  // ── Attendance ────────────────────────────────────────────────────────────────

  Future<void> markBulkAttendance(
    String date,
    List<Map<String, dynamic>> records,
  ) async {
    final res = await httpPostWithToken('${_base}hr/attendance/bulk', {
      'date': date,
      'records': records,
    });
    _decode(res.body, res.statusCode, created: true);
  }

  Future<List<StaffAttendanceModel>> fetchDailyAttendance({
    required String date,
    String? department,
    String? employeeType,
  }) async {
    final qp = <String, String>{
      'date': date,
      if (department != null && department.isNotEmpty)
        'department': department,
      if (employeeType != null && employeeType.isNotEmpty)
        'employee_type': employeeType,
    };
    final uri = Uri.parse('${_base}hr/attendance')
        .replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    dynamic list = map['data'] is Map
        ? map['data']['records'] ?? map['data']['items'] ?? map['data']
        : map['data'];
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((e) =>
            StaffAttendanceModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<({List<StaffAttendanceModel> records, AttendanceSummary summary})>
      fetchEmployeeMonthlyAttendance(
    String employeeId, {
    required int month,
    required int year,
  }) async {
    final qp = {'month': '$month', 'year': '$year'};
    final uri = Uri.parse(
            '${_base}hr/attendance/employee/$employeeId')
        .replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    if (data is! Map) {
      return (records: <StaffAttendanceModel>[], summary: const AttendanceSummary());
    }
    dynamic rawRecords = data['records'] ?? [];
    if (rawRecords is! List) rawRecords = [];
    final records = rawRecords
        .whereType<Map>()
        .map((e) =>
            StaffAttendanceModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final summary = data['summary'] is Map
        ? AttendanceSummary.fromJson(
            Map<String, dynamic>.from(data["summary"] as Map<Object?, Object?>))
        : const AttendanceSummary();
    return (records: records, summary: summary);
  }

  // ── Leave types ───────────────────────────────────────────────────────────────

  Future<List<LeaveTypeModel>> fetchLeaveTypes() async {
    final res = await httpGetWithToken('${_base}leave-types');
    final map = _decode(res.body, res.statusCode);
    dynamic list = map['data'] is Map
        ? map['data']['leave_types'] ?? map['data']['items']
        : map['data'];
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((e) =>
            LeaveTypeModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> createLeaveType(Map<String, dynamic> body) async {
    final res = await httpPostWithToken('${_base}leave-types', body);
    _decode(res.body, res.statusCode, created: true);
  }

  Future<void> updateLeaveType(
      String id, Map<String, dynamic> body) async {
    final res =
        await httpPutWithToken('${_base}leave-types/$id', body);
    _decode(res.body, res.statusCode);
  }

  // ── Leave requests ─────────────────────────────────────────────────────────────

  Future<List<LeaveRequestModel>> fetchLeaveRequests({
    String? status,
    String? employeeId,
  }) async {
    final qp = <String, String>{
      if (status != null && status.isNotEmpty) 'status': status,
      if (employeeId != null && employeeId.isNotEmpty)
        'employee_id': employeeId,
    };
    final uri = Uri.parse('${_base}leave/requests')
        .replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    dynamic list = map['data'] is Map
        ? map['data']['requests'] ?? map['data']['items']
        : map['data'];
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((e) =>
            LeaveRequestModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<LeaveRequestModel> submitLeaveRequest(
      Map<String, dynamic> body) async {
    final res =
        await httpPostWithToken('${_base}leave/request', body);
    final map = _decode(res.body, res.statusCode, created: true);
    final data = map['data'];
    if (data is! Map) throw HrRepositoryException('app.error.server');
    final rMap = data['request'] ?? data;
    if (rMap is! Map) throw HrRepositoryException('app.error.server');
    return LeaveRequestModel.fromJson(
        Map<String, dynamic>.from(rMap));
  }

  Future<void> reviewLeaveRequest(
    String id,
    String status,
    String? note,
  ) async {
    final res = await httpPutWithToken(
      '${_base}leave/requests/$id/review',
      {'status': status, if (note != null) 'review_note': note},
    );
    _decode(res.body, res.statusCode);
  }

  Future<void> cancelLeaveRequest(String id) async {
    final res =
        await httpDeleteWithToken('${_base}leave/requests/$id', {});
    _decode(res.body, res.statusCode);
  }

  Future<List<LeaveBalanceModel>> fetchLeaveBalance(
    String employeeId, {
    String? academicYear,
  }) async {
    final qp = <String, String>{
      if (academicYear != null && academicYear.isNotEmpty)
        'academic_year': academicYear,
    };
    final uri = Uri.parse(
            '${_base}leave/balance/$employeeId')
        .replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    dynamic list = map['data'] is Map
        ? map['data']['balances'] ?? map['data']['items']
        : map['data'];
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((e) =>
            LeaveBalanceModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  // ── Salary structures ─────────────────────────────────────────────────────────

  Future<List<SalaryStructureModel>> fetchSalaryStructures() async {
    final res =
        await httpGetWithToken('${_base}salary-structures');
    final map = _decode(res.body, res.statusCode);
    dynamic list = map['data'] is Map
        ? map['data']['structures'] ?? map['data']['items']
        : map['data'];
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((e) => SalaryStructureModel.fromJson(
            Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> createSalaryStructure(Map<String, dynamic> body) async {
    final res =
        await httpPostWithToken('${_base}salary-structures', body);
    _decode(res.body, res.statusCode, created: true);
  }

  Future<void> updateSalaryStructure(
      String id, Map<String, dynamic> body) async {
    final res = await httpPutWithToken(
        '${_base}salary-structures/$id', body);
    _decode(res.body, res.statusCode);
  }

  Future<void> assignSalary(Map<String, dynamic> body) async {
    final res =
        await httpPostWithToken('${_base}salary/assign', body);
    _decode(res.body, res.statusCode, created: true);
  }

  Future<EmployeeSalaryAssignment?> fetchEmployeeSalary(
      String employeeId) async {
    try {
      final res = await httpGetWithToken(
          '${_base}salary/employee/$employeeId');
      final map = _decode(res.body, res.statusCode);
      final data = map['data'];
      if (data is! Map) return null;
      final aMap = data['assignment'] ?? data;
      if (aMap is! Map) return null;
      return EmployeeSalaryAssignment.fromJson(
          Map<String, dynamic>.from(aMap));
    } catch (_) {
      return null;
    }
  }

  // ── Payroll ───────────────────────────────────────────────────────────────────

  Future<PayrollRunModel> runPayroll(int month, int year) async {
    final res = await httpPostWithToken('${_base}payroll/run', {
      'month': month,
      'year': year,
    });
    final map = _decode(res.body, res.statusCode, created: true);
    final data = map['data'];
    if (data is! Map) throw HrRepositoryException('app.error.server');
    final pMap = data['payroll_run'] ?? data;
    if (pMap is! Map) throw HrRepositoryException('app.error.server');
    return PayrollRunModel.fromJson(
        Map<String, dynamic>.from(pMap));
  }

  Future<List<PayrollRunModel>> fetchPayrollRuns() async {
    final res = await httpGetWithToken('${_base}payroll/runs');
    final map = _decode(res.body, res.statusCode);
    dynamic list = map['data'] is Map
        ? map['data']['runs'] ?? map['data']['items']
        : map['data'];
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((e) =>
            PayrollRunModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<({PayrollRunModel run, List<PayslipModel> payslips})>
      fetchPayrollRunDetail(String runId) async {
    final res = await httpGetWithToken(
        '${_base}payroll/runs/$runId');
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    if (data is! Map) throw HrRepositoryException('app.error.server');
    final runMap = data['run'] ?? data['payroll_run'] ?? data;
    if (runMap is! Map) throw HrRepositoryException('app.error.server');
    final run = PayrollRunModel.fromJson(
        Map<String, dynamic>.from(runMap));
    final payslips = <PayslipModel>[];
    if (data['payslips'] is List) {
      for (final p in data['payslips'] as List) {
        if (p is Map) {
          final ps = Map<String, dynamic>.from(p);
          ps['month'] = run.month;
          ps['year'] = run.year;
          payslips.add(PayslipModel.fromJson(ps));
        }
      }
    }
    return (run: run, payslips: payslips);
  }

  Future<void> approvePayroll(String runId) async {
    final res = await httpPutWithToken(
        '${_base}payroll/runs/$runId/approve', {});
    _decode(res.body, res.statusCode);
  }

  Future<void> sendPayslips(String runId) async {
    final res = await httpPostWithToken(
        '${_base}payroll/runs/$runId/send-payslips', {});
    _decode(res.body, res.statusCode, created: true);
  }

  Future<List<int>> downloadPayslipPdf(String payslipId) async {
    final res = await httpGetWithToken(
        '${_base}payroll/payslip/$payslipId/pdf');
    if (res.statusCode != 200) {
      throw HrRepositoryException('app.error.generic');
    }
    final ct = res.headers['content-type'] ?? '';
    if (ct.contains('application/json')) {
      throw HrRepositoryException('app.error.generic');
    }
    return res.bodyBytes;
  }

  /// GET JSON for a single payslip (deep link when [extra] is missing).
  Future<PayslipModel> fetchPayslipById(String payslipId) async {
    final res =
        await httpGetWithToken('${_base}payroll/payslip/$payslipId');
    final map = _decode(res.body, res.statusCode);
    dynamic data = map['data'];
    if (data is Map && data['payslip'] is Map) {
      data = data['payslip'];
    }
    if (data is! Map<String, dynamic>) {
      throw HrRepositoryException('app.error.generic');
    }
    return PayslipModel.fromJson(data);
  }

  Future<List<PayslipModel>> fetchEmployeePayslips(
      String employeeId) async {
    final qp = {'employee_id': employeeId};
    final uri = Uri.parse('${_base}payroll/payslips')
        .replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    dynamic list = map['data'] is Map
        ? map['data']['payslips'] ?? map['data']['items']
        : map['data'];
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((e) =>
            PayslipModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  // ── Helper ────────────────────────────────────────────────────────────────────

  Map<String, dynamic> _decode(
    String body,
    int statusCode, {
    bool created = false,
  }) {
    final map = jsonDecode(body);
    if (map is! Map<String, dynamic>) {
      throw HrRepositoryException('app.error.server');
    }
    final ok = created
        ? (statusCode == 200 || statusCode == 201)
        : statusCode == 200;
    if (!ok || map['success'] != true) {
      throw HrRepositoryException('app.error.generic');
    }
    return map;
  }
}
