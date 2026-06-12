import 'package:flutter/foundation.dart';

@immutable
class StockTransactionModel {
  const StockTransactionModel({
    required this.id,
    required this.schoolId,
    required this.stockItemId,
    required this.type,
    required this.quantity,
    required this.quantityBefore,
    required this.quantityAfter,
    this.reason,
    this.referenceNumber,
    this.performedBy,
    this.performedByName,
    required this.transactionDate,
    this.notes,
    this.createdAt,
  });

  final String id;
  final String schoolId;
  final String stockItemId;
  final String type; // in | out | adjustment | return
  final double quantity;
  final double quantityBefore;
  final double quantityAfter;
  final String? reason;
  final String? referenceNumber;
  final String? performedBy;
  final String? performedByName;
  final DateTime transactionDate;
  final String? notes;
  final DateTime? createdAt;

  bool get isIncoming => type == 'in' || type == 'return';

  factory StockTransactionModel.fromJson(Map<String, dynamic> j) {
    return StockTransactionModel(
      id: '${j['id']}',
      schoolId: '${j['school_id']}',
      stockItemId: '${j['stock_item_id']}',
      type: j['type'] as String? ?? 'in',
      quantity: _dbl(j['quantity']) ?? 0,
      quantityBefore: _dbl(j['quantity_before']) ?? 0,
      quantityAfter: _dbl(j['quantity_after']) ?? 0,
      reason: j['reason'] as String?,
      referenceNumber: j['reference_number'] as String?,
      performedBy: j['performed_by']?.toString(),
      performedByName: j['performed_by_name'] as String?,
      transactionDate: j['transaction_date'] != null
          ? DateTime.tryParse(j['transaction_date'].toString()) ??
              DateTime.now()
          : DateTime.now(),
      notes: j['notes'] as String?,
      createdAt: j['created_at'] != null
          ? DateTime.tryParse(j['created_at'].toString())
          : null,
    );
  }
}

double? _dbl(dynamic v) => v == null ? null : double.tryParse('$v');
