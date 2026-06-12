import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_dialog.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_decision_model.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_document_model.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_form_model.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_interview_model.dart';
import 'package:profexcellent/features/shared/admissions/providers/admissions_provider.dart';
import 'package:profexcellent/features/shared/admissions/services/acceptance_letter_pdf_service.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

class ApplicationDetailScreen extends StatefulWidget {
  const ApplicationDetailScreen({super.key, required this.applicationId});
  final String applicationId;

  @override
  State<ApplicationDetailScreen> createState() =>
      _ApplicationDetailScreenState();
}

class _ApplicationDetailScreenState extends State<ApplicationDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdmissionsProvider>().loadApplicationById(
            widget.applicationId,
          );
      context.read<StudentProvider>().loadClasses();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdmissionsProvider>();
    final detail = prov.detail;
    final loading =
        prov.state == AdmissionsUiState.loading && detail == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(detail?.admission.applicationNumber ??
            'admissions.title'.tr()),
        actions: [
          if (detail != null)
            _StatusMenuButton(
              current: detail.admission.status,
              onSelect: (s) => _changeStatus(s, prov),
            ),
        ],
        bottom: loading
            ? null
            : TabBar(
                controller: _tabs,
                isScrollable: true,
                tabs: [
                  Tab(text: 'admissions.tabs.dossier'.tr()),
                  Tab(text: 'admissions.tabs.documents'.tr()),
                  Tab(text: 'admissions.tabs.interview'.tr()),
                  Tab(text: 'admissions.tabs.decision'.tr()),
                ],
              ),
      ),
      body: loading
          ? const ProfSkeletonLoader(
              variant: ProfSkeletonVariant.profile)
          : detail == null
              ? Center(child: Text('app.error.not_found'.tr()))
              : TabBarView(
                  controller: _tabs,
                  children: [
                    _DossierTab(admission: detail.admission),
                    _DocumentsTab(documents: detail.documents),
                    _InterviewTab(
                      admission: detail.admission,
                      interviews: detail.interviews,
                      classes:
                          context.watch<StudentProvider>().classes,
                    ),
                    _DecisionTab(
                      admission: detail.admission,
                      decision: detail.decision,
                      classes:
                          context.watch<StudentProvider>().classes,
                    ),
                  ],
                ),
    );
  }

  void _changeStatus(String status, AdmissionsProvider prov) async {
    await prov.updateStatus(widget.applicationId, status);
    if (!mounted) return;
    if (prov.state == AdmissionsUiState.error) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: (prov.errorKey ?? 'app.error.generic').tr(),
      );
    } else {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'admissions.status_updated'.tr(),
      );
    }
  }
}

class _StatusMenuButton extends StatelessWidget {
  const _StatusMenuButton({
    required this.current,
    required this.onSelect,
  });
  final String current;
  final void Function(String) onSelect;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      onSelected: onSelect,
      itemBuilder: (_) => [
        'submitted',
        'under_review',
        'interview_scheduled',
        'accepted',
        'rejected',
        'waitlisted',
      ]
          .where((s) => s != current)
          .map((s) => PopupMenuItem(
                value: s,
                child: Text('admissions.status.$s'.tr()),
              ))
          .toList(),
    );
  }
}

// ── Dossier tab ───────────────────────────────────────────────────────────────

