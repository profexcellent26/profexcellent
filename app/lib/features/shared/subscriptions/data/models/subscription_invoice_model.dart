import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

class SubscriptionInvoiceModel {
  const SubscriptionInvoiceModel({
    required this.id,
    required this.invoiceNumber,
    required this.amount,
    required this.currency,
    required this.periodStart,
    required this.periodEnd,
    required this.status,
    required this.paymentMethod,
    this.paidAt,
    required this.dueDate,
  });

  final String id;
  final String invoiceNumber;
  final double amount;
  final String currency;
  final DateTime periodStart;
  final DateTime periodEnd;
  final String status; // paid | pending | overdue | cancelled
  final String paymentMethod;
  final DateTime? paidAt;
  final DateTime dueDate;

  Color get statusColor {
    switch (status) {
      case 'paid':
        return AppColors.success;
      case 'overdue':
        return AppColors.error;
      case 'cancelled':
        return AppColors.outlineLight;
      default:
        return AppColors.warning;
    }
  }

  factory SubscriptionInvoiceModel.fromJson(Map<String, dynamic> j) {
    return SubscriptionInvoiceModel(
      id: '${j['id'] ?? ''}',
      invoiceNumber: '${j['invoice_number'] ?? ''}',
      amount: double.tryParse('${j['amount'] ?? 0}') ?? 0,
      currency: '${j['currency'] ?? 'MAD'}',
      periodStart:
          DateTime.tryParse('${j['period_start'] ?? ''}') ?? DateTime.now(),
      periodEnd:
          DateTime.tryParse('${j['period_end'] ?? ''}') ?? DateTime.now(),
      status: '${j['status'] ?? 'pending'}',
      paymentMethod: '${j['payment_method'] ?? 'manual'}',
      paidAt: j['paid_at'] != null
          ? DateTime.tryParse('${j['paid_at']}')
          : null,
      dueDate:
          DateTime.tryParse('${j['due_date'] ?? ''}') ?? DateTime.now(),
    );
  }
}
