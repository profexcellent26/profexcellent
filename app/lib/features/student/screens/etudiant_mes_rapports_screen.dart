import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/features/student/controllers/etudiant_v2_provider.dart';

/// Legacy V2 “rapports” list under `/etudiant/rapports`.
class EtudiantMesRapportsScreen extends StatelessWidget {
  const EtudiantMesRapportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = context.watch<EtudiantV2Provider>().rapports;
    if (items.isEmpty) {
      return ProfEmptyState(
        icon: Icons.description_outlined,
        title: 'etudiant_v2.rapports.empty_title'.tr(),
        subtitle: 'etudiant_v2.rapports.empty_subtitle'.tr(),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemBuilder: (_, i) {
        final r = items[i];
        return ProfCard(
          child: ListTile(
            title: Text('${r['periode']}'),
            subtitle: Text('${r['enseignant_nom']}'),
            trailing: TextButton(onPressed: () {}, child: Text('etudiant_v2.rapports.pdf'.tr())),
          ),
        );
      },
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemCount: items.length,
    );
  }
}
