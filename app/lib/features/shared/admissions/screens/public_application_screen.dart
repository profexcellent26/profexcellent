import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/admissions/providers/admissions_provider.dart';

class PublicApplicationScreen extends StatefulWidget {
  const PublicApplicationScreen({super.key, required this.schoolDomain});
  final String schoolDomain;

  @override
  State<PublicApplicationScreen> createState() =>
      _PublicApplicationScreenState();
}

class _PublicApplicationScreenState extends State<PublicApplicationScreen> {
  int _step = 0;
  bool _submitted = false;
  String? _applicationNumber;

  // Step 1 controllers
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  String _gender = 'male';
  DateTime? _dateOfBirth;
  final _nationalityCtrl = TextEditingController();
  String? _applyingForClass;
  final _prevSchoolCtrl = TextEditingController();
  final _prevAverageCtrl = TextEditingController();

  // Step 2 controllers
  final _fatherNameCtrl = TextEditingController();
  final _fatherPhoneCtrl = TextEditingController();
  final _fatherEmailCtrl = TextEditingController();
  final _fatherOccupCtrl = TextEditingController();
  final _motherNameCtrl = TextEditingController();
  final _motherPhoneCtrl = TextEditingController();
  final _motherEmailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();

  // Step 4
  final _medicalCtrl = TextEditingController();
  final _specialNeedsCtrl = TextEditingController();
  String? _referralSource;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context
          .read<AdmissionsProvider>()
          .loadPublicSchoolInfo(widget.schoolDomain);
    });
  }

  @override
  void dispose() {
    for (final c in [
      _firstNameCtrl, _lastNameCtrl, _nationalityCtrl, _prevSchoolCtrl,
      _prevAverageCtrl, _fatherNameCtrl, _fatherPhoneCtrl, _fatherEmailCtrl,
      _fatherOccupCtrl, _motherNameCtrl, _motherPhoneCtrl, _motherEmailCtrl,
      _addressCtrl, _cityCtrl, _medicalCtrl, _specialNeedsCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdmissionsProvider>();
    final schoolInfo = prov.publicSchoolInfo;

    if (_submitted) {
      return _SuccessScreen(applicationNumber: _applicationNumber ?? '');
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              color: AppColors.primary,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: AppSpacing.lg),
              child: Column(
                children: [
                  if (schoolInfo?.logoUrl != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        schoolInfo!.logoUrl!,
                        height: 52,
                        width: 52,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.school,
                            color: Colors.white,
                            size: 52),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    schoolInfo?.name ?? 'admissions.public.title'.tr(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    'admissions.title'.tr(),
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            // Stepper indicator
            _StepIndicator(current: _step),
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: _buildStep(prov, schoolInfo?.openClasses ?? []),
              ),
            ),
            // Navigation
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            setState(() => _step--),
                        child: Text('app.back'.tr()),
                      ),
                    ),
                  if (_step > 0)
                    const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed:
                          prov.state == AdmissionsUiState.loading
                              ? null
                              : () => _onNext(prov),
                      child: prov.state == AdmissionsUiState.loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2))
                          : Text(_step < 3
                              ? 'app.next'.tr()
                              : 'app.submit'.tr()),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(AdmissionsProvider prov, List<String> openClasses) {
    switch (_step) {
      case 0:
        return _Step1(
          firstNameCtrl: _firstNameCtrl,
          lastNameCtrl: _lastNameCtrl,
          gender: _gender,
          onGenderChanged: (g) => setState(() => _gender = g),
          dateOfBirth: _dateOfBirth,
          onDobPicked: (d) => setState(() => _dateOfBirth = d),
          nationalityCtrl: _nationalityCtrl,
          applyingForClass: _applyingForClass,
          openClasses: openClasses,
          onClassChanged: (c) =>
              setState(() => _applyingForClass = c),
          prevSchoolCtrl: _prevSchoolCtrl,
          prevAverageCtrl: _prevAverageCtrl,
        );
      case 1:
        return _Step2(
          fatherNameCtrl: _fatherNameCtrl,
          fatherPhoneCtrl: _fatherPhoneCtrl,
          fatherEmailCtrl: _fatherEmailCtrl,
          fatherOccupCtrl: _fatherOccupCtrl,
          motherNameCtrl: _motherNameCtrl,
          motherPhoneCtrl: _motherPhoneCtrl,
          motherEmailCtrl: _motherEmailCtrl,
          addressCtrl: _addressCtrl,
          cityCtrl: _cityCtrl,
        );
      case 2:
        return _Step3();
      default:
        return _Step4(
          medicalCtrl: _medicalCtrl,
          specialNeedsCtrl: _specialNeedsCtrl,
          referralSource: _referralSource,
          onReferralChanged: (r) =>
              setState(() => _referralSource = r),
          summary: _buildSummary(),
        );
    }
  }

  String _buildSummary() {
    final parts = <String>[
      '${_firstNameCtrl.text} ${_lastNameCtrl.text}',
      if (_applyingForClass != null) 'Classe: $_applyingForClass',
      if (_fatherNameCtrl.text.isNotEmpty)
        'Père: ${_fatherNameCtrl.text}',
    ];
    return parts.join('\n');
  }

  void _onNext(AdmissionsProvider prov) async {
    if (_step < 3) {
      if (_step == 0 && _firstNameCtrl.text.isEmpty) {
        ProfSnackbar.show(
          context,
          variant: ProfSnackbarVariant.error,
          message: 'app.required_fields'.tr(),
        );
        return;
      }
      setState(() => _step++);
      return;
    }
    // Submit
    final schoolId = prov.publicSchoolInfo != null ? '1' : '1';
    final yearId = '1';
    final data = <String, dynamic>{
      'school_id': schoolId,
      'academic_year_id': yearId,
      'applicant_first_name': _firstNameCtrl.text.trim(),
      'applicant_last_name': _lastNameCtrl.text.trim(),
      'gender': _gender,
      'date_of_birth':
          _dateOfBirth?.toIso8601String().substring(0, 10),
      'nationality': _nationalityCtrl.text.trim(),
      'applying_for_class': _applyingForClass,
      'previous_school': _prevSchoolCtrl.text.trim(),
      'previous_grade_average': _prevAverageCtrl.text.trim(),
      'father_name': _fatherNameCtrl.text.trim(),
      'father_phone': _fatherPhoneCtrl.text.trim(),
      'father_email': _fatherEmailCtrl.text.trim(),
      'father_occupation': _fatherOccupCtrl.text.trim(),
      'mother_name': _motherNameCtrl.text.trim(),
      'mother_phone': _motherPhoneCtrl.text.trim(),
      'mother_email': _motherEmailCtrl.text.trim(),
      'address': _addressCtrl.text.trim(),
      'city': _cityCtrl.text.trim(),
      'medical_notes': _medicalCtrl.text.trim(),
      'special_needs': _specialNeedsCtrl.text.trim(),
      'referral_source': _referralSource,
    };
    final appNum = await prov.submitPublicApplication(data);
    if (!mounted) return;
    if (appNum != null) {
      setState(() {
        _applicationNumber = appNum;
        _submitted = true;
      });
    } else {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: (prov.errorKey ?? 'app.error.generic').tr(),
      );
    }
  }
}