class _DossierTab extends StatelessWidget {
  const _DossierTab({required this.admission});
  final AdmissionFormModel admission;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat.yMMMd();
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        // Status timeline
        _AdmissionTimeline(status: admission.status),
        const SizedBox(height: AppSpacing.md),
        // Applicant info
        _InfoCard(
          title: 'admissions.applicant'.tr(),
          icon: Icons.person_outline,
          children: [
            _Row('app.name'.tr(), admission.applicantFullName),
            _Row('app.gender'.tr(), admission.gender),
            if (admission.dateOfBirth != null)
              _Row('app.dob'.tr(), fmt.format(admission.dateOfBirth!)),
            if (admission.nationality != null)
              _Row('app.nationality'.tr(), admission.nationality!),
            if (admission.applyingForClass != null)
              _Row('admissions.applied_for'.tr(),
                  admission.applyingForClass!),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        // Previous school
        if (admission.previousSchool != null)
          _InfoCard(
            title: 'admissions.previous_school'.tr(),
            icon: Icons.school_outlined,
            children: [
              _Row('app.school'.tr(), admission.previousSchool!),
              if (admission.previousClass != null)
                _Row('app.class'.tr(), admission.previousClass!),
              if (admission.previousGradeAverage != null)
                _Row('app.average'.tr(),
                    '${admission.previousGradeAverage}'),
            ],
          ),
        const SizedBox(height: AppSpacing.sm),
        // Parents
        _InfoCard(
          title: 'app.parents'.tr(),
          icon: Icons.family_restroom_outlined,
          children: [
            if (admission.fatherName != null)
              _Row('app.father'.tr(), admission.fatherName!),
            if (admission.fatherPhone != null)
              _Row('app.phone'.tr(), admission.fatherPhone!),
            if (admission.fatherEmail != null)
              _Row('app.email'.tr(), admission.fatherEmail!),
            if (admission.motherName != null)
              _Row('app.mother'.tr(), admission.motherName!),
            if (admission.motherPhone != null)
              _Row('app.phone'.tr(), admission.motherPhone!),
          ],
        ),
        if (admission.medicalNotes != null ||
            admission.specialNeeds != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _InfoCard(
            title: 'admissions.medical'.tr(),
            icon: Icons.medical_information_outlined,
            children: [
              if (admission.medicalNotes != null)
                _Row('admissions.medical_notes'.tr(),
                    admission.medicalNotes!),
              if (admission.specialNeeds != null)
                _Row('admissions.special_needs'.tr(),
                    admission.specialNeeds!),
            ],
          ),
        ],
      ],
    );
  }
}

class _AdmissionTimeline extends StatelessWidget {
  const _AdmissionTimeline({required this.status});
  final String status;

  static const _steps = [
    ('submitted', Icons.send_outlined),
    ('under_review', Icons.visibility_outlined),
    ('interview_scheduled', Icons.event_outlined),
    ('accepted', Icons.check_circle_outline),
    ('enrolled', Icons.school_outlined),
  ];

