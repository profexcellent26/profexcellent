import 'package:flutter/foundation.dart';

@immutable
class PayrollRunModel {
  const PayrollRunModel({
    required this.id,
    required this.schoolId,
    required this.month,
    required this.year,
    required this.status,
    required this.totalGross,
    required this.totalDeductions,
    required this.totalNet,
    this.employeesCount = 0,
    this.runBy,
    this.approvedBy,
    this.createdAt,
    this.approvedAt,
  });

  final String id;
  final String schoolId;
  final int month;
  final int year;
  final String status; // draft | approved | paid
  final double totalGross;
  final double totalDeductions;
  final double totalNet;
  final int employeesCount;
  final String? runBy;
  final String? approvedBy;
  final DateTime? createdAt;
  final DateTime? approvedAt;

  String get monthYear {
    const months = [
      'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Jun',
      'Jul', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'
    ];
    return '${month > 0 && month <= 12 ? months[month - 1] : month} $year';
  }

  factory PayrollRunModel.fromJson(Map<String, dynamic> json) {
    return PayrollRunModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      month: int.tryParse('${json['month'] ?? 1}') ?? 1,
      year: int.tryParse('${json['year'] ?? 2025}') ?? 2025,
      status: '${json['status'] ?? 'draft'}',
      totalGross:
          double.tryParse('${json['total_gross'] ?? 0}') ?? 0,
      totalDeductions:
          double.tryParse('${json['total_deductions'] ?? 0}') ?? 0,
      totalNet: double.tryParse('${json['total_net'] ?? 0}') ?? 0,
      employeesCount:
          int.tryParse('${json['employees_count'] ?? 0}') ?? 0,
      runBy: json['run_by']?.toString(),
      approvedBy: json['approved_by']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      approvedAt: json['approved_at'] != null
          ? DateTime.tryParse(json['approved_at'].toString())
          : null,
    );
  }
}
