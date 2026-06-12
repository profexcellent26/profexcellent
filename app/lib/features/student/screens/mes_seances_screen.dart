import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/features/student/controllers/etudiant_v2_provider.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_slot_model.dart';
import 'package:profexcellent/features/shared/timetable/widgets/weekly_timetable_grid.dart';

class EtudiantMesSeancesScreen extends StatelessWidget {
  const EtudiantMesSeancesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<EtudiantV2Provider>();
    final slots = p.seances.map<TimetableSlotModel>((e) {
      final d = DateTime.tryParse('${e['date']}') ?? DateTime.now();
      return TimetableSlotModel(
        id: '${e['id']}',
        schoolId: '${e['school_id'] ?? ''}',
        classId: '${e['groupe_id']}',
        subjectId: '${e['matiere_id'] ?? ''}',
        dayOfWeek: d.weekday,
        startTime: '${e['heure_debut']}',
        endTime: '${e['heure_fin']}',
        academicYear: '${e['academic_year'] ?? ''}',
        subjectName: '${e['matiere_nom'] ?? ''}',
        teacherName: '${e['enseignant_nom'] ?? ''}',
        roomName: '${e['lieu_ou_lien'] ?? ''}',
        colorHex: '#7C3AED',
        hasSubstitution: false,
      );
    }).toList();
    if (slots.isEmpty) {
      return ProfEmptyState(
        icon: Icons.event_busy_outlined,
        title: 'etudiant_v2.seances.empty_title'.tr(),
        subtitle: 'etudiant_v2.seances.empty_subtitle'.tr(),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: WeeklyTimetableGrid(
        slots: slots,
        weekOffset: 0,
        todayColumnIndex: DateTime.now().weekday,
        onSlotTap: (_) {},
      ),
    );
  }
}
