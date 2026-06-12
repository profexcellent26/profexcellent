import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/avatar_initials.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/status_badge.dart';
import '../groups/services/groups_service.dart';
import '../students/services/students_service.dart';
import 'controllers/grades_screen_controller.dart';
import 'services/grades_service.dart';

class GradesScreen extends StatelessWidget {
  const GradesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<GradesScreenController>(
      create: (_) => GradesScreenController(
        sl<GroupsService>(),
        sl<StudentsService>(),
        sl<GradesService>(),
      )..loadData(),
      child: const _GradesView(),
    );
  }
}

class _GradesView extends StatelessWidget {
  const _GradesView();

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<GradesScreenController>();
    final avg = ctrl.rows.isEmpty
        ? 0.0
        : ctrl.rows.map((g) => g.score).reduce((a, b) => a + b) / ctrl.rows.length;

    return AppShellPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenHeader(
            title: 'Grades',
            actions: [
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<int?>(
                  // ignore: deprecated_member_use
                  value: ctrl.selectedGroupId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Group'),
                  items: [
                    for (final g in ctrl.groupChoices)
                      DropdownMenuItem<int?>(
                        value: g.id,
                        child: Text(g.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: ctrl.groupChoices.isEmpty
                      ? null
                      : (v) {
                          final c = context.read<GradesScreenController>();
                          c.setGroup(v);
                        },
                ),
              ),
              FilledButton.icon(
                onPressed: ctrl.saving || ctrl.rows.isEmpty
                    ? null
                    : () async {
                        final c = context.read<GradesScreenController>();
                        await c.save();
                        if (!context.mounted) return;
                        final messenger = ScaffoldMessenger.of(context);
                        if (c.error != null) {
                          messenger.showSnackBar(SnackBar(content: Text(c.error!)));
                        } else {
                          messenger.showSnackBar(const SnackBar(content: Text('Notes enregistrées')));
                        }
                      },
                icon: ctrl.saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.save_outlined, size: 16),
                label: const Text('Save grades'),
              ),
            ],
          ),
          if (ctrl.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(ctrl.error!, style: TextStyle(color: AppColors.dangerFg, fontSize: 13)),
            ),
          const SizedBox(height: 20),
          if (ctrl.isLoading && ctrl.rows.isEmpty)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (ctrl.rows.isEmpty)
            Expanded(child: Center(child: Text('No students in this group.', style: AppTextStyles.muted(context))))
          else
            Expanded(
              child: Container(
                decoration: AppDecorations.card(),
                child: Column(
                  children: [
                    const _GradesHeader(),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.separated(
                        itemCount: ctrl.rows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) => _GradesRow(
                          grade: ctrl.rows[idx],
                          onChanged: (g) => context.read<GradesScreenController>().updateRow(idx, g),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 20),
          _AverageCard(average: avg, count: ctrl.rows.length),
        ],
      ),
    );
  }
}

class _GradesHeader extends StatelessWidget {
  const _GradesHeader();

  @override
  Widget build(BuildContext context) {
    final s = AppTextStyles.muted(context).copyWith(fontWeight: FontWeight.w500);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text('Student', style: s)),
          SizedBox(width: 110, child: Text('Grade /20', style: s)),
          Expanded(flex: 4, child: Text('Comment', style: s)),
          SizedBox(width: 90, child: Text('Status', style: s)),
        ],
      ),
    );
  }
}

class _GradesRow extends StatefulWidget {
  const _GradesRow({required this.grade, required this.onChanged});
  final GradeRow grade;
  final ValueChanged<GradeRow> onChanged;

  @override
  State<_GradesRow> createState() => _GradesRowState();
}

class _GradesRowState extends State<_GradesRow> {
  late final TextEditingController _value = TextEditingController(text: widget.grade.score.toStringAsFixed(1));
  late final TextEditingController _comment = TextEditingController(text: widget.grade.comment);

  @override
  void didUpdateWidget(covariant _GradesRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.grade.studentId != widget.grade.studentId) {
      _value.text = widget.grade.score.toStringAsFixed(1);
      _comment.text = widget.grade.comment;
    }
  }

  @override
  void dispose() {
    _value.dispose();
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.grade.score;
    final tone = v >= 14
        ? BadgeTone.success
        : v >= 10
            ? BadgeTone.warning
            : BadgeTone.danger;
    final label = v >= 14 ? 'Pass' : v >= 10 ? 'Average' : 'At risk';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Row(
              children: [
                AvatarInitials(name: widget.grade.name, tintKey: widget.grade.name),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(widget.grade.name, style: AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 110,
            child: TextField(
              controller: _value,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              decoration: const InputDecoration(suffixText: '/20'),
              onChanged: (text) {
                final parsed = double.tryParse(text.replaceAll(',', '.'));
                if (parsed != null) {
                  widget.grade.score = parsed.clamp(0, 20);
                  widget.onChanged(widget.grade);
                  setState(() {});
                }
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 4,
            child: TextField(
              controller: _comment,
              decoration: const InputDecoration(hintText: 'Optional comment'),
              onChanged: (text) {
                widget.grade.comment = text;
                widget.onChanged(widget.grade);
              },
            ),
          ),
          SizedBox(
            width: 90,
            child: Align(alignment: Alignment.centerRight, child: StatusBadge(label: label, tone: tone)),
          ),
        ],
      ),
    );
  }
}

class _AverageCard extends StatelessWidget {
  const _AverageCard({required this.average, required this.count});
  final double average;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.card(),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.bar_chart, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Class average', style: AppTextStyles.small(context)),
                const SizedBox(height: 2),
                Text('$count students', style: AppTextStyles.muted(context)),
              ],
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(average.toStringAsFixed(2), style: AppTextStyles.stat(context)),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('/20', style: AppTextStyles.body(context).copyWith(color: AppColors.textSecondary)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
