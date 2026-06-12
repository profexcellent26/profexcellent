import 'package:flutter/foundation.dart';

@immutable
class PayslipComponentLine {
  const PayslipComponentLine({
    required this.name,
    required this.type,
    required this.amount,
  });
  final String name;
  final String type; // earning | deduction
  final double amount;

  factory PayslipComponentLine.fromJson(Map<String, dynamic> json) {
    return PayslipComponentLine(
      name: '${json['name'] ?? ''}',
      type: '${json['type'] ?? 'earning'}',
      amount: double.tryParse('${json['amount'] ?? 0}') ?? 0,
    );
  }

  Map<String, dynamic> toJson() =>
      {'name': name, 'type': type, 'amount': amount};
}

@immutable
class PayslipModel {
  const PayslipModel({
    required this.id,
    required this.payrollRunId,
    required this.schoolId,
    required this.employeeId,
    required this.employeeType,
    required this.employeeName,
    required this.employeeIdCode,
    this.jobTitle,
    this.department,
    required this.month,
    required this.year,
    required this.workingDays,
    required this.presentDays,
    required this.absentDays,
    required this.leaveDays,
    required this.grossSalary,
    required this.totalDeductions,
    required this.netSalary,
    this.components = const [],
    required this.status,
    this.createdAt,
  });

  final String id;
  final String payrollRunId;
  final String schoolId;
  final String employeeId;
  final String employeeType;
  final String employeeName;
  final String employeeIdCode;
  final String? jobTitle;
  final String? department;
  final int month;
  final int year;
  final int workingDays;
  final int presentDays;
  final int absentDays;
  final int leaveDays;
  final double grossSalary;
  final double totalDeductions;
  final double netSalary;
  final List<PayslipComponentLine> components;
  final String status;
  final DateTime? createdAt;

  List<PayslipComponentLine> get earnings =>
      components.where((c) => c.type == 'earning').toList();
  List<PayslipComponentLine> get deductions =>
      components.where((c) => c.type == 'deduction').toList();

  String get monthYear {
    const months = [
      'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Jun',
      'Jul', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'
    ];
    return '${month > 0 && month <= 12 ? months[month - 1] : month} $year';
  }

  factory PayslipModel.fromJson(Map<String, dynamic> json) {
    final comps = <PayslipComponentLine>[];
    final compData = json['components_json'] ?? json['components'];
    if (compData is List) {
      for (final c in compData) {
        if (c is Map) {
          comps.add(PayslipComponentLine.fromJson(
              Map<String, dynamic>.from(c)));
        }
      }
    }

    final runId = json['payroll_run_id'] ?? json['run_id'] ?? '';
    final month = int.tryParse('${json['month'] ?? 1}') ?? 1;
    final year = int.tryParse('${json['year'] ?? 2025}') ?? 2025;

    return PayslipModel(
      id: '${json['id'] ?? ''}',
      payrollRunId: '$runId',
      schoolId: '${json['school_id'] ?? ''}',
      employeeId: '${json['employee_id'] ?? ''}',
      employeeType: '${json['employee_type'] ?? 'staff'}',
      employeeName: '${json['employee_name'] ?? ''}',
      employeeIdCode: '${json['employee_id_code'] ?? ''}',
      jobTitle: json['job_title']?.toString(),
      department: json['department']?.toString(),
      month: month,
      year: year,
      workingDays: int.tryParse('${json['working_days'] ?? 0}') ?? 0,
      presentDays: int.tryParse('${json['present_days'] ?? 0}') ?? 0,
      absentDays: int.tryParse('${json['absent_days'] ?? 0}') ?? 0,
      leaveDays: int.tryParse('${json['leave_days'] ?? 0}') ?? 0,
      grossSalary:
          double.tryParse('${json['gross_salary'] ?? 0}') ?? 0,
      totalDeductions:
          double.tryParse('${json['total_deductions'] ?? 0}') ?? 0,
      netSalary: double.tryParse('${json['net_salary'] ?? 0}') ?? 0,
      components: comps,
      status: '${json['status'] ?? 'generated'}',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
