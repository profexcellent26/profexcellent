import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/fees/domain/fee_status_logic.dart';

@immutable
class FeePaymentModel {
  const FeePaymentModel({
    required this.id,
    required this.feeAccountId,
    required this.amount,
    required this.method,
    this.reference,
    this.notes,
    required this.paidAt,
    required this.status,
    this.receiptNumber,
  });

  final String id;
  final String feeAccountId;
  final double amount;
  final String method;
  final String? reference;
  final String? notes;
  final DateTime paidAt;
  final String status;
  final String? receiptNumber;

  factory FeePaymentModel.fromJson(Map<String, dynamic> json) {
    return FeePaymentModel(
      id: '${json['id'] ?? ''}',
      feeAccountId:
          '${json['fee_account_id'] ?? json['feeAccountId'] ?? ''}',
      amount: double.tryParse('${json['amount'] ?? 0}'.replaceAll(',', '')) ??
          0,
      method: _normalizeMethod('${json['method'] ?? 'cash'}'),
      reference: json['reference']?.toString(),
      notes: json['notes']?.toString(),
      paidAt: DateTime.tryParse(
            '${json['paid_at'] ?? json['paidAt'] ?? json['created_at']}',
          ) ??
          DateTime.now(),
      status: '${json['status'] ?? 'completed'}',
      receiptNumber: json['receipt_number']?.toString() ??
          json['receiptNumber']?.toString(),
    );
  }

  /// cash | card | bank_transfer (maps legacy `transfer`, `check`).
  static String _normalizeMethod(String raw) {
    final m = raw.toLowerCase().trim();
    switch (m) {
      case 'transfer':
      case 'bank':
      case 'wire':
        return 'bank_transfer';
      case 'debit':
      case 'credit':
        return 'card';
      default:
        return m;
    }
  }
}

@immutable
class FeeChargeLineModel {
  const FeeChargeLineModel({
    required this.id,
    required this.label,
    required this.amount,
    this.dueDate,
    required this.status,
  });

  final String id;
  final String label;
  final double amount;
  final DateTime? dueDate;
  final String status;

  String get displayStatus =>
      FeeStatusLogic.chargeDisplayStatus(status, dueDate);

  factory FeeChargeLineModel.fromJson(Map<String, dynamic> json) {
    return FeeChargeLineModel(
      id: '${json['id'] ?? ''}',
      label: '${json['label'] ?? json['title'] ?? ''}',
      amount: double.tryParse('${json['amount'] ?? 0}'.replaceAll(',', '')) ??
          0,
      dueDate: json['due_date'] != null
          ? DateTime.tryParse('${json['due_date']}')
          : null,
      status: '${json['status'] ?? 'pending'}',
    );
  }
}