// ── Step indicator ────────────────────────────────────────────────────────────

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.current});
  final int current;

  @override
  Widget build(BuildContext context) {
    final steps = [
      'admissions.public.step1',
      'admissions.public.step2',
      'admissions.public.step3',
      'admissions.public.step4',
    ];
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: List.generate(steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            return Expanded(
              child: Container(
                height: 2,
                color: i ~/ 2 < current
                    ? AppColors.primary
                    : Colors.grey.shade300,
              ),
            );
          }
          final idx = i ~/ 2;
          final done = idx < current;
          final active = idx == current;
          return Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.primary
                      : done
                          ? AppColors.success
                          : Colors.grey.shade200,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: done
                      ? const Icon(Icons.check,
                          color: Colors.white, size: 14)
                      : Text(
                          '${idx + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: active
                                ? Colors.white
                                : Colors.grey.shade500,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                steps[idx].tr(),
                style: TextStyle(
                    fontSize: 8,
                    color: active
                        ? AppColors.primary
                        : Colors.grey.shade500),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ── Step 1 — Applicant info ───────────────────────────────────────────────────

class _Step1 extends StatelessWidget {
  const _Step1({
    required this.firstNameCtrl,
    required this.lastNameCtrl,
    required this.gender,
    required this.onGenderChanged,
    required this.dateOfBirth,
    required this.onDobPicked,
    required this.nationalityCtrl,
    required this.applyingForClass,
    required this.openClasses,
    required this.onClassChanged,
    required this.prevSchoolCtrl,
    required this.prevAverageCtrl,
  });
  final TextEditingController firstNameCtrl;
  final TextEditingController lastNameCtrl;
  final String gender;
  final void Function(String) onGenderChanged;
  final DateTime? dateOfBirth;
  final void Function(DateTime) onDobPicked;
  final TextEditingController nationalityCtrl;
  final String? applyingForClass;
  final List<String> openClasses;
  final void Function(String?) onClassChanged;
  final TextEditingController prevSchoolCtrl;
  final TextEditingController prevAverageCtrl;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ProfTextField(
          controller: firstNameCtrl,
          label: 'app.first_name'.tr(),
        ),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(
          controller: lastNameCtrl,
          label: 'app.last_name'.tr(),
        ),
        const SizedBox(height: AppSpacing.sm),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(
                value: 'male', label: Text('app.male'.tr())),
            ButtonSegment(
                value: 'female', label: Text('app.female'.tr())),
          ],
          selected: {gender},
          onSelectionChanged: (s) => onGenderChanged(s.first),
        ),
        const SizedBox(height: AppSpacing.sm),
        InkWell(
          onTap: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: DateTime.now()
                  .subtract(const Duration(days: 365 * 6)),
              firstDate: DateTime.now()
                  .subtract(const Duration(days: 365 * 25)),
              lastDate: DateTime.now(),
            );
            if (d != null) onDobPicked(d);
          },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'app.dob'.tr(),
              border: const OutlineInputBorder(),
              suffixIcon: const Icon(Icons.calendar_today_outlined),
            ),
            child: Text(dateOfBirth != null
                ? DateFormat('dd/MM/yyyy').format(dateOfBirth!)
                : ''),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(
          controller: nationalityCtrl,
          label: 'app.nationality'.tr(),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (openClasses.isNotEmpty)
          DropdownButtonFormField<String>(
            decoration: InputDecoration(
              labelText: 'admissions.applied_for'.tr(),
              border: const OutlineInputBorder(),
            ),
            value: applyingForClass,
            items: openClasses
                .map((c) => DropdownMenuItem(
                      value: c,
                      child: Text(c),
                    ))
                .toList(),
            onChanged: onClassChanged,
          )
        else
          ProfTextField(
            controller: TextEditingController(
                text: applyingForClass ?? ''),
            label: 'admissions.applied_for'.tr(),
          ),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(
          controller: prevSchoolCtrl,
          label: 'admissions.previous_school'.tr(),
        ),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(
          controller: prevAverageCtrl,
          label: 'app.average'.tr(),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
      ],
    );
  }
}

