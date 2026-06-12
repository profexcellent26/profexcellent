import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/shared/hr/data/models/payslip_model.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';
import 'package:profexcellent/features/shared/hr/screens/payslip_detail_screen.dart';

/// Loads [PayslipModel] by id when GoRouter `extra` was not provided.
class PayslipLoaderScreen extends StatefulWidget {
  const PayslipLoaderScreen({
    super.key,
    required this.payslipId,
  });

  final String payslipId;

  @override
  State<PayslipLoaderScreen> createState() => _PayslipLoaderScreenState();
}

class _PayslipLoaderScreenState extends State<PayslipLoaderScreen> {
  PayslipModel? _payslip;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final p =
        await context.read<HrProvider>().loadPayslipById(widget.payslipId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = p == null;
      _payslip = p;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_failed || _payslip == null) {
      return Scaffold(
        appBar: AppBar(title: Text('hr.payslip.title'.tr())),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('app.error.generic'.tr(), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => context.pop(),
                  child: Text('app.back'.tr()),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return PayslipDetailScreen(payslip: _payslip!);
  }
}
