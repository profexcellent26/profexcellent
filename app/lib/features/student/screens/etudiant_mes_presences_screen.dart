import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/features/student/controllers/etudiant_v2_provider.dart';

/// Legacy V2 presences under `/etudiant/presences`.
class EtudiantMesPresencesScreen extends StatelessWidget {
  const EtudiantMesPresencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = context.watch<EtudiantV2Provider>().presences;
    if (items.isEmpty) {
      return ProfEmptyState(
        icon: Icons.calendar_view_month_outlined,
        title: 'etudiant_v2.presences.empty_title'.tr(),
        subtitle: 'etudiant_v2.presences.empty_subtitle'.tr(),
      );
    }
    final present = items.where((e) => e['statut'] == 'present').length;
    final absent = items.where((e) => e['statut'] == 'absent').length;
    final retard = items.where((e) => e['statut'] == 'retard').length;
    final rate = items.isNotEmpty ? (present * 100 / items.length) : 0.0;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ProfCard(
          child: ListTile(
            title: Text('etudiant_v2.presences.taux'.tr()),
            trailing: Text('${rate.toStringAsFixed(0)}%'),
            subtitle: Text('P:$present  A:$absent  R:$retard'),
          ),
        ),
      ],
    );
  }
}
