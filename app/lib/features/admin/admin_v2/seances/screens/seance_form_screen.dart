import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/seances_v2_repository.dart';

class SeanceFormScreen extends StatefulWidget {
  const SeanceFormScreen({super.key});

  @override
  State<SeanceFormScreen> createState() => _SeanceFormScreenState();
}

class _SeanceFormScreenState extends State<SeanceFormScreen> {
  final _repo = SeancesV2Repository();
  final _lieu = TextEditingController();
  bool _saving = false;
  DateTime _date = DateTime.now();
  TimeOfDay _debut = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _fin = const TimeOfDay(hour: 10, minute: 0);

  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('admin_v2.seances.form_title'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ProfTextField(label: 'admin_v2.seances.groupe'.tr()),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(label: 'admin_v2.seances.enseignant'.tr()),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(label: 'admin_v2.seances.matiere'.tr()),
          const SizedBox(height: AppSpacing.sm),
          ListTile(
            title: Text('admin_v2.seances.date'.tr()),
            subtitle: Text(DateFormat('yyyy-MM-dd').format(_date)),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (d != null) setState(() => _date = d);
            },
          ),
          ListTile(
            title: Text('admin_v2.seances.heure_debut'.tr()),
            subtitle: Text(_fmtTime(_debut)),
            onTap: () async {
              final t =
                  await showTimePicker(context: context, initialTime: _debut);
              if (t != null) setState(() => _debut = t);
            },
          ),
          ListTile(
            title: Text('admin_v2.seances.heure_fin'.tr()),
            subtitle: Text(_fmtTime(_fin)),
            onTap: () async {
              final t =
                  await showTimePicker(context: context, initialTime: _fin);
              if (t != null) setState(() => _fin = t);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(
            controller: _lieu,
            label: 'admin_v2.seances.lieu_ou_lien'.tr(),
          ),
          const SizedBox(height: AppSpacing.lg),
          ProfButton(
            label: _saving ? 'app.loading'.tr() : 'app.save'.tr(),
            onPressed: _saving
                ? null
                : () async {
                    setState(() => _saving = true);
                    try {
                      await _repo.create({
                        'groupe_id': 1,
                        'enseignant_id': 1,
                        'matiere_id': 1,
                        'date': DateFormat('yyyy-MM-dd').format(_date),
                        'heure_debut': _fmtTime(_debut),
                        'heure_fin': _fmtTime(_fin),
                        'type': 'groupe',
                        'lieu_ou_lien': _lieu.text.trim(),
                        'statut': 'programmee',
                        'satisfait': false,
                        'payee': false,
                        'validee': false,
                      });
                      if (context.mounted) context.go('/admin/seances');
                    } finally {
                      if (mounted) setState(() => _saving = false);
                    }
                  },
          ),
        ],
      ),
    );
  }
}
