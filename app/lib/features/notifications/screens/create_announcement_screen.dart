import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_chip.dart';
import 'package:profexcellent/core/widgets/prof_dialog.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/notifications/providers/notification_provider.dart';

class CreateAnnouncementScreen extends StatefulWidget {
  const CreateAnnouncementScreen({super.key});

  @override
  State<CreateAnnouncementScreen> createState() =>
      _CreateAnnouncementScreenState();
}

class _CreateAnnouncementScreenState
    extends State<CreateAnnouncementScreen> {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  final _imageCtrl = TextEditingController();

  String _targetType = 'all';
  String? _targetValue;
  String _priority = 'normal';
  DateTime? _expiresAt;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _imageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<NotificationProvider>();
    final saving =
        prov.state == NotificationUiState.loading;

    return Scaffold(
      appBar: AppBar(
          title: Text('announcements.create'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ProfTextField(
            controller: _titleCtrl,
            label: 'app.title'.tr(),
          ),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(
            controller: _bodyCtrl,
            label: 'announcements.body'.tr(),
            maxLines: 5,
          ),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(
            controller: _imageCtrl,
            label: 'announcements.image_url'.tr(),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'announcements.target'.tr(),
            style: AppTextStyles.forLocale(
              context,
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              ...[
                ('all', 'announcements.target.all'.tr()),
                ('role', 'announcements.target.role'.tr()),
                ('class', 'announcements.target.class'.tr()),
              ].map((t) => Padding(
                    padding:
                        const EdgeInsets.only(right: AppSpacing.xs),
                    child: ProfChip(
                      label: t.$2,
                      variant: ProfChipVariant.filter,
                      selected: _targetType == t.$1,
                      onSelected: (_) =>
                          setState(() => _targetType = t.$1),
                    ),
                  )),
            ],
          ),
          if (_targetType != 'all') ...[
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
              label: _targetType == 'role'
                  ? 'announcements.target_role_value'.tr()
                  : 'announcements.target_class_value'.tr(),
              onChanged: (v) => _targetValue = v,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            'announcements.priority.title'.tr(),
            style: AppTextStyles.forLocale(
              context,
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'normal',
                label:
                    Text('announcements.priority.normal'.tr()),
              ),
              ButtonSegment(
                value: 'high',
                label: Text('announcements.priority.high'.tr()),
              ),
              ButtonSegment(
                value: 'urgent',
                label:
                    Text('announcements.priority.urgent'.tr()),
                icon: const Icon(Icons.warning_outlined),
              ),
            ],
            selected: {_priority},
            onSelectionChanged: (s) =>
                setState(() => _priority = s.first),
          ),
          const SizedBox(height: AppSpacing.md),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('announcements.expires_at'.tr()),
            subtitle: _expiresAt != null
                ? Text(DateFormat('dd/MM/yyyy')
                    .format(_expiresAt!))
                : Text('app.optional'.tr(),
                    style: const TextStyle(
                        color: Colors.grey, fontSize: 12)),
            trailing: const Icon(Icons.calendar_today_outlined),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: DateTime.now()
                    .add(const Duration(days: 7)),
                firstDate: DateTime.now(),
                lastDate: DateTime.now()
                    .add(const Duration(days: 365)),
              );
              if (d != null) {
                setState(() => _expiresAt = d);
              }
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: saving
                      ? null
                      : () => _save(prov, publish: false),
                  child: Text('announcements.draft'.tr()),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: saving
                      ? null
                      : () => _confirmPublish(prov),
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Text('announcements.publish'.tr()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save(NotificationProvider prov,
      {bool publish = false}) async {
    if (_titleCtrl.text.trim().isEmpty ||
        _bodyCtrl.text.trim().isEmpty) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: 'app.required_fields'.tr(),
      );
      return;
    }
    final data = {
      'title': _titleCtrl.text.trim(),
      'body': _bodyCtrl.text.trim(),
      if (_imageCtrl.text.trim().isNotEmpty)
        'image_url': _imageCtrl.text.trim(),
      'target_type': _targetType,
      if (_targetValue != null && _targetValue!.isNotEmpty)
        'target_value': _targetValue,
      'priority': _priority,
      if (_expiresAt != null)
        'expires_at': _expiresAt!.toIso8601String(),
    };
    await prov.createAnnouncement(data);
    if (!mounted) return;
    if (prov.state == NotificationUiState.error) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: (prov.errorKey ?? 'app.error.generic').tr(),
      );
      return;
    }
    final ann = prov.announcements.first;
    if (publish) {
      await prov.publishAnnouncement(ann.id);
    }
    if (!mounted) return;
    ProfSnackbar.show(
      context,
      variant: ProfSnackbarVariant.success,
      message: publish
          ? 'announcements.publish'.tr()
          : 'announcements.draft'.tr(),
    );
    context.pop();
  }

  void _confirmPublish(NotificationProvider prov) {
    ProfDialog.show(
      context,
      variant: ProfDialogVariant.confirm,
      title: 'announcements.publish'.tr(),
      message: 'announcements.publish.confirm'.tr(),
      confirmLabel: 'announcements.publish'.tr(),
      onConfirm: () {
        Navigator.of(context).pop();
        _save(prov, publish: true);
      },
    );
  }
}
