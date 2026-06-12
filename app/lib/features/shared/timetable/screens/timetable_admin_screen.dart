import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_slot_model.dart';
import 'package:profexcellent/features/shared/timetable/providers/timetable_provider.dart';
import 'package:profexcellent/features/shared/timetable/screens/timetable_slot_form_sheet.dart';
import 'package:profexcellent/features/shared/timetable/widgets/weekly_timetable_grid.dart';

class TimetableAdminScreen extends StatefulWidget {
  const TimetableAdminScreen({super.key});

  @override
  State<TimetableAdminScreen> createState() => _TimetableAdminScreenState();
}

class _TimetableAdminScreenState extends State<TimetableAdminScreen> {
  String? _classId;
  int _weekOffset = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<StudentProvider>().loadClasses();
      final classes = context.read<StudentProvider>().classes;
      if (classes.isNotEmpty) {
        setState(() => _classId = classes.first.id);
        await _reload();
      }
    });
  }

  Future<void> _reload() async {
    if (_classId == null) return;
    final year = DateTime.now().year.toString();
    await context.read<TimetableProvider>().loadTimetable(
          classId: _classId,
          academicYear: year,
        );
  }

  int _todayDow() {
    final w = DateTime.now().weekday;
    return w <= 5 ? w : 1;
  }

  Future<void> _exportPdf() async {
    if (_classId == null) return;
    try {
      final bytes =
          await context.read<TimetableProvider>().exportToPdf(_classId!);
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/timetable_$_classId.pdf');
      await f.writeAsBytes(bytes, flush: true);
      await OpenFile.open(f.path);
      if (mounted) {
        ProfSnackbar.show(
          context,
          variant: ProfSnackbarVariant.success,
          message: 'app.done'.tr(),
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
  }

  @override
  Widget build(BuildContext context) {
    final stud = context.watch<StudentProvider>();
    final tt = context.watch<TimetableProvider>();
    final classes = stud.classes;

    return Scaffold(
      appBar: AppBar(
        title: Text('timetable.title'.tr()),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: _classId == null ? null : _exportPdf,
            tooltip: 'timetable.export_pdf'.tr(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _classId == null
            ? null
            : () async {
                await showTimetableSlotFormSheet(
                  context,
                  classId: _classId!,
                  academicYear: DateTime.now().year.toString(),
                );
                await _reload();
              },
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: DropdownButtonFormField<String>(
              value: _classId ?? '',
              decoration: InputDecoration(
                labelText: 'students.form.class_label'.tr(),
              ),
              items: classes
                  .map(
                    (ClassModel c) => DropdownMenuItem(
                      value: c.id,
                      child: Text(c.displayName),
                    ),
                  )
                  .toList(),
              onChanged: (v) async {
                setState(() => _classId = v);
                await _reload();
              },
            ),
          ),
          Expanded(
            child: tt.state == TimetableUiState.loading
                ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.table)
                : tt.state == TimetableUiState.error
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text((tt.errorKey ?? 'app.error.generic').tr()),
                            TextButton(
                              onPressed: _reload,
                              child: Text('app.retry'.tr()),
                            ),
                          ],
                        ),
                      )
                    : _classId == null
                        ? ProfEmptyState(
                            icon: Icons.class_outlined,
                            title: 'timetable.no_class'.tr(),
                            subtitle: 'classes.empty'.tr(),
                          )
                        : WeeklyTimetableGrid(
                            slots: tt.slots,
                            weekOffset: _weekOffset,
                            todayColumnIndex: _todayDow(),
                            studentParentView: false,
                            onSlotTap: (TimetableSlotModel s) async {
                              await showTimetableSlotFormSheet(
                                context,
                                classId: _classId!,
                                academicYear:
                                    DateTime.now().year.toString(),
                                existing: s,
                              );
                              await _reload();
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
