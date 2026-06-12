import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/admissions/data/models/academic_year_model.dart';
import 'package:profexcellent/features/shared/admissions/providers/admissions_provider.dart';

class AcademicYearsScreen extends StatefulWidget {
  const AcademicYearsScreen({super.key});

  @override
  State<AcademicYearsScreen> createState() =>
      _AcademicYearsScreenState();
}

class _AcademicYearsScreenState extends State<AcademicYearsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdmissionsProvider>().loadAcademicYears();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdmissionsProvider>();
    final loading = prov.state == AdmissionsUiState.loading &&
        prov.academicYears.isEmpty;

    return Scaffold(
      appBar: AppBar(title: Text('academic_years.title'.tr())),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showYearSheet(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text('academic_years.add'.tr()),
      ),
      body: loading
          ? const ProfSkeletonLoader(
              variant: ProfSkeletonVariant.listItem)
          : prov.academicYears.isEmpty
              ? ProfEmptyState(
                  icon: Icons.calendar_today_outlined,
                  title: 'academic_years.empty'.tr(),
                  subtitle: 'academic_years.add'.tr(),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: prov.academicYears.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (ctx, i) => _YearCard(
                    year: prov.academicYears[i],
                    onSetCurrent: () => _setCurrentYear(
                        prov.academicYears[i].id, prov),
                    onEdit: () => _showYearSheet(ctx,
                        existing: prov.academicYears[i]),
                    onToggleEnrollment: () =>
                        _toggleEnrollment(prov.academicYears[i], prov),
                  ),
                ),
    );
  }

  void _setCurrentYear(String id, AdmissionsProvider prov) async {
    await prov.setCurrentYear(id);
    if (!mounted) return;
    ProfSnackbar.show(
      context,
      variant: ProfSnackbarVariant.success,
      message: 'academic_years.set_current_success'.tr(),
    );
  }

  void _toggleEnrollment(
      AcademicYearModel year, AdmissionsProvider prov) async {
    await prov.updateAcademicYear(year.id, {
      ...prov.academicYears
          .where((y) => y.id == year.id)
          .first
          .toJson(),
      'enrollment_open': !year.enrollmentOpen,
    });
    if (!mounted) return;
    ProfSnackbar.show(
      context,
      variant: ProfSnackbarVariant.success,
      message: 'academic_years.enrollment_updated'.tr(),
    );
  }

  void _showYearSheet(BuildContext ctx,
      {AcademicYearModel? existing}) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.large)),
      ),
      builder: (_) => _YearSheet(existing: existing),
    );
  }
}

