import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_slot_model.dart';
import 'package:profexcellent/features/shared/timetable/providers/timetable_provider.dart';

class SubstitutionScreen extends StatefulWidget {
  const SubstitutionScreen({super.key});

  @override
  State<SubstitutionScreen> createState() => _SubstitutionScreenState();
}

class _SubstitutionScreenState extends State<SubstitutionScreen> {
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final p = context.read<TimetableProvider>();
    await p.loadStaffPickers();
    await p.loadSlotsForSubstitutionDate(_date);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<TimetableProvider>();

    return Scaffold(
      appBar: AppBar(title: Text('timetable.substitution.title'.tr())),
      body: Column(
        children: [
          ListTile(
            title: Text('timetable.substitution.assign'.tr()),
            subtitle: Text(_date.toIso8601String().split('T').first),
            trailing: const Icon(Icons.date_range),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime.now().subtract(const Duration(days: 7)),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (d != null) {
                setState(() => _date = d);
                await _load();
              }
            },
          ),
          Expanded(
            child: p.substitutionDaySlots.isEmpty
                ? ProfEmptyState(
                    icon: Icons.swap_horiz,
                    title: 'timetable.no_class'.tr(),
                    subtitle: 'app.empty.subtitle'.tr(),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: p.substitutionDaySlots.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, i) {
                      final s = p.substitutionDaySlots[i];
                      return ProfCard(
                        child: _SubstitutionRow(
                          slot: s,
                          date: _date,
                          staff: p.staff,
                          onAssign: (subId, reason) async {
                            await p.assignSubstitute(s.id, _date, subId,
                                reason: reason);
                            try {
                              await FirebaseMessaging.instance
                                  .subscribeToTopic('substitute_$subId');
                            } catch (_) {}
                            if (context.mounted) {
                              ProfSnackbar.show(
                                context,
                                variant: ProfSnackbarVariant.success,
                                message:
                                    'timetable.substitution.notify_sent'.tr(),
                              );
                            }
                            await _load();
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _SubstitutionRow extends StatefulWidget {
  const _SubstitutionRow({
    required this.slot,
    required this.date,
    required this.staff,
    required this.onAssign,
  });

  final TimetableSlotModel slot;
  final DateTime date;
  final List<({String id, String name})> staff;
  final Future<void> Function(String substituteId, String? reason) onAssign;

  @override
  State<_SubstitutionRow> createState() => _SubstitutionRowState();
}

class _SubstitutionRowState extends State<_SubstitutionRow> {
  String? _subId;
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.slot.subjectName ?? '',
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 15,
              weight: FontWeight.w700,
            ),
          ),
          Text(
            '${widget.slot.startTime} – ${widget.slot.endTime}',
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
              size: 13,
              weight: FontWeight.w400,
            ),
          ),
          DropdownButtonFormField<String>(
            value: _subId,
            decoration: InputDecoration(
              labelText: 'timetable.substitution.assign'.tr(),
            ),
            items: widget.staff
                .map(
                  (e) => DropdownMenuItem(value: e.id, child: Text(e.name)),
                )
                .toList(),
            onChanged: (v) => setState(() => _subId = v),
          ),
          ProfTextField(
            controller: _reason,
            label: 'timetable.substitution.reason'.tr(),
          ),
          ProfButton(
            label: 'app.save'.tr(),
            onPressed: _subId == null
                ? null
                : () => widget.onAssign(_subId!, _reason.text.trim().isEmpty
                      ? null
                      : _reason.text.trim()),
          ),
        ],
      ),
    );
  }
}
