import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/library/data/models/library_settings_model.dart';
import 'package:profexcellent/features/shared/library/providers/library_provider.dart';
import 'package:profexcellent/locator.dart';

class LibrarySettingsScreen extends StatefulWidget {
  const LibrarySettingsScreen({super.key});

  @override
  State<LibrarySettingsScreen> createState() =>
      _LibrarySettingsScreenState();
}

class _LibrarySettingsScreenState extends State<LibrarySettingsScreen> {
  int _maxStudent = 2;
  int _maxStaff = 5;
  int _loanDays = 14;
  double _finePerDay = 1.0;
  String _currency = 'MAD';
  int _reminderDays = 2;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prov = context.read<LibraryProvider>();
      await prov.loadSettings();
      if (mounted && prov.settings != null) {
        _prefill(prov.settings!);
      }
    });
  }

  void _prefill(LibrarySettingsModel s) {
    setState(() {
      _maxStudent = s.maxBooksPerStudent;
      _maxStaff = s.maxBooksPerStaff;
      _loanDays = s.loanDurationDays;
      _finePerDay = s.finePerDay;
      _currency = s.fineCurrency;
      _reminderDays = s.reminderDaysBefore;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LibraryProvider>();
    final loading = prov.state == LibraryUiState.loading && !_loaded;

    return Scaffold(
      appBar: AppBar(title: Text('library.settings.title'.tr())),
      body: loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                _Stepper(
                  label: 'library.settings.max_student'.tr(),
                  value: _maxStudent,
                  min: 1,
                  max: 10,
                  onChanged: (v) => setState(() => _maxStudent = v),
                ),
                const Divider(),
                _Stepper(
                  label: 'library.settings.max_staff'.tr(),
                  value: _maxStaff,
                  min: 1,
                  max: 20,
                  onChanged: (v) => setState(() => _maxStaff = v),
                ),
                const Divider(),
                _Stepper(
                  label: 'library.settings.loan_days'.tr(),
                  value: _loanDays,
                  min: 1,
                  max: 60,
                  onChanged: (v) => setState(() => _loanDays = v),
                ),
                const Divider(),
                _Stepper(
                  label: 'library.settings.reminder_days'.tr(),
                  value: _reminderDays,
                  min: 0,
                  max: 14,
                  onChanged: (v) => setState(() => _reminderDays = v),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('library.settings.fine_per_day'.tr()),
                  trailing: SizedBox(
                    width: 120,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            initialValue: _finePerDay.toString(),
                            keyboardType:
                                const TextInputType.numberWithOptions(
                                    decimal: true),
                            decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                isDense: true),
                            onChanged: (v) {
                              final d = double.tryParse(v);
                              if (d != null) setState(() => _finePerDay = d);
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        DropdownButton<String>(
                          value: _currency,
                          underline: const SizedBox.shrink(),
                          items: ['MAD', 'EUR', 'USD']
                              .map((c) => DropdownMenuItem(
                                  value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _currency = v ?? 'MAD'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: prov.state == LibraryUiState.loading
                      ? null
                      : () => _save(prov),
                  child: Text('app.save'.tr()),
                ),
              ],
            ),
    );
  }

  Future<void> _save(LibraryProvider prov) async {
    final schoolId =
        locator<AuthProvider>().user?.schoolId ?? '';
    await prov.saveSettings(schoolId, {
      'max_books_per_student': _maxStudent,
      'max_books_per_staff': _maxStaff,
      'loan_duration_days': _loanDays,
      'fine_per_day': _finePerDay,
      'fine_currency': _currency,
      'reminder_days_before': _reminderDays,
    });
    if (!mounted) return;
    if (prov.state == LibraryUiState.error) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: (prov.errorKey ?? 'app.error.generic').tr(),
      );
    } else {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'app.saved'.tr(),
      );
    }
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });
  final String label;
  final int value;
  final int min;
  final int max;
  final void Function(int) onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: value > min ? () => onChanged(value - 1) : null,
            color: AppColors.primary,
          ),
          SizedBox(
            width: 32,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: AppTextStyles.forLocale(
                context,
                size: 16,
                weight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: value < max ? () => onChanged(value + 1) : null,
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
