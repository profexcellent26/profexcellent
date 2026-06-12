import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_empty_state.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/rappel_v2_provider.dart';

class RappelsHistoriqueScreen extends StatefulWidget {
  const RappelsHistoriqueScreen({super.key});

  @override
  State<RappelsHistoriqueScreen> createState() =>
      _RappelsHistoriqueScreenState();
}

class _RappelsHistoriqueScreenState extends State<RappelsHistoriqueScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<RappelV2Provider>().loadHistorique();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RappelV2Provider>();
    return Scaffold(
      appBar: AppBar(title: Text('rappels.historique'.tr())),
      body: p.loading
          ? const Center(child: CircularProgressIndicator())
          : p.historique.isEmpty
              ? AdminEmptyState(
                  icon: Icons.history_outlined,
                  title: 'rappels.historique'.tr(),
                  subtitle: 'app.empty.subtitle'.tr(),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: p.historique.length,
                  itemBuilder: (_, i) {
                    final it = p.historique[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: ProfCard(
                        child: ListTile(
                          title: Text('${it['type']}'),
                          subtitle: Text('${it['created_at']}'),
                          trailing: Text(
                              '${it['envoyes_count']}/${it['destinataires_count']}'),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