  int get _currentIndex =>
      _steps.indexWhere((s) => s.$1 == status);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          // Connector line
          final stepIndex = i ~/ 2;
          final passed = stepIndex < _currentIndex;
          return Expanded(
            child: Container(
              height: 2,
              color: passed
                  ? AppColors.primary
                  : Colors.grey.shade300,
            ),
          );
        }
        final stepIndex = i ~/ 2;
        final step = _steps[stepIndex];
        final (label, icon) = step;
        final done = stepIndex < _currentIndex;
        final active = stepIndex == _currentIndex;
        return Column(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: active
                    ? AppColors.primary
                    : done
                        ? AppColors.primary.withValues(alpha: 0.6)
                        : Colors.grey.shade200,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 16,
                color: (active || done)
                    ? Colors.white
                    : Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: 48,
              child: Text(
                'admissions.status.$label'.tr(),
                style: TextStyle(
                  fontSize: 8,
                  color: active
                      ? AppColors.primary
                      : Colors.grey.shade500,
                  fontWeight:
                      active ? FontWeight.w700 : FontWeight.w400,
                ),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.icon,
    required this.children,
  });
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      variant: ProfCardVariant.bordered,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 18),
              const SizedBox(width: AppSpacing.xs),
              Text(
                title,
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.primary,
                  size: 13,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const Divider(height: AppSpacing.md),
          ...children,
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.55),
                size: 12,
                weight: FontWeight.w400,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.forLocale(
                context,
                size: 13,
                weight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Documents tab ─────────────────────────────────────────────────────────────

class _DocumentsTab extends StatelessWidget {
  const _DocumentsTab({required this.documents});
  final List<AdmissionDocumentModel> documents;

  static const _required = [
    'birth_cert',
    'report_card',
    'photo',
  ];

  @override
  Widget build(BuildContext context) {
    final present = documents.map((d) => d.documentType).toSet();

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(
          'admissions.docs.checklist'.tr(),
          style: AppTextStyles.forLocale(
            context,
            size: 13,
            weight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ..._required.map((type) {
          final has = present.contains(type);
          return ListTile(
            dense: true,
            leading: Icon(
              has ? Icons.check_circle_outline : Icons.radio_button_unchecked,
              color: has ? AppColors.success : Colors.grey,
            ),
            title: Text(
              'admissions.doc_type.$type'.tr(),
              style: TextStyle(
                  color: has
                      ? Theme.of(context).colorScheme.onSurface
                      : Colors.grey),
            ),
          );
        }),
        if (documents.isNotEmpty) ...[
          const Divider(height: AppSpacing.lg),
          ...documents.map((d) => _DocTile(doc: d)),
        ] else ...[
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: Text(
              'admissions.docs.empty'.tr(),
              style: const TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ],
    );
  }
}

class _DocTile extends StatelessWidget {
  const _DocTile({required this.doc});
  final AdmissionDocumentModel doc;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.insert_drive_file_outlined,
          color: AppColors.primary),
      title: Text(doc.fileName),
      subtitle: Text('admissions.doc_type.${doc.documentType}'.tr()),
      trailing: IconButton(
        icon: const Icon(Icons.download_outlined),
        onPressed: () {},
      ),
    );
  }
}

// ── Interview tab ─────────────────────────────────────────────────────────────

class _InterviewTab extends StatelessWidget {
  const _InterviewTab({
    required this.admission,
    required this.interviews,
    required this.classes,
  });
  final AdmissionFormModel admission;
  final List<AdmissionInterviewModel> interviews;
  final List<ClassModel> classes;

  AdmissionInterviewModel? get _latest =>
      interviews.isNotEmpty ? interviews.last : null;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (_latest == null) ...[
          Center(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.event_outlined),
              label: Text('admissions.interview.schedule'.tr()),
              onPressed: () =>
                  _showScheduleSheet(context),
            ),
          ),
        ] else ...[
          _InterviewCard(
            interview: _latest!,
            onRecordResult: () =>
                _showResultSheet(context, _latest!),
          ),
        ],
        if (interviews.length > 1) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'admissions.interview.history'.tr(),
            style: AppTextStyles.forLocale(
              context,
              size: 13,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          ...interviews
              .sublist(0, interviews.length - 1)
              .map((i) => _InterviewCard(interview: i)),
        ],
      ],
    );
  }

  void _showScheduleSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.large)),
      ),
      builder: (_) =>
          _ScheduleInterviewSheet(admissionId: admission.id),
    );
  }

  void _showResultSheet(
      BuildContext context, AdmissionInterviewModel interview) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.large)),
      ),
      builder: (_) => _RecordResultSheet(
        admissionId: admission.id,
        interviewId: interview.id,
      ),
    );
  }
}

class _InterviewCard extends StatelessWidget {
  const _InterviewCard({required this.interview, this.onRecordResult});
  final AdmissionInterviewModel interview;
  final VoidCallback? onRecordResult;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    final (resultColor, resultBg) = switch (interview.result) {
      'passed' => (Colors.green.shade700, Colors.green.shade50),
      'failed' => (Colors.red.shade700, Colors.red.shade50),
      _ => (Colors.orange.shade700, Colors.orange.shade50),
    };

