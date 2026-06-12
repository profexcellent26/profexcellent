import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/core/widgets/prof_chip.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/hr/data/models/staff_attendance_model.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';

class HrAttendanceScreen extends StatefulWidget {
  const HrAttendanceScreen({super.key});

  @override
  State<HrAttendanceScreen> createState() => _HrAttendanceScreenState();
}

class _HrAttendanceScreenState extends State<HrAttendanceScreen> {
  DateTime _selectedDate = DateTime.now();
  String? _employeeType; // null = all
  String? _department;

  final Map<String, String> _statusMap = {};
  final Map<String, String?> _checkInMap = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    final dateStr =
        DateFormat('yyyy-MM-dd').format(_selectedDate);
    context.read<HrProvider>().loadDailyAttendance(
          date: dateStr,
          department: _department,
          employeeType: _employeeType,
        );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<HrProvider>();
    final employees = prov.dailyAttendance;
    final loading = prov.state == HrUiState.loading;

    return Scaffold(
      appBar: AppBar(
        title: Text('hr.attendance.title'.tr()),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_outlined),
            tooltip: 'app.save'.tr(),
            onPressed: loading ? null : () => _submit(prov),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(),
          if (prov.attendanceAlreadyMarked)
            Container(
              width: double.infinity,
              color: AppColors.warning.withValues(alpha: 0.15),
              padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.xs,
                  horizontal: AppSpacing.md),
              child: Text(
                'hr.attendance.already_marked'.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.warning,
                  size: 13,
                  weight: FontWeight.w600,
                ),
              ),
            ),
          Expanded(
            child: loading && employees.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primary))
                : employees.isEmpty
                    ? ProfEmptyState(
                        icon: Icons.group_outlined,
                        title: 'app.empty.title'.tr(),
                        subtitle: 'app.empty.subtitle'.tr(),
                      )
                    : ListView.builder(
                        itemCount: employees.length,
                        itemBuilder: (ctx, i) =>
                            _EmployeeAttRow(
                              record: employees[i],
                              status: _statusMap[
                                      employees[i].employeeId] ??
                                  employees[i].status,
                              onStatusChanged: (s) => setState(() =>
                                  _statusMap[employees[i].employeeId] = s),
                            ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.check_circle_outline),
            label: Text('hr.attendance.mark_all_present'.tr()),
            onPressed: () {
              setState(() {
                for (final e in employees) {
                  _statusMap[e.employeeId] = 'present';
                }
              });
            },
          ),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest
          .withValues(alpha: 0.4),
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      child: Column(
        children: [
          InkWell(
            onTap: _pickDate,
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'hr.attendance.date'.tr(),
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: const Icon(Icons.calendar_today_outlined,
                    size: 18),
              ),
              child: Text(
                DateFormat('dd/MM/yyyy').format(_selectedDate),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _typeChip(null, 'hr.attendance.employee_type.all'.tr()),
                const SizedBox(width: AppSpacing.xs),
                _typeChip(
                    'staff', 'hr.attendance.employee_type.staff'.tr()),
                const SizedBox(width: AppSpacing.xs),
                _typeChip(
                    'teacher',
                    'hr.attendance.employee_type.teachers'.tr()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeChip(String? type, String label) {
    return ProfChip(
      label: label,
      variant: ProfChipVariant.filter,
      selected: _employeeType == type,
      onSelected: (_) {
        setState(() => _employeeType = type);
        _load();
      },
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _load();
    }
  }

  Future<void> _submit(HrProvider prov) async {
    final dateStr =
        DateFormat('yyyy-MM-dd').format(_selectedDate);
    final records = prov.dailyAttendance.map((e) {
      return {
        'employee_id': e.employeeId,
        'employee_type': e.employeeType,
        'status': _statusMap[e.employeeId] ?? e.status,
        if (_checkInMap[e.employeeId] != null)
          'check_in': _checkInMap[e.employeeId],
      };
    }).toList();

    await prov.markBulkAttendance(dateStr, records);
    if (!mounted) return;

    if (prov.state == HrUiState.error) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: (prov.errorKey ?? 'app.error.generic').tr(),
      );
    } else {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'hr.attendance.saved'.tr(),
      );
    }
  }
}

class _EmployeeAttRow extends StatelessWidget {
  const _EmployeeAttRow({
    required this.record,
    required this.status,
    required this.onStatusChanged,
  });
  final StaffAttendanceModel record;
  final String status;
  final void Function(String) onStatusChanged;

  static const _statuses = [
    ('present', '🟢'),
    ('absent', '🔴'),
    ('half_day', '🟡'),
    ('on_leave', '🔵'),
  ];

  @override
  Widget build(BuildContext context) {
    final name = record.employeeName ?? record.employeeId;
    final initials = name
        .split(' ')
        .map((w) => w.isNotEmpty ? w[0] : '')
        .take(2)
        .join()
        .toUpperCase();

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      child: Row(
        children: [
          ProfAvatar(
            initials: initials,
            size: ProfAvatarSize.medium,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTextStyles.forLocale(
                    context,
                    size: 14,
                    weight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface),
                ),
                if (record.jobTitle != null)
                  Text(
                    record.jobTitle!,
                    style: AppTextStyles.forLocale(
                      context,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                      size: 12,
                  weight: FontWeight.w400),
                  ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: _statuses.map((s) {
              final (val, emoji) = s;
              return GestureDetector(
                onTap: () => onStatusChanged(val),
                child: Container(
                  width: 36,
                  height: 36,
                  margin: const EdgeInsets.only(left: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: status == val
                        ? AppColors.primary.withValues(alpha: 0.15)
                        : Colors.transparent,
                    border: Border.all(
                      color: status == val
                          ? AppColors.primary
                          : Colors.transparent,
                    ),
                  ),
                  child: Center(child: Text(emoji, style: const TextStyle(fontSize: 16))),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
