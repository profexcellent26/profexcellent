import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/students/data/repositories/student_repository.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

class StudentImportScreen extends StatefulWidget {
  const StudentImportScreen({super.key});

  @override
  State<StudentImportScreen> createState() => _StudentImportScreenState();
}

class _StudentImportScreenState extends State<StudentImportScreen> {
  String? _path;
  List<List<String>> _rows = [];
  bool _loading = false;
  int? _ok;
  int? _fail;
  List<String> _errs = [];

  Future<void> _pick() async {
    final r = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'xlsx', 'xls'],
    );
    if (r == null || r.files.single.path == null) return;
    final path = r.files.single.path!;
    if (!path.toLowerCase().endsWith('.csv')) {
      if (mounted) {
        ProfSnackbar.show(
          context,
          variant: ProfSnackbarVariant.warning,
          message: 'students.import.csv_only'.tr(),
        );
      }
      return;
    }
    final text = await File(path).readAsString();
    final lines = text.split(RegExp(r'\r?\n')).where((l) => l.trim().isNotEmpty).toList();
    final parsed = <List<String>>[];
    for (final line in lines) {
      parsed.add(line.split(',').map((e) => e.trim()).toList());
    }
    setState(() {
      _path = path;
      _rows = parsed;
      _ok = null;
      _fail = null;
      _errs = [];
    });
  }

  List<List<String>> get _preview => _rows.take(10).toList();

  Future<void> _runImport() async {
    if (_path == null) return;
    setState(() => _loading = true);
    try {
      final res = await context.read<StudentProvider>().importStudents(_path!);
      setState(() {
        _ok = res.ok;
        _fail = res.fail;
        _errs = res.errors;
      });
      if (mounted) {
        ProfSnackbar.show(
          context,
          variant: ProfSnackbarVariant.success,
          message: 'students.import.success'.tr(namedArgs: {'count': '${res.ok}'}),
        );
      }
    } on StudentRepositoryException catch (e) {
      if (mounted) {
        ProfSnackbar.show(
          context,
          variant: ProfSnackbarVariant.error,
          message: e.messageKey.tr(),
        );
      }
    } catch (_) {
      if (mounted) {
        ProfSnackbar.show(
          context,
          variant: ProfSnackbarVariant.error,
          message: 'app.error.generic'.tr(),
        );
      }
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('students.import.title'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ProfButton(
            label: 'students.import_file'.tr(),
            fullWidth: true,
            onPressed: _pick,
          ),
          if (_preview.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'students.import.preview'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfCard(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: [
                    for (var i = 0; i < _preview.first.length; i++)
                      DataColumn(label: Text('$i')),
                  ],
                  rows: [
                    for (final row in _preview)
                      DataRow(
                        cells: [
                          for (final cell in row)
                            DataCell(Text(cell)),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ProfButton(
              label: 'app.confirm'.tr(),
              fullWidth: true,
              isLoading: _loading,
              onPressed: _loading ? null : _runImport,
            ),
          ],
          if (_ok != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              'students.import.success'.tr(namedArgs: {'count': '$_ok'}),
              style: AppTextStyles.forLocale(
                context,
                color: AppColors.success,
                size: 15,
                weight: FontWeight.w600,
              ),
            ),
            if (_fail != null && _fail! > 0)
              Text(
                'students.import.errors'.tr(namedArgs: {'count': '$_fail'}),
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.error,
                  size: 15,
                  weight: FontWeight.w600,
                ),
              ),
            for (final e in _errs)
              Text(
                e,
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 13,
                  weight: FontWeight.w400,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
