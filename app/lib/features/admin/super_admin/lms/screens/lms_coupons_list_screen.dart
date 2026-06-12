import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_coupon_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/providers/lms_admin_provider.dart';

class LmsCouponsListScreen extends StatefulWidget {
  const LmsCouponsListScreen({super.key});

  @override
  State<LmsCouponsListScreen> createState() => _LmsCouponsListScreenState();
}

class _LmsCouponsListScreenState extends State<LmsCouponsListScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _discountLabel(LmsCouponModel c) {
    if (c.discountType == LmsDiscountType.fixed) {
      return '${c.discountValue.toStringAsFixed(0)}${'lms.courses.mad_suffix'.tr()}';
    }
    return '${c.discountValue.toStringAsFixed(0)}%';
  }

  String _typeKey(LmsDiscountType t) {
    switch (t) {
      case LmsDiscountType.fixed:
        return 'lms.coupons.discount_fixed';
      case LmsDiscountType.percentage:
        return 'lms.coupons.discount_percent';
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LmsAdminProvider>();
    final rows = prov.couponsFiltered(_search.text);

    return Scaffold(
      appBar: AppBar(
        title: Text('lms.coupons.title'.tr()),
        automaticallyImplyLeading: false,
        actions: [
          TextButton.icon(
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh, size: 18),
            label: Text('lms.categories.refresh'.tr()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            'Dashboard › ${'lms.coupons.breadcrumb_list'.tr()}',
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              FilledButton.icon(
                onPressed: () => context.go('/admin/lms/coupon/new'),
                icon: const Icon(Icons.add, size: 18),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                label: Text('lms.coupons.new'.tr()),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'lms.coupons.search_hint'.tr(),
                    isDense: true,
                    suffixIcon: Container(
                      margin: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.search, color: Colors.white),
                        onPressed: () => setState(() {}),
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (rows.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'lms.coupons.none'.tr(),
                  style: TextStyle(color: AppColors.error, fontSize: 14),
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStatePropertyAll(
                  AppColors.primary.withValues(alpha: 0.95),
                ),
                headingTextStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
                columns: [
                  DataColumn(label: Text('lms.coupons.col_number'.tr())),
                  DataColumn(label: Text('lms.coupons.col_code'.tr())),
                  DataColumn(label: Text('lms.coupons.col_discount_type'.tr())),
                  DataColumn(label: Text('lms.coupons.col_discount'.tr())),
                  DataColumn(label: Text('lms.coupons.col_active'.tr())),
                  DataColumn(label: Text('lms.categories.col_action'.tr())),
                ],
                rows: [
                  for (var i = 0; i < rows.length; i++)
                    DataRow(
                      cells: [
                        DataCell(Text('${i + 1}')),
                        DataCell(Text(rows[i].code)),
                        DataCell(Text(_typeKey(rows[i].discountType).tr())),
                        DataCell(Text(_discountLabel(rows[i]))),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: rows[i].active
                                  ? Colors.green.withValues(alpha: 0.15)
                                  : Colors.grey.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              rows[i].active
                                  ? 'lms.coupons.active_yes'.tr()
                                  : 'lms.coupons.active_no'.tr(),
                              style: TextStyle(
                                color: rows[i].active
                                    ? Colors.green.shade800
                                    : Colors.grey.shade700,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: Colors.orange,
                                  size: 20,
                                ),
                                onPressed: () => context.go(
                                  '/admin/lms/coupon/${rows[i].id}/edit',
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                  size: 20,
                                ),
                                onPressed: () async {
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: Text('app.confirm'.tr()),
                                      content: Text(
                                        'lms.coupons.delete_confirm'.tr(),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, false),
                                          child: Text('app.cancel'.tr()),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, true),
                                          child: Text('app.delete'.tr()),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (ok == true && context.mounted) {
                                    prov.deleteCoupon(rows[i].id);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
