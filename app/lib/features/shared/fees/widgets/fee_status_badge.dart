import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/features/shared/fees/domain/fee_status_logic.dart';

/// Compact status chip for fee rows (uses [FeeStatusLogic] when [useLogic]).
class FeeStatusBadge extends StatelessWidget {
  const FeeStatusBadge({
    super.key,
    required this.serverStatus,
    this.dueDate,
    this.balance,
    this.compact = true,
  });

  final String serverStatus;
  final DateTime? dueDate;
  final double? balance;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final effective = balance != null
        ? FeeStatusLogic.accountDisplayStatus(
            serverStatus,
            dueDate,
            balance!,
          )
        : FeeStatusLogic.chargeDisplayStatus(serverStatus, dueDate);

    Color bg;
    switch (effective) {
      case 'paid':
        bg = Colors.green;
        break;
      case 'overdue':
        bg = Colors.red;
        break;
      case 'partial':
        bg = Colors.orange;
        break;
      default:
        bg = Colors.blueGrey;
    }
    return Chip(
      label: Text(
        _label(effective),
        style: TextStyle(fontSize: compact ? 12 : 13),
      ),
      backgroundColor: bg.withValues(alpha: 0.15),
      side: BorderSide.none,
      padding: EdgeInsets.zero,
      visualDensity:
          compact ? VisualDensity.compact : VisualDensity.standard,
    );
  }

  String _label(String s) {
    switch (s) {
      case 'paid':
        return 'fees_module.status.paid'.tr();
      case 'overdue':
        return 'fees_module.status.overdue'.tr();
      case 'partial':
        return 'fees_module.status.partial'.tr();
      default:
        return 'fees_module.status.pending'.tr();
    }
  }
}
