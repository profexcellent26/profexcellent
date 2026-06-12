import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_coupon_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/providers/lms_admin_provider.dart';

class LmsCouponFormScreen extends StatefulWidget {
  const LmsCouponFormScreen({super.key, this.couponId});

  final String? couponId;

  @override
  State<LmsCouponFormScreen> createState() => _LmsCouponFormScreenState();
}

class _LmsCouponFormScreenState extends State<LmsCouponFormScreen> {
  final _code = TextEditingController();
  final _discountAmount = TextEditingController();
  LmsDiscountType _discountType = LmsDiscountType.fixed;
  DateTime? _validFrom;
  DateTime? _validUntil;
  LmsCouponScope _scope = LmsCouponScope.global;
  String? _courseId;
  bool _active = true;

  final _dateFmt = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    final prov = context.read<LmsAdminProvider>();
    if (widget.couponId != null) {
      final c = prov.couponById(widget.couponId!);
      if (c != null && mounted) {
        setState(() {
          _code.text = c.code;
          _discountType = c.discountType;
          _discountAmount.text = c.discountValue == c.discountValue.roundToDouble()
              ? '${c.discountValue.toInt()}'
              : '${c.discountValue}';
          _validFrom = c.validFrom;
          _validUntil = c.validUntil;
          _scope = c.scope;
          _courseId = c.courseId;
          _active = c.active;
        });
      }
    } else if (mounted) {
      final now = DateTime.now();
      setState(() {
        _validFrom = DateTime(now.year, now.month, now.day);
        _validUntil = _validFrom!.add(const Duration(days: 30));
        _discountAmount.text = _discountType == LmsDiscountType.fixed
            ? '50'
            : '10';
      });
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _discountAmount.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isFrom) async {
    final initial = isFrom
        ? (_validFrom ?? DateTime.now())
        : (_validUntil ?? DateTime.now());
    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (d != null && mounted) {
      setState(() {
        if (isFrom) {
          _validFrom = d;
        } else {
          _validUntil = d;
        }
      });
    }
  }

  void _submit() {
    final code = _code.text.trim().toUpperCase();
    if (code.isEmpty) {
      _snack('lms.coupons.form.err_code');
      return;
    }
    final raw = _discountAmount.text.trim().replaceAll(',', '.');
    final val = double.tryParse(raw);
    if (val == null || val <= 0) {
      _snack('lms.coupons.form.err_discount');
      return;
    }
    if (_discountType == LmsDiscountType.percentage && val > 100) {
      _snack('lms.coupons.form.err_percent_max');
      return;
    }
    if (_validFrom == null || _validUntil == null) {
      _snack('lms.coupons.form.err_dates');
      return;
    }
    if (_validUntil!.isBefore(_validFrom!)) {
      _snack('lms.coupons.form.err_date_order');
      return;
    }
    if (_scope == LmsCouponScope.courseSpecific &&
        (_courseId == null || _courseId!.isEmpty)) {
      _snack('lms.coupons.form.err_course');
      return;
    }

    final prov = context.read<LmsAdminProvider>();
    if (widget.couponId == null &&
        prov.codeExists(code, excludeId: null)) {
      _snack('lms.coupons.form.err_duplicate');
      return;
    }
    if (widget.couponId != null &&
        prov.codeExists(code, excludeId: widget.couponId)) {
      _snack('lms.coupons.form.err_duplicate');
      return;
    }

    final model = LmsCouponModel(
      id: widget.couponId ?? '',
      code: code,
      discountType: _discountType,
      discountValue: val,
      validFrom: _validFrom!,
      validUntil: _validUntil!,
      scope: _scope,
      courseId: _scope == LmsCouponScope.courseSpecific ? _courseId : null,
      active: _active,
    );

    if (widget.couponId != null) {
      prov.updateCoupon(widget.couponId!, model);
    } else {
      prov.addCoupon(model);
    }
    if (mounted) context.go('/admin/lms/coupons');
  }