// ── Step 2 — Parent info ──────────────────────────────────────────────────────

class _Step2 extends StatelessWidget {
  const _Step2({
    required this.fatherNameCtrl,
    required this.fatherPhoneCtrl,
    required this.fatherEmailCtrl,
    required this.fatherOccupCtrl,
    required this.motherNameCtrl,
    required this.motherPhoneCtrl,
    required this.motherEmailCtrl,
    required this.addressCtrl,
    required this.cityCtrl,
  });
  final TextEditingController fatherNameCtrl;
  final TextEditingController fatherPhoneCtrl;
  final TextEditingController fatherEmailCtrl;
  final TextEditingController fatherOccupCtrl;
  final TextEditingController motherNameCtrl;
  final TextEditingController motherPhoneCtrl;
  final TextEditingController motherEmailCtrl;
  final TextEditingController addressCtrl;
  final TextEditingController cityCtrl;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('app.father'.tr(),
            style: AppTextStyles.forLocale(
              context,
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.primary,
            )),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(
            controller: fatherNameCtrl, label: 'app.name'.tr()),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(
            controller: fatherPhoneCtrl,
            label: 'app.phone'.tr(),
            keyboardType: TextInputType.phone),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(
            controller: fatherEmailCtrl,
            label: 'app.email'.tr(),
            keyboardType: TextInputType.emailAddress),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(
            controller: fatherOccupCtrl,
            label: 'admissions.occupation'.tr()),
        const SizedBox(height: AppSpacing.md),
        Text('app.mother'.tr(),
            style: AppTextStyles.forLocale(
              context,
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.primary,
            )),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(
            controller: motherNameCtrl, label: 'app.name'.tr()),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(
            controller: motherPhoneCtrl,
            label: 'app.phone'.tr(),
            keyboardType: TextInputType.phone),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(
            controller: motherEmailCtrl,
            label: 'app.email'.tr(),
            keyboardType: TextInputType.emailAddress),
        const SizedBox(height: AppSpacing.md),
        ProfTextField(
            controller: addressCtrl,
            label: 'app.address'.tr(),
            maxLines: 2),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(controller: cityCtrl, label: 'app.city'.tr()),
      ],
    );
  }
}

