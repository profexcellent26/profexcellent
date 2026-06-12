import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/features/student/controllers/etudiant_v2_provider.dart';
import 'package:provider/provider.dart';

class EtudiantMesPaiementsScreen extends StatelessWidget {
  const EtudiantMesPaiementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = context.watch<EtudiantV2Provider>().paiements;
    if (items.isEmpty) {
      return ProfEmptyState(
        icon: Icons.payments_outlined,
        title: 'etudiant_v2.paiements.empty_title'.tr(),
        subtitle: 'etudiant_v2.paiements.empty_subtitle'.tr(),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemBuilder: (_, i) {
        final p = items[i];
        return ProfCard(
          child: ListTile(
            title: Text('${p['mois']}/${p['annee']} • ${p['statut']}'),
            subtitle: Text('${p['montant_du']} / ${p['montant_paye']} MAD'),
            trailing: TextButton(onPressed: () {}, child: Text('etudiant_v2.paiements.recu_pdf'.tr())),
          ),
        );
      },
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemCount: items.length,
    );
  }
}