    return ProfCard(
      variant: ProfCardVariant.bordered,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event_outlined, color: AppColors.primary),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${fmt.format(interview.scheduledDate)} à ${interview.scheduledTime}',
                style: AppTextStyles.forLocale(
                  context,
                  size: 14,
                  weight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: resultBg,
                  borderRadius:
                      BorderRadius.circular(AppRadius.small),
                ),
                child: Text(
                  'admissions.interview.result.${interview.result}'.tr(),
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: resultColor),
                ),
              ),
            ],
          ),
          if (interview.location != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(interview.location!,
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],
          if (interview.interviewerName != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text('Entretien par : ${interview.interviewerName}',
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],
          if (interview.result == 'pending' &&
              onRecordResult != null) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onRecordResult,
                child:
                    Text('admissions.interview.record_result'.tr()),
              ),
            ),
          ],
          if (interview.resultNotes != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(interview.resultNotes!,
                style: TextStyle(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                    fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

class _ScheduleInterviewSheet extends StatefulWidget {
  const _ScheduleInterviewSheet({required this.admissionId});
  final String admissionId;

  @override
  State<_ScheduleInterviewSheet> createState() =>
      _ScheduleInterviewSheetState();
}

class _ScheduleInterviewSheetState
    extends State<_ScheduleInterviewSheet> {
  DateTime? _date;
  TimeOfDay? _time;
  final _locationCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _locationCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.read<AdmissionsProvider>();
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'admissions.interview.schedule'.tr(),
              style: AppTextStyles.forLocale(
                context,
                size: 18,
                weight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _DatePickerTile(
              label: 'hr.attendance.date'.tr(),
              date: _date,
              onPicked: (d) => setState(() => _date = d),
            ),
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('app.time'.tr()),
              trailing: Text(_time?.format(context) ?? '--:--'),
              onTap: () async {
                final t = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.now(),
                );
                if (t != null) setState(() => _time = t);
              },
            ),
            ProfTextField(
              controller: _locationCtrl,
              label: 'admissions.interview.location'.tr(),
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
              controller: _notesCtrl,
              label: 'admissions.interview.notes'.tr(),
              maxLines: 3,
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
                onPressed:
                    _date == null || _time == null ? null : () async {
                  final dateStr = DateFormat('yyyy-MM-dd').format(_date!);
                  final timeStr =
                      '${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}';
                  Navigator.of(context).pop();
                  await prov.scheduleInterview(
                    widget.admissionId,
                    {
                      'scheduled_date': dateStr,
                      'scheduled_time': timeStr,
                      'location': _locationCtrl.text.trim(),
                      'notes': _notesCtrl.text.trim(),
                    },
                  );
                  if (!context.mounted) return;
                  if (prov.state != AdmissionsUiState.error) {
                    ProfSnackbar.show(
                      context,
                      variant: ProfSnackbarVariant.success,
                      message: 'admissions.interview.scheduled'.tr(),
                    );
                  }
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

class _RecordResultSheet extends StatefulWidget {
  const _RecordResultSheet({
    required this.admissionId,
    required this.interviewId,
  });
  final String admissionId;
  final String interviewId;

  @override
  State<_RecordResultSheet> createState() =>
      _RecordResultSheetState();
}

class _RecordResultSheetState extends State<_RecordResultSheet> {
  String _result = 'passed';
  final _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.read<AdmissionsProvider>();
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom:
            MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'admissions.interview.record_result'.tr(),
            style: AppTextStyles.forLocale(
              context,
              size: 18,
              weight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'passed',
                label:
                    Text('admissions.interview.result.passed'.tr()),
                icon: const Icon(Icons.check),
              ),
              ButtonSegment(
                value: 'failed',
                label:
                    Text('admissions.interview.result.failed'.tr()),
                icon: const Icon(Icons.close),
              ),
            ],
            selected: {_result},
            onSelectionChanged: (s) =>
                setState(() => _result = s.first),
          ),
          const SizedBox(height: AppSpacing.md),
          ProfTextField(
            controller: _notesCtrl,
            label: 'admissions.interview.notes'.tr(),
            maxLines: 3,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _result == 'passed'
                    ? AppColors.success
                    : AppColors.error,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () async {
                Navigator.of(context).pop();
                await prov.recordInterviewResult(
                  widget.admissionId,
                  widget.interviewId,
                  _result,
                  _notesCtrl.text.trim().isEmpty
                      ? null
                      : _notesCtrl.text.trim(),
                );
                if (!context.mounted) return;
                if (prov.state != AdmissionsUiState.error) {
                  ProfSnackbar.show(
                    context,
                    variant: ProfSnackbarVariant.success,
                    message: 'admissions.interview.result_recorded'.tr(),
                  );
                }
              },
              child: Text('app.save'.tr()),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Decision tab ──────────────────────────────────────────────────────────────

class _DecisionTab extends StatefulWidget {
  const _DecisionTab({
    required this.admission,
    required this.decision,
    required this.classes,
  });
  final AdmissionFormModel admission;
  final AdmissionDecisionModel? decision;
  final List<ClassModel> classes;

  @override
  State<_DecisionTab> createState() => _DecisionTabState();
}

class _DecisionTabState extends State<_DecisionTab> {
  String _decisionChoice = 'accepted';
  String? _selectedClassId;
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdmissionsProvider>();
    final decision = widget.decision;

    if (decision != null) {
      return _DecisionCard(
        decision: decision,
        admission: widget.admission,
        onDownloadLetter: () => _downloadLetter(context, prov),
        onEnroll: !decision.enrolled &&
                decision.decision == 'accepted'
            ? () => _confirmEnroll(context, prov)
            : null,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(
          'admissions.decision.title'.tr(),
          style: AppTextStyles.forLocale(
            context,
            size: 14,
            weight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(
              value: 'accepted',
              label: Text('admissions.decision.accept'.tr()),
              icon: const Icon(Icons.check_circle_outline),
            ),
            ButtonSegment(
              value: 'rejected',
              label: Text('admissions.decision.reject'.tr()),
              icon: const Icon(Icons.cancel_outlined),
            ),
            ButtonSegment(
              value: 'waitlisted',
              label: Text('admissions.decision.waitlist'.tr()),
              icon: const Icon(Icons.hourglass_empty_outlined),
            ),
          ],
          selected: {_decisionChoice},
          onSelectionChanged: (s) =>
              setState(() => _decisionChoice = s.first),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_decisionChoice == 'accepted' &&
            widget.classes.isNotEmpty)
          DropdownButtonFormField<String>(
            decoration: InputDecoration(
              labelText: 'admissions.decision.assign_class'.tr(),
              border: const OutlineInputBorder(),
            ),
            value: _selectedClassId,
            items: widget.classes
                .map((c) => DropdownMenuItem(
                      value: c.id,
                      child: Text(c.displayName),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _selectedClassId = v),
          ),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(
          controller: _reasonCtrl,
          label: 'admissions.decision.reason'.tr(),
          maxLines: 3,
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: Text(
            _decisionChoice == 'accepted'
                ? 'admissions.decision.preview_accept'.tr()
                : _decisionChoice == 'rejected'
                    ? 'admissions.decision.preview_reject'.tr()
                    : 'admissions.decision.preview_waitlist'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: AppColors.primary,
              size: 12,
              weight: FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _decisionChoice == 'accepted'
                ? AppColors.success
                : _decisionChoice == 'rejected'
                    ? AppColors.error
                    : Colors.orange,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: prov.state == AdmissionsUiState.loading
              ? null
              : () => _submitDecision(context, prov),
          child: Text('admissions.decision.title'.tr()),
        ),
      ],
    );
  }

  Future<void> _submitDecision(
      BuildContext ctx, AdmissionsProvider prov) async {
    await prov.makeDecision(widget.admission.id, {
      'decision': _decisionChoice,
      'reason': _reasonCtrl.text.trim(),
      if (_selectedClassId != null)
        'assigned_class_id': _selectedClassId,
    });
    if (!mounted) return;
    if (prov.state == AdmissionsUiState.error) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: (prov.errorKey ?? 'app.error.generic').tr(),
      );
    } else {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'admissions.decision.saved'.tr(),
      );
    }
  }

  void _confirmEnroll(BuildContext ctx, AdmissionsProvider prov) {
    ProfDialog.show(
      ctx,
      variant: ProfDialogVariant.info,
      title: 'admissions.enroll.button'.tr(),
      message: 'admissions.enroll.confirm'.tr(),
      confirmLabel: 'admissions.enroll.button'.tr(),
      onConfirm: () async {
        Navigator.of(ctx).pop();
        final result = await prov.enrollStudent(widget.admission.id);
        if (!mounted) return;
        if (result != null) {
          ProfSnackbar.show(
            context,
            variant: ProfSnackbarVariant.success,
            message: 'admissions.enroll.success'.tr(),
          );
        } else {
          ProfSnackbar.show(
            context,
            variant: ProfSnackbarVariant.error,
            message: (prov.errorKey ?? 'app.error.generic').tr(),
          );
        }
      },
    );
  }

  Future<void> _downloadLetter(
      BuildContext ctx, AdmissionsProvider prov) async {
    try {
      await prov.downloadLetter(widget.admission.id);
      if (!mounted) return;
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.info,
        message: 'admissions.letter.download'.tr(),
      );
    } catch (_) {
      if (!mounted) return;
      await AcceptanceLetterPdfService.generate(
        admission: widget.admission,
        assignedClass: widget.decision?.assignedClassName ?? '',
      );
      if (!mounted) return;
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'admissions.letter.download'.tr(),
      );
    }
  }
}

class _DecisionCard extends StatelessWidget {
  const _DecisionCard({
    required this.decision,
    required this.admission,
    required this.onDownloadLetter,
    this.onEnroll,
  });
  final AdmissionDecisionModel decision;
  final AdmissionFormModel admission;
  final VoidCallback onDownloadLetter;
  final VoidCallback? onEnroll;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat.yMMMd();
    final (color, bg) = switch (decision.decision) {
      'accepted' => (AppColors.success, Colors.green.shade50),
      'rejected' => (AppColors.error, Colors.red.shade50),
      _ => (Colors.orange, Colors.orange.shade50),
    };

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppRadius.large),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Icon(
                decision.decision == 'accepted'
                    ? Icons.check_circle_outline
                    : decision.decision == 'rejected'
                        ? Icons.cancel_outlined
                        : Icons.hourglass_empty_outlined,
                color: color,
                size: 48,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'admissions.decision.${decision.decision}'.tr(),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              Text(
                fmt.format(decision.decisionDate),
                style: const TextStyle(color: Colors.grey),
              ),
              if (decision.assignedClassName != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Classe : ${decision.assignedClassName}',
                  style: TextStyle(color: color, fontWeight: FontWeight.w600),
                ),
              ],
              if (decision.decisionReason != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  decision.decisionReason!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: color.withValues(alpha: 0.8)),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          icon: const Icon(Icons.download_outlined),
          label: Text('admissions.letter.download'.tr()),
          onPressed: onDownloadLetter,
        ),
        if (onEnroll != null) ...[
          const SizedBox(height: AppSpacing.sm),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.school_outlined),
            label: Text('admissions.enroll.button'.tr()),
            onPressed: onEnroll,
          ),
        ],
      ],
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  const _DatePickerTile({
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
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        );
        if (picked != null) onPicked(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.calendar_today_outlined),
        ),
        child: Text(
          date != null ? DateFormat('dd/MM/yyyy').format(date!) : '',
          style: AppTextStyles.forLocale(
            context,
            size: 14,
            weight: FontWeight.w400,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
