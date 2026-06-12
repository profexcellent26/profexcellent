import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_drawer.dart';
import '../groups/services/groups_service.dart';
import 'services/homework_service.dart';

class AssignHomeworkDrawer extends StatefulWidget {
  const AssignHomeworkDrawer({super.key, this.onCreated});

  final VoidCallback? onCreated;

  @override
  State<AssignHomeworkDrawer> createState() => _AssignHomeworkDrawerState();
}

class _AssignHomeworkDrawerState extends State<AssignHomeworkDrawer> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  int? _groupId;
  DateTime? _due;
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
    _desc.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Titre requis');
      return;
    }
    if (_groupId == null) {
      setState(() => _error = 'Groupe requis');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await sl<HomeworkService>().create({
        'groupe_id': _groupId,
        'title': _title.text.trim(),
        'description': _desc.text.trim(),
        if (_due != null) 'due_date': DateFormat('yyyy-MM-dd').format(_due!),
      });
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onCreated?.call();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Devoir assigné')));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppRightDrawer(
      title: 'Assigner un devoir',
      actions: [
        OutlinedButton(onPressed: _loading ? null : () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Enregistrer'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) Text(_error!, style: const TextStyle(color: AppColors.dangerFg)),
          FormSection(
            label: 'Titre',
            child: TextField(controller: _title),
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
            label: 'Description',
            child: TextField(controller: _desc, maxLines: 3),
          ),
          FormSection(
            label: 'Date limite',
            child: InkWell(
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                  initialDate: _due ?? DateTime.now().add(const Duration(days: 7)),
                );
                if (d != null) setState(() => _due = d);
              },
              child: InputDecorator(
                decoration: const InputDecoration(),
                child: Text(_due == null ? '—' : DateFormat.yMMMd().format(_due!)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
