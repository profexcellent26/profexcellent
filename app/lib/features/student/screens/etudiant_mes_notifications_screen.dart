import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/features/student/controllers/etudiant_v2_provider.dart';

/// Legacy notifications list for `/etudiant/notifications`.
class EtudiantMesNotificationsScreen extends StatelessWidget {
  const EtudiantMesNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = context.watch<EtudiantV2Provider>().notifications;
    if (items.isEmpty) {
      return ProfEmptyState(
        icon: Icons.notifications_none_outlined,
        title: 'etudiant_v2.notifications.empty_title'.tr(),
        subtitle: 'etudiant_v2.notifications.empty_subtitle'.tr(),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemBuilder: (_, i) {
        final n = items[i];
        return ProfCard(
          child: ListTile(
            title: Text('${n['titre']}'),
            subtitle: Text('${n['corps']}'),
            trailing: Text(n['lu'] == 1 ? '✓' : '•'),
          ),
        );
      },
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemCount: items.length,
    );
  }
}