  void _snack(String key) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(key.tr())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.couponId != null;
    final prov = context.watch<LmsAdminProvider>();
    final courses = prov.courses;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEdit
              ? 'lms.coupons.form.edit_title'.tr()
              : 'lms.coupons.form.new_title'.tr(),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin/lms/coupons'),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() => _load()),
            icon: const Icon(Icons.refresh, size: 18),
            label: Text('lms.categories.refresh'.tr()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            isEdit
                ? 'Dashboard › ${'lms.coupons.form.breadcrumb_edit'.tr()}'
                : 'Dashboard › ${'lms.coupons.form.breadcrumb_new'.tr()}',
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 720;
              Widget row3(Widget a, Widget b, Widget c) {
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: a),
                      const SizedBox(width: 12),
                      Expanded(child: b),
                      const SizedBox(width: 12),
                      Expanded(child: c),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    a,
                    const SizedBox(height: 12),
                    b,
                    const SizedBox(height: 12),
                    c,
                  ],
                );
              }

              Widget row2(Widget a, Widget b) {
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: a),
                      const SizedBox(width: 12),
                      Expanded(child: b),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    a,
                    const SizedBox(height: 12),
                    b,
                  ],
                );
              }

              final amountSuffix = _discountType == LmsDiscountType.fixed
                  ? 'lms.courses.mad_suffix'.tr()
                  : '%';

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  row3(
                    TextField(
                      controller: _code,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: 'lms.coupons.form.code'.tr(),
                        hintText: 'lms.coupons.form.code_hint'.tr(),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    DropdownButtonFormField<LmsDiscountType>(
                      key: ValueKey(_discountType),
                      initialValue: _discountType,
                      decoration: InputDecoration(
                        labelText: 'lms.coupons.form.discount_type'.tr(),
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: LmsDiscountType.fixed,
                          child: Text('lms.coupons.discount_fixed'.tr()),
                        ),
                        DropdownMenuItem(
                          value: LmsDiscountType.percentage,
                          child: Text('lms.coupons.discount_percent'.tr()),
                        ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _discountType = v);
                      },
                    ),
                    TextField(
                      controller: _discountAmount,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'lms.coupons.form.discount_amount'.tr(),
                        hintText: 'lms.coupons.form.discount_amount_hint'.tr(),
                        suffixText: amountSuffix,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  row2(
                    InkWell(
                      onTap: () => _pickDate(true),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'lms.coupons.form.valid_from'.tr(),
                          border: const OutlineInputBorder(),
                          suffixIcon: const Icon(Icons.calendar_today_outlined),
                        ),
                        child: Text(
                          _validFrom != null
                              ? _dateFmt.format(_validFrom!)
                              : 'lms.coupons.form.date_placeholder'.tr(),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => _pickDate(false),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'lms.coupons.form.valid_until'.tr(),
                          border: const OutlineInputBorder(),
                          suffixIcon: const Icon(Icons.calendar_today_outlined),
                        ),
                        child: Text(
                          _validUntil != null
                              ? _dateFmt.format(_validUntil!)
                              : 'lms.coupons.form.date_placeholder'.tr(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<LmsCouponScope>(
                    key: ValueKey(_scope),
                    initialValue: _scope,
                    decoration: InputDecoration(
                      labelText: 'lms.coupons.form.coupon_type'.tr(),
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: LmsCouponScope.global,
                        child: Text('lms.coupons.scope_global'.tr()),
                      ),
                      DropdownMenuItem(
                        value: LmsCouponScope.courseSpecific,
                        child: Text('lms.coupons.scope_course'.tr()),
                      ),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _scope = v);
                    },
                  ),
                  if (_scope == LmsCouponScope.courseSpecific) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      key: ValueKey('c_${_courseId ?? 'x'}'),
                      initialValue: _courseId != null &&
                              courses.any((c) => c.id == _courseId)
                          ? _courseId
                          : null,
                      decoration: InputDecoration(
                        labelText: 'lms.coupons.form.course'.tr(),
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        for (final c in courses)
                          DropdownMenuItem(
                            value: c.id,
                            child: Text(
                              c.title,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => _courseId = v),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  SwitchListTile(
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                    title: Text('lms.coupons.form.active'.tr()),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 14,
                        ),
                      ),
                      child: Text(
                        isEdit
                            ? 'lms.coupons.form.save'.tr()
                            : 'lms.coupons.form.create'.tr(),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
