import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/reports/services/pdf_export_service.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';
import 'package:profexcellent/features/shared/students/data/models/student_model.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

/// Route: /school-admin/reports-export
/// Lets school_admin and teachers generate and share PDF reports.
class ReportsExportScreen extends StatefulWidget {
  const ReportsExportScreen({super.key});

  @override
  State<ReportsExportScreen> createState() => _ReportsExportScreenState();
}

class _ReportsExportScreenState extends State<ReportsExportScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  StudentModel? _selectedStudent;
  String? _selectedClassId;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final sp = context.read<StudentProvider>();
      if (sp.students.isEmpty) await sp.loadStudents();
      if (sp.classes.isEmpty) await sp.loadClasses();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _exportStudentReport() async {
    if (_selectedStudent == null) return;
    setState(() => _exporting = true);
    try {
      final auth = context.read<AuthProvider>().user;
      final bytes = await PdfExportService.buildStudentReport(
        student: _selectedStudent!,
        schoolName: auth?.schoolId ?? 'ProfExcellent',
        grades: _fakeSampleGrades(),
        attendance: _fakeSampleAttendance(),
        teacherNotes: 'Élève sérieux, efforts constants. Peut progresser en maths.',
      );
      await PdfExportService.sharePdf(
          bytes, 'rapport_${_selectedStudent!.fullName}.pdf');
    } catch (e) {
      if (mounted) {
        ProfSnackbar.show(context,
            variant: ProfSnackbarVariant.error,
            message: 'reports.errors.export_failed'.tr());
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportClassReport() async {
    final sp = context.read<StudentProvider>();
    final cls = sp.classes.where((c) => c.id == _selectedClassId).firstOrNull;
    if (cls == null) return;
    setState(() => _exporting = true);
    try {
      final auth = context.read<AuthProvider>().user;
      final bytes = await PdfExportService.buildClassReport(
        className: cls.name,
        schoolName: auth?.schoolId ?? 'ProfExcellent',
        period: 'Année 2025-2026',
        students: _fakeSampleStudents(),
        stats: {
          'total_students': sp.students.length,
          'class_average': '13.4',
          'attendance_rate': 87,
          'pass_rate': 76,
        },
      );
      await PdfExportService.sharePdf(
          bytes, 'rapport_classe_${cls.name}.pdf');
    } catch (e) {
      if (mounted) {
        ProfSnackbar.show(context,
            variant: ProfSnackbarVariant.error,
            message: 'reports.errors.export_failed'.tr());
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<StudentProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('reports.title'.tr()),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(icon: Icon(Icons.person_outlined), text: 'Par élève'),
            Tab(icon: Icon(Icons.groups_outlined), text: 'Par classe'),
          ],
        ),
      ),
      body: sp.state == StudentUiState.loading
          ? const ProfSkeletonLoader(itemCount: 4)
          : TabBarView(
              controller: _tab,
              children: [
                _StudentReportTab(
                  students: sp.students,
                  selected: _selectedStudent,
                  onSelect: (s) => setState(() => _selectedStudent = s),
                  onExport: _exporting ? null : _exportStudentReport,
                  exporting: _exporting,
                ),
                _ClassReportTab(
                  classes: sp.classes,
                  selectedId: _selectedClassId,
                  onSelect: (id) => setState(() => _selectedClassId = id),
                  onExport: _exporting ? null : _exportClassReport,
                  exporting: _exporting,
                ),
              ],
            ),
    );
  }

  // ─── Fake sample data (replace with real API calls) ──────────────────────

  List<Map<String, dynamic>> _fakeSampleGrades() => [
        {'subject': 'Mathématiques', 'grade': 14.5, 'coefficient': 3},
        {'subject': 'Français', 'grade': 13.0, 'coefficient': 3},
        {'subject': 'Anglais', 'grade': 15.5, 'coefficient': 2},
        {'subject': 'Physique', 'grade': 12.0, 'coefficient': 2},
        {'subject': 'Histoire', 'grade': 11.5, 'coefficient': 2},
      ];

  List<Map<String, dynamic>> _fakeSampleAttendance() => [
        {'month': 'Septembre', 'present': 22, 'absent': 0, 'late': 1, 'rate': 95},
        {'month': 'Octobre', 'present': 20, 'absent': 2, 'late': 0, 'rate': 90},
        {'month': 'Novembre', 'present': 19, 'absent': 1, 'late': 3, 'rate': 87},
      ];

  List<Map<String, dynamic>> _fakeSampleStudents() => [
        {'name': 'Ahmed Benali', 'average': '14.2', 'presence_rate': 95, 'status': 'Bien'},
        {'name': 'Sara Idrissi', 'average': '16.0', 'presence_rate': 99, 'status': 'Très bien'},
        {'name': 'Youssef El Amrani', 'average': '10.5', 'presence_rate': 82, 'status': 'Passable'},
      ];
}

