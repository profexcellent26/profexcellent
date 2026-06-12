import 'package:flutter/material.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_drawer.dart';
import '../groups/services/groups_service.dart';
import 'services/lessons_service.dart';

class AddLessonDrawer extends StatefulWidget {
  const AddLessonDrawer({super.key, this.onCreated});

  final VoidCallback? onCreated;

  @override
  State<AddLessonDrawer> createState() => _AddLessonDrawerState();
}

class _AddLessonDrawerState extends State<AddLessonDrawer> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  int? _groupId;
  bool _notify = true;
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _groups = const [];

  @override
  void initState() {
    super.initState();
    _loadGroups();
  }

  Future<void> _loadGroups() async {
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

  Future<void> _publish() async {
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
    try {
      await sl<LessonsService>().create(
        title: _title.text.trim(),
        description: _desc.text.trim(),
        groupId: _groupId,
        notify: _notify,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onCreated?.call();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Leçon publiée')));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppRightDrawer(
      width: 440,
      title: 'Nouvelle leçon',
      subtitle: 'Publier pour un groupe',
      actions: [
        OutlinedButton(onPressed: _loading ? null : () => Navigator.of(context).maybePop(), child: const Text('Annuler')),
        FilledButton(
          onPressed: _loading ? null : _publish,
          child: _loading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Publier'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) Text(_error!, style: const TextStyle(color: AppColors.dangerFg, fontSize: 13)),
          FormSection(
            label: 'Titre',
            child: TextField(controller: _title, decoration: const InputDecoration(hintText: 'Titre de la leçon')),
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
            child: TextField(controller: _desc, maxLines: 4, decoration: const InputDecoration(hintText: 'Résumé / consignes')),
          ),
          Row(
            children: [
              Switch(value: _notify, onChanged: (v) => setState(() => _notify = v)),
              const SizedBox(width: 8),
              const Expanded(child: Text('Notifier les élèves')),
            ],
          ),
        ],
      ),
    );
  }
}
