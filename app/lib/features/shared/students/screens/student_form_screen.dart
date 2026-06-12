import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

class StudentFormScreen extends StatefulWidget {
  const StudentFormScreen({super.key, this.studentId});

  final String? studentId;

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _DocLine {
  _DocLine({required this.path, required this.type});
  String path;
  String type;
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _address = TextEditingController();
  final _medical = TextEditingController();
  final _father = TextEditingController();
  final _mother = TextEditingController();
  final _phone1 = TextEditingController();
  final _phone2 = TextEditingController();
  final _email = TextEditingController();
  final _occupation = TextEditingController();
  final _year = TextEditingController();

  String _gender = 'male';
  DateTime? _dob;
  String? _classId;
  String? _photoPath;
  final List<_DocLine> _docs = [];

  bool get _edit => widget.studentId != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<StudentProvider>().loadClasses();
      if (_edit && widget.studentId != null) {
        await context.read<StudentProvider>().loadStudentById(widget.studentId!);
        final p = context.read<StudentProvider>();
        final s = p.detail;
        final par = p.detailParent;
        if (s != null && mounted) {
          _first.text = s.firstName;
          _last.text = s.lastName;
          _gender = s.gender;
          _dob = s.dateOfBirth;
          _address.text = s.address ?? '';
          _medical.text = s.medicalNotes ?? '';
          _classId = s.classId;
          _year.text = '';
          if (par != null) {
            _father.text = par.fatherName ?? '';
            _mother.text = par.motherName ?? '';
            _phone1.text = par.phonePrimary ?? '';
            _phone2.text = par.phoneSecondary ?? '';
            _email.text = par.email ?? '';
            _occupation.text = par.occupation ?? '';
          }
          setState(() {});
        }
      }
    });
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _address.dispose();
    _medical.dispose();
    _father.dispose();
    _mother.dispose();
    _phone1.dispose();
    _phone2.dispose();
    _email.dispose();
    _occupation.dispose();
    _year.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource src) async {
    final x = await ImagePicker().pickImage(source: src);
    if (x != null) setState(() => _photoPath = x.path);
  }

  Future<void> _addDocs() async {
    final r = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (r == null) return;
    for (final f in r.files) {
      final p = f.path;
      if (p != null) {
        setState(() => _docs.add(_DocLine(path: p, type: 'other')));
      }
    }
  }

  Map<String, dynamic> _body() {
    return {
      'student': {
        'first_name': _first.text.trim(),
        'last_name': _last.text.trim(),
        'gender': _gender,
        'date_of_birth': _dob?.toIso8601String().split('T').first,
        'address': _address.text.trim(),
        'medical_notes': _medical.text.trim(),
        'class_id': _classId,
        'status': 'active',
        if (_photoPath != null) 'photo_url': _photoPath,
      },
      'parent': {
        'father_name': _father.text.trim(),
        'mother_name': _mother.text.trim(),
        'phone_primary': _phone1.text.trim(),
        'phone_secondary': _phone2.text.trim(),
        'email': _email.text.trim(),
        'occupation': _occupation.text.trim(),
      },
      if (_year.text.trim().isNotEmpty) 'academic_year': _year.text.trim(),
    };
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_classId == null || _classId!.isEmpty) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.warning,
        message: 'students.form.class_label'.tr(),
      );
      return;
    }
    final prov = context.read<StudentProvider>();
    if (_edit && widget.studentId != null) {
      await prov.updateStudent(widget.studentId!, _body());
      if (_docs.isNotEmpty) {
        for (final d in _docs) {
          try {
            await prov.uploadDocument(widget.studentId!, d.path, d.type);
          } catch (_) {}
        }
      }
    } else {
      final id = await prov.createStudent(_body());
      if (id != null && _docs.isNotEmpty) {
        for (final d in _docs) {
          try {
            await prov.uploadDocument(id, d.path, d.type);
          } catch (_) {}
        }
      }
    }
    if (!mounted) return;
    if (prov.state == StudentUiState.error) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: (prov.errorKey ?? 'app.error.generic').tr(),
      );
      return;
    }
    ProfSnackbar.show(
      context,
      variant: ProfSnackbarVariant.success,
      message: _edit
          ? 'students.update.success'.tr()
          : 'students.create.success'.tr(),
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<StudentProvider>();
    final classes = prov.classes;

    final initialLoad =
        _edit && prov.state == StudentUiState.loading && prov.detail == null;

    return Scaffold(
      appBar: AppBar(title: Text('students.add_new'.tr())),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ProfButton(
            label: 'students.form.save'.tr(),
            fullWidth: true,
            isLoading: prov.state == StudentUiState.loading && !initialLoad,
            onPressed:
                prov.state == StudentUiState.loading && !initialLoad ? null : _submit,
          ),
        ),
      ),
      body: Stack(
        children: [
          Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            ProfCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('students.form.section.photo'.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 16,
                        weight: FontWeight.w700,
                      )),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundImage: _photoPath != null
                            ? FileImage(File(_photoPath!))
                            : null,
                        child: _photoPath == null
                            ? const Icon(Icons.person, size: 40)
                            : null,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      ProfButton(
                        label: 'app.add'.tr(),
                        variant: ProfButtonVariant.outlined,
                        onPressed: () async {
                          await showModalBottomSheet<void>(
                            context: context,
                            builder: (ctx) => SafeArea(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ListTile(
                                    leading: const Icon(Icons.camera_alt),
                                    title: Text('app.camera'.tr()),
                                    onTap: () {
                                      Navigator.pop(ctx);
                                      _pickPhoto(ImageSource.camera);
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.photo_library),
                                    title: Text('app.gallery'.tr()),
                                    onTap: () {
                                      Navigator.pop(ctx);
                                      _pickPhoto(ImageSource.gallery);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ProfCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('students.form.section.personal'.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 16,
                        weight: FontWeight.w700,
                      )),
                  const SizedBox(height: AppSpacing.md),
                  ProfTextField(
                    controller: _first,
                    label: 'students.form.first_name'.tr(),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'app.error.generic'.tr() : null,
                  ),
                  ProfTextField(
                    controller: _last,
                    label: 'students.form.last_name'.tr(),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'app.error.generic'.tr() : null,
                  ),
                  RadioListTile<String>(
                    title: Text('students.form.gender_male'.tr()),
                    value: 'male',
                    groupValue: _gender,
                    onChanged: (v) => setState(() => _gender = v ?? 'male'),
                  ),
                  RadioListTile<String>(
                    title: Text('students.form.gender_female'.tr()),
                    value: 'female',
                    groupValue: _gender,
                    onChanged: (v) => setState(() => _gender = v ?? 'female'),
                  ),
                  ListTile(
                    title: Text('students.form.dob'.tr()),
                    subtitle: Text(
                      _dob == null
                          ? 'app.add'.tr()
                          : _dob!.toIso8601String().split('T').first,
                    ),
                    trailing: const Icon(Icons.date_range),
                    onTap: () async {
                      final now = DateTime.now();
                      final d = await showDatePicker(
                        context: context,
                        initialDate: _dob ?? DateTime(now.year - 10),
                        firstDate: DateTime(1990),
                        lastDate: now,
                      );
                      if (d != null) setState(() => _dob = d);
                    },
                  ),
                  ProfTextField(
                    controller: _address,
                    label: 'students.form.address'.tr(),
                    variant: ProfTextFieldVariant.multiline,
                    maxLines: 3,
                  ),
                  ProfTextField(
                    controller: _medical,
                    label: 'students.form.medical_notes'.tr(),
                    variant: ProfTextFieldVariant.multiline,
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ProfCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('students.form.section.parent'.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 16,
                        weight: FontWeight.w700,
                      )),
                  const SizedBox(height: AppSpacing.md),
                  ProfTextField(
                    controller: _father,
                    label: 'students.form.father_name'.tr(),
                  ),
                  ProfTextField(
                    controller: _mother,
                    label: 'students.form.mother_name'.tr(),
                  ),
                  ProfTextField(
                    controller: _phone1,
                    label: 'students.form.phone_primary'.tr(),
                    keyboardType: TextInputType.phone,
                  ),
                  ProfTextField(
                    controller: _phone2,
                    label: 'students.form.phone_secondary'.tr(),
                    keyboardType: TextInputType.phone,
                  ),
                  ProfTextField(
                    controller: _email,
                    label: 'students.form.parent_email'.tr(),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  ProfTextField(
                    controller: _occupation,
                    label: 'students.form.occupation'.tr(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ProfCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('students.form.section.class'.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 16,
                        weight: FontWeight.w700,
                      )),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    value: _classId ?? '',
                    decoration: InputDecoration(
                      labelText: 'students.form.class_label'.tr(),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text('classes.empty'.tr()),
                      ),
                      ...classes.map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.displayName),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _classId = v),
                  ),
                  ProfTextField(
                    controller: _year,
                    label: 'students.form.academic_year'.tr(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ProfCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('students.form.section.documents'.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 16,
                        weight: FontWeight.w700,
                      )),
                  const SizedBox(height: AppSpacing.md),
                  ProfButton(
                    label: 'students.import_file'.tr(),
                    variant: ProfButtonVariant.outlined,
                    onPressed: _addDocs,
                  ),
                  ..._docs.asMap().entries.map((e) {
                    final i = e.key;
                    final d = e.value;
                    return ListTile(
                      title: Text(d.path.split(Platform.pathSeparator).last),
                      trailing: DropdownButton<String>(
                        value: d.type,
                        items: [
                          DropdownMenuItem(
                            value: 'birth_cert',
                            child: Text('students.document.birth_cert'.tr()),
                          ),
                          DropdownMenuItem(
                            value: 'id',
                            child: Text('students.document.id'.tr()),
                          ),
                          DropdownMenuItem(
                            value: 'photo',
                            child: Text('students.document.photo'.tr()),
                          ),
                          DropdownMenuItem(
                            value: 'other',
                            child: Text('students.document.other'.tr()),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _docs[i].type = v);
                          }
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxxl),
          ],
        ),
          ),
          if (initialLoad)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x66000000),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