class _StudentReportTab extends StatelessWidget {
  const _StudentReportTab({
    required this.students,
    required this.selected,
    required this.onSelect,
    required this.onExport,
    required this.exporting,
  });

  final List<StudentModel> students;
  final StudentModel? selected;
  final ValueChanged<StudentModel?> onSelect;
  final VoidCallback? onExport;
  final bool exporting;

  @override
  Widget build(BuildContext context) {
    if (students.isEmpty) {
      return const ProfEmptyState(
        icon: Icons.people_outline,
        title: 'Aucun élève',
        subtitle: 'Les élèves apparaissent une fois chargés.',
      );
    }
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<StudentModel>(
            value: selected,
            decoration: const InputDecoration(
                labelText: 'Sélectionner un élève',
                border: OutlineInputBorder()),
            items: students
                .map((s) => DropdownMenuItem(
                      value: s,
                      child: Text(s.fullName),
                    ))
                .toList(),
            onChanged: onSelect,
          ),
          const SizedBox(height: AppSpacing.md),
          if (selected != null) ...[
            ProfCard(
              variant: ProfCardVariant.bordered,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _InfoRow(label: 'Nom', value: selected!.fullName),
                  _InfoRow(label: 'Classe', value: selected!.className ?? '—'),
                  _InfoRow(label: 'Statut', value: selected!.status),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          const Spacer(),
          FilledButton.icon(
            onPressed: selected == null || exporting ? null : onExport,
            icon: exporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.picture_as_pdf_outlined),
            label: Text(exporting ? 'Génération...' : 'Générer le rapport PDF'),
          ),
        ],
      ),
    );
  }
}

class _ClassReportTab extends StatelessWidget {
  const _ClassReportTab({
    required this.classes,
    required this.selectedId,
    required this.onSelect,
    required this.onExport,
    required this.exporting,
  });

  final List<ClassModel> classes;
  final String? selectedId;
  final ValueChanged<String?> onSelect;
  final VoidCallback? onExport;
  final bool exporting;

  @override
  Widget build(BuildContext context) {
    if (classes.isEmpty) {
      return const ProfEmptyState(
        icon: Icons.class_outlined,
        title: 'Aucune classe',
        subtitle: 'Ajoutez des classes pour générer des rapports.',
      );
    }
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            value: selectedId,
            decoration: const InputDecoration(
                labelText: 'Sélectionner une classe',
                border: OutlineInputBorder()),
            items: classes
                .map((c) => DropdownMenuItem(
                      value: c.id,
                      child: Text(c.name),
                    ))
                .toList(),
            onChanged: onSelect,
          ),
          const Spacer(),
          FilledButton.icon(
            onPressed: selectedId == null || exporting ? null : onExport,
            icon: exporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.picture_as_pdf_outlined),
            label: Text(
                exporting ? 'Génération...' : 'Générer le rapport de classe'),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label: ',
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 13)),
          Text(value, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}