// ── Step 3 — Documents ────────────────────────────────────────────────────────

class _Step3 extends StatelessWidget {
  const _Step3();

  @override
  Widget build(BuildContext context) {
    final docs = [
      ('birth_cert', Icons.article_outlined),
      ('report_card', Icons.grade_outlined),
      ('photo', Icons.photo_outlined),
    ];
    return Column(
      children: docs
          .map((d) => _DocUploadTile(type: d.$1, icon: d.$2))
          .toList(),
    );
  }
}

class _DocUploadTile extends StatefulWidget {
  const _DocUploadTile({required this.type, required this.icon});
  final String type;
  final IconData icon;

  @override
  State<_DocUploadTile> createState() => _DocUploadTileState();
}

class _DocUploadTileState extends State<_DocUploadTile> {
  bool _uploaded = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(widget.icon, color: AppColors.primary),
        title: Text('admissions.doc_type.${widget.type}'.tr()),
        trailing: _uploaded
            ? const Icon(Icons.check_circle, color: AppColors.success)
            : TextButton(
                onPressed: () => setState(() => _uploaded = true),
                child: Text('admissions.docs.upload'.tr()),
              ),
      ),
    );
  }
}

// ── Step 4 — Confirmation ─────────────────────────────────────────────────────

class _Step4 extends StatelessWidget {
  const _Step4({
    required this.medicalCtrl,
    required this.specialNeedsCtrl,
    required this.referralSource,
    required this.onReferralChanged,
    required this.summary,
  });
  final TextEditingController medicalCtrl;
  final TextEditingController specialNeedsCtrl;
  final String? referralSource;
  final void Function(String?) onReferralChanged;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final referrals = [
      ('online', 'admissions.public.referral.online'),
      ('walk-in', 'admissions.public.referral.walk_in'),
      ('referral', 'admissions.public.referral.referral'),
      ('social_media', 'admissions.public.referral.social'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(AppRadius.medium),
            border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.1)),
          ),
          child: Text(
            summary,
            style: AppTextStyles.forLocale(
              context,
              size: 13,
              weight: FontWeight.w400,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ProfTextField(
          controller: medicalCtrl,
          label: 'admissions.medical_notes'.tr(),
          maxLines: 3,
        ),
        const SizedBox(height: AppSpacing.sm),
        ProfTextField(
          controller: specialNeedsCtrl,
          label: 'admissions.special_needs'.tr(),
          maxLines: 2,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'admissions.referral_source'.tr(),
          style: AppTextStyles.forLocale(
            context,
            size: 14,
            weight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          children: referrals
              .map((r) => ChoiceChip(
                    label: Text(r.$2.tr()),
                    selected: referralSource == r.$1,
                    onSelected: (_) => onReferralChanged(r.$1),
                  ))
              .toList(),
        ),
      ],
    );
  }
}

// ── Success screen ────────────────────────────────────────────────────────────

class _SuccessScreen extends StatelessWidget {
  const _SuccessScreen({required this.applicationNumber});
  final String applicationNumber;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_outline,
                  color: AppColors.success,
                  size: 52,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'admissions.public.success.title'.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  size: 22,
                  weight: FontWeight.w900,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'admissions.public.success.app_number'.tr(),
                style: const TextStyle(
                    color: Colors.grey, fontSize: 14),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius:
                      BorderRadius.circular(AppRadius.medium),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      applicationNumber,
                      style: AppTextStyles.forLocale(
                        context,
                        size: 24,
                        weight: FontWeight.w900,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    IconButton(
                      icon: const Icon(Icons.copy_outlined,
                          color: AppColors.primary),
                      onPressed: () {
                        Clipboard.setData(
                            ClipboardData(text: applicationNumber));
                        ProfSnackbar.show(
                          context,
                          variant: ProfSnackbarVariant.success,
                          message: 'app.copied'.tr(),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'admissions.public.success.message'.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  size: 14,
                  weight: FontWeight.w400,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
