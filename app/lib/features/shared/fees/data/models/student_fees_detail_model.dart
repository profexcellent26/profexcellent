import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/fees/data/models/fee_account_model.dart';
import 'package:profexcellent/features/shared/fees/data/models/fee_payment_model.dart';
import 'package:profexcellent/features/shared/fees/domain/fee_status_logic.dart';

@immutable
class StudentFeesDetailModel {
  const StudentFeesDetailModel({
    required this.account,
    required this.charges,
    required this.payments,
  });

  final FeeAccountModel account;
  final List<FeeChargeLineModel> charges;
  final List<FeePaymentModel> payments;

  factory StudentFeesDetailModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> accMap;
    if (json['account'] is Map) {
      accMap = Map<String, dynamic>.from(json['account'] as Map);
    } else {
      accMap = Map<String, dynamic>.from(json);
    }
    final account = FeeAccountModel.fromJson(accMap);

    List<FeeChargeLineModel> charges = [];
    final c = json['charges'] ?? json['items'];
    if (c is List) {
      charges = c
          .whereType<Map>()
          .map((e) => FeeChargeLineModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    List<FeePaymentModel> payments = [];
    final p = json['payments'] ?? json['payment_history'];
    if (p is List) {
      payments = p
          .whereType<Map>()
          .map((e) => FeePaymentModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return StudentFeesDetailModel(
      account: account,
      charges: charges,
      payments: payments,
    );
  }

  StudentFeesDetailModel copyWith({
    FeeAccountModel? account,
    List<FeeChargeLineModel>? charges,
    List<FeePaymentModel>? payments,
  }) {
    return StudentFeesDetailModel(
      account: account ?? this.account,
      charges: charges ?? this.charges,
      payments: payments ?? this.payments,
    );
  }

  /// Local preview while payment request is in flight (rolled back on failure).
  StudentFeesDetailModel applyOptimisticPayment(double amount, String method) {
    final clampedBal = (account.balance - amount) < 0
        ? 0.0
        : (account.balance - amount);
    final newPaid = account.totalPaid + amount;
    final st = FeeStatusLogic.accountDisplayStatus(
      account.status,
      account.dueDate,
      clampedBal,
    );
    final acc = account.copyWith(
      totalPaid: newPaid,
      balance: clampedBal,
      status: st,
    );
    final pending = FeePaymentModel(
      id: 'local-${DateTime.now().millisecondsSinceEpoch}',
      feeAccountId: account.id,
      amount: amount,
      method: method,
      reference: null,
      notes: null,
      paidAt: DateTime.now(),
      status: 'pending_sync',
      receiptNumber: null,
    );
    return copyWith(account: acc, payments: [...payments, pending]);
  }
}