class _YearCard extends StatelessWidget {
  const _YearCard({
    required this.year,
    required this.onSetCurrent,
    required this.onEdit,
    required this.onToggleEnrollment,
  });
  final AcademicYearModel year;
  final VoidCallback onSetCurrent;
  final VoidCallback onEdit;
  final VoidCallback onToggleEnrollment;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    return ProfCard(
      variant: year.isCurrent
          ? ProfCardVariant.elevated
          : ProfCardVariant.bordered,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  year.name,
                  style: AppTextStyles.forLocale(
                    context,
                    size: 18,
                    weight: FontWeight.w800,
                    color: year.isCurrent
                        ? AppColors.primary
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              if (year.isCurrent)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius:
                        BorderRadius.circular(AppRadius.small),
                  ),
                  child: Text(
                    'academic_years.current'.tr(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: onEdit),
            ],
          ),
          Text(
            '${fmt.format(year.startDate)} → ${fmt.format(year.endDate)}',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'academic_years.enrollment_open'.tr(),
                      style:
                          const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                    Switch(
                      value: year.enrollmentOpen,
                      activeColor: AppColors.primary,
                      onChanged: (_) => onToggleEnrollment(),
                    ),
                  ],
                ),
              ),
              if (year.maxCapacity != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('academic_years.capacity'.tr(),
                        style: const TextStyle(
                            fontSize: 12, color: Colors.grey)),
                    Text(
                      '${year.totalApplications} / ${year.maxCapacity}',
                      style: AppTextStyles.forLocale(
                        context,
                        size: 16,
                        weight: FontWeight.w800,
                        color: year.totalApplications >=
                                (year.maxCapacity ?? 9999)
                            ? AppColors.error
                            : AppColors.primary,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (!year.isCurrent) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onSetCurrent,
                child:
                    Text('academic_years.set_current'.tr()),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _YearSheet extends StatefulWidget {
  const _YearSheet({this.existing});
  final AcademicYearModel? existing;

  @override
  State<_YearSheet> createState() => _YearSheetState();
}

class _YearSheetState extends State<_YearSheet> {
  final _nameCtrl = TextEditingController();
  final _capacityCtrl = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  bool _enrollmentOpen = false;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      final y = widget.existing!;
      _nameCtrl.text = y.name;
      _startDate = y.startDate;
      _endDate = y.endDate;
      _enrollmentOpen = y.enrollmentOpen;
      if (y.maxCapacity != null) {
        _capacityCtrl.text = '${y.maxCapacity}';
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _capacityCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.read<AdmissionsProvider>();
    final editing = widget.existing != null;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom:
            MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              editing
                  ? 'academic_years.edit'.tr()
                  : 'academic_years.add'.tr(),
              style: AppTextStyles.forLocale(
                context,
                size: 18,
                weight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ProfTextField(
              controller: _nameCtrl,
              label: 'academic_years.name'.tr(),
              hint: '2025-2026',
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _DateTile(
                    label: 'academic_years.start'.tr(),
                    date: _startDate,
                    onPicked: (d) => setState(() => _startDate = d),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _DateTile(
                    label: 'academic_years.end'.tr(),
                    date: _endDate,
                    onPicked: (d) => setState(() => _endDate = d),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
              controller: _capacityCtrl,
              label: 'academic_years.capacity'.tr(),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title:
                  Text('academic_years.enrollment_open'.tr()),
              value: _enrollmentOpen,
              activeColor: AppColors.primary,
              onChanged: (v) =>
                  setState(() => _enrollmentOpen = v),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () async {
                  if (_nameCtrl.text.isEmpty ||
                      _startDate == null ||
                      _endDate == null) {
                    ProfSnackbar.show(
                      context,
                      variant: ProfSnackbarVariant.error,
                      message: 'app.required_fields'.tr(),
                    );
                    return;
                  }
                  final data = {
                    'name': _nameCtrl.text.trim(),
                    'start_date': DateFormat('yyyy-MM-dd')
                        .format(_startDate!),
                    'end_date': DateFormat('yyyy-MM-dd').format(_endDate!),
                    'enrollment_open': _enrollmentOpen,
                    if (_capacityCtrl.text.isNotEmpty)
                      'max_capacity':
                          int.tryParse(_capacityCtrl.text.trim()),
                  };
                  Navigator.of(context).pop();
                  if (editing) {
                    await prov.updateAcademicYear(
                        widget.existing!.id, data);
                  } else {
                    await prov.createAcademicYear(data);
                  }
                  if (!context.mounted) return;
                  ProfSnackbar.show(
                    context,
                    variant: ProfSnackbarVariant.success,
                    message: 'app.saved'.tr(),
                  );
                },
                child: Text('app.save'.tr()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.label,
    required this.date,
    required this.onPicked,
  });
  final String label;
  final DateTime? date;
  final void Function(DateTime) onPicked;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.small),
      onTap: () async {
        final d = await showDatePicker(
          context: context,
          initialDate:
              date ?? DateTime.now().add(const Duration(days: 30)),
          firstDate: DateTime(2020),
          lastDate: DateTime(2040),
        );
        if (d != null) onPicked(d);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.calendar_today_outlined,
              size: 16),
          isDense: true,
        ),
        child: Text(
          date != null
              ? DateFormat('dd/MM/yyyy').format(date!)
              : '',
          style: const TextStyle(fontSize: 13),
        ),
      ),
    );
  }
}
