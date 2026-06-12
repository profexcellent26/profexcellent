import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/dashboard/data/models/school_info_model.dart';
import 'package:profexcellent/features/shared/dashboard/data/repositories/school_info_repository.dart';

/// School profile for school admins: GET/PUT `/api/school/info`.
class SchoolInfoScreen extends StatefulWidget {
  const SchoolInfoScreen({super.key});

  @override
  State<SchoolInfoScreen> createState() => _SchoolInfoScreenState();
}

class _SchoolInfoScreenState extends State<SchoolInfoScreen> {
  final _repo = SchoolInfoRepository();
  final _nameCtrl = TextEditingController();
  final _logoCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _editing = false;
  String? _errorKey;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _logoCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _websiteCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorKey = null;
    });
    try {
      final info = await _repo.fetchSchoolInfo();
      _nameCtrl.text = info.name;
      _logoCtrl.text = info.logo ?? '';
      _addressCtrl.text = info.address ?? '';
      _phoneCtrl.text = info.phone ?? '';
      _emailCtrl.text = info.email ?? '';
      _websiteCtrl.text = info.website ?? '';
    } on SchoolInfoRepositoryException catch (e) {
      _errorKey = e.messageKey;
    } catch (_) {
      _errorKey = 'app.error.generic';
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await _repo.updateSchoolInfo(
        SchoolInfoModel(
          name: _nameCtrl.text,
          logo: _logoCtrl.text,
          address: _addressCtrl.text,
          phone: _phoneCtrl.text,
          email: _emailCtrl.text,
          website: _websiteCtrl.text,
        ),
      );
      if (!mounted) return;
      setState(() => _editing = false);
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'school_info.save_success'.tr(),
      );
    } on SchoolInfoRepositoryException catch (e) {
      if (!mounted) return;
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: e.messageKey.tr(),
      );
    } catch (_) {
      if (!mounted) return;
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: 'app.error.generic'.tr(),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('school_admin_more.school_info'.tr()),
        actions: [
          if (!_loading && _errorKey == null)
            IconButton(
              icon: Icon(_editing ? Icons.close : Icons.edit_outlined),
              tooltip: _editing
                  ? 'school_info.exit_edit'.tr()
                  : 'school_info.edit'.tr(),
              onPressed: () {
                setState(() {
                  _editing = !_editing;
                });
                if (!_editing) {
                  _load();
                }
              },
            ),
        ],
      ),
      body: _loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.profile)
          : _errorKey != null
              ? Center(
                  child: Text(
                    _errorKey!.tr(),
                    style: AppTextStyles.forLocale(
                      context,
                      color: AppColors.error,
                      size: 14,
                      weight: FontWeight.w500,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 34,
                        backgroundImage: _logoCtrl.text.trim().isNotEmpty
                            ? NetworkImage(_logoCtrl.text.trim())
                            : null,
                        child: _logoCtrl.text.trim().isEmpty
                            ? const Icon(Icons.school_outlined)
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _LabeledField(
                      labelKey: 'school_info.field_name',
                      controller: _nameCtrl,
                      readOnly: !_editing,
                    ),
                    _LabeledField(
                      labelKey: 'school_info.field_logo',
                      controller: _logoCtrl,
                      readOnly: !_editing,
                    ),
                    _LabeledField(
                      labelKey: 'school_info.field_address',
                      controller: _addressCtrl,
                      readOnly: !_editing,
                    ),
                    _LabeledField(
                      labelKey: 'school_info.field_phone',
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      readOnly: !_editing,
                    ),
                    _LabeledField(
                      labelKey: 'school_info.field_email',
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      readOnly: !_editing,
                    ),
                    _LabeledField(
                      labelKey: 'school_info.field_website',
                      controller: _websiteCtrl,
                      keyboardType: TextInputType.url,
                      readOnly: !_editing,
                    ),
                    if (_editing) ...[
                      const SizedBox(height: AppSpacing.lg),
                      ProfButton(
                        isLoading: _saving,
                        onPressed: _saving ? null : _save,
                        label: 'app.save'.tr(),
                      ),
                    ],
                  ],
                ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.labelKey,
    required this.controller,
    this.keyboardType,
    this.readOnly = false,
  });

  final String labelKey;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: labelKey.tr(),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
