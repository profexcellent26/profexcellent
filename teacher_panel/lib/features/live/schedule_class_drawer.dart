import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_drawer.dart';
import '../groups/services/groups_service.dart';
import 'services/live_service.dart';

class ScheduleClassDrawer extends StatefulWidget {
  const ScheduleClassDrawer({super.key, this.onCreated});

  final VoidCallback? onCreated;

  @override
  State<ScheduleClassDrawer> createState() => _ScheduleClassDrawerState();
}

class _ScheduleClassDrawerState extends State<ScheduleClassDrawer> {
  final _title = TextEditingController();
  int? _groupId;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  int _durationMin = 60;
  bool _notify = true;
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _groups = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final raw = await sl<GroupsService>().list();
      final g = raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(growable: false);
      if (mounted) setState(() => _groups = g);
    } catch (_) {}
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Titre requis');
      return;
    }
    if (_groupId == null) {
      setState(() => _error = 'Choisissez un groupe');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final dt = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
    try {
      await sl<LiveService>().schedule(
        title: _title.text.trim(),
        groupId: _groupId!,
        startsAt: dt,
        durationMinutes: _durationMin,
        notify: _notify,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onCreated?.call();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Séance planifiée')));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppRightDrawer(
      title: 'Planifier un cours',
      subtitle: 'Session en direct',
      actions: [
        OutlinedButton(onPressed: _loading ? null : () => Navigator.of(context).maybePop(), child: const Text('Annuler')),
        FilledButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Planifier'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) Text(_error!, style: const TextStyle(color: AppColors.dangerFg)),
          FormSection(
            label: 'Titre',
            child: TextField(controller: _title, decoration: const InputDecoration(hintText: 'Titre')),
          ),
          FormSection(
            label: 'Groupe',
            child: DropdownButtonFormField<int>(
              // ignore: deprecated_member_use
              value: _groupId,
              hint: const Text('Sélectionner'),
              items: [
                for (final g in _groups)
                  DropdownMenuItem(
                    value: (g['id'] as num?)?.toInt(),
                    child: Text('${g['nom'] ?? ''}', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _groupId = v),
            ),
          ),
          FormSection(
            label: 'Date',
            child: InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  firstDate: DateTime.now().subtract(const Duration(days: 1)),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                  initialDate: _date,
                );
                if (picked != null) setState(() => _date = picked);
              },
              child: _PickerBox(icon: Icons.calendar_today_outlined, label: DateFormat.yMMMMd().format(_date)),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: FormSection(
                  label: 'Heure',
                  child: InkWell(
                    onTap: () async {
                      final picked = await showTimePicker(context: context, initialTime: _time);
                      if (picked != null) setState(() => _time = picked);
                    },
                    child: _PickerBox(icon: Icons.schedule, label: _time.format(context)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FormSection(
                  label: 'Durée (min)',
                  child: DropdownButtonFormField<int>(
                    // ignore: deprecated_member_use
                    value: _durationMin,
                    items: const [
                      DropdownMenuItem(value: 30, child: Text('30')),
                      DropdownMenuItem(value: 60, child: Text('60')),
                      DropdownMenuItem(value: 90, child: Text('90')),
                      DropdownMenuItem(value: 120, child: Text('120')),
                    ],
                    onChanged: (v) => setState(() => _durationMin = v ?? 60),
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Switch(value: _notify, onChanged: (v) => setState(() => _notify = v)),
              const SizedBox(width: 8),
              const Expanded(child: Text('Notifier élèves et parents')),
            ],
          ),
        ],
      ),
    );
  }
}

class _PickerBox extends StatelessWidget {
  const _PickerBox({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: AppDecorations.controlRadius,
        color: AppColors.surface,
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: AppTextStyles.body(context))),
        ],
      ),
    );
  }
}
