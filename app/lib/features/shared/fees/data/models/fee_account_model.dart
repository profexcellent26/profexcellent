import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/fees/domain/fee_status_logic.dart';

/// Summary row for GET /fees (school fee accounts).
@immutable
class FeeAccountModel {
  const FeeAccountModel({
    required this.id,
    required this.studentId,
    required this.studentName,
    this.className,
    required this.totalDue,
    required this.totalPaid,
    required this.balance,
    required this.status,
    this.dueDate,
    this.currency,
  });

  final String id;
  final String studentId;
  final String studentName;
  final String? className;
  final double totalDue;
  final double totalPaid;
  final double balance;
  /// paid | pending | overdue | partial
  final String status;
  final DateTime? dueDate;
  final String? currency;

  /// UI + filters: treats past [dueDate] with open balance as overdue.
  String get displayStatus =>
      FeeStatusLogic.accountDisplayStatus(status, dueDate, balance);

  FeeAccountModel copyWith({
    String? id,
    String? studentId,
    String? studentName,
    String? className,
    double? totalDue,
    double? totalPaid,
    double? balance,
    String? status,
    DateTime? dueDate,
    String? currency,
  }) {
    return FeeAccountModel(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      className: className ?? this.className,
      totalDue: totalDue ?? this.totalDue,
      totalPaid: totalPaid ?? this.totalPaid,
      balance: balance ?? this.balance,
      status: status ?? this.status,
      dueDate: dueDate ?? this.dueDate,
      currency: currency ?? this.currency,
    );
  }

  factory FeeAccountModel.fromJson(Map<String, dynamic> json) {
    return FeeAccountModel(
      id: '${json['id'] ?? ''}',
      studentId: '${json['student_id'] ?? json['studentId'] ?? ''}',
      studentName: '${json['student_name'] ?? json['studentName'] ?? ''}',
      className: json['class_name']?.toString() ?? json['className']?.toString(),
      totalDue: _dbl(json['total_due'] ?? json['totalDue']),
      totalPaid: _dbl(json['total_paid'] ?? json['totalPaid']),
      balance: _dbl(json['balance']),
      status: '${json['status'] ?? 'pending'}'.toLowerCase(),
      dueDate: _dt(json['due_date'] ?? json['dueDate']),
      currency: json['currency']?.toString(),
    );
  }

  static double _dbl(dynamic v) =>
      double.tryParse('$v'.replaceAll(',', '')) ?? 0;

  static DateTime? _dt(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString());
  }
}
