import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/pack_v2_provider.dart';

class MesPacksScreen extends StatefulWidget {
  const MesPacksScreen({super.key});

  @override
  State<MesPacksScreen> createState() => _MesPacksScreenState();
}

class _MesPacksScreenState extends State<MesPacksScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PackV2Provider>().loadMine();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PackV2Provider>();
    return Scaffold(
      appBar: AppBar(title: Text('etudiant_v2.packs.title'.tr())),
      body: prov.loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
          : prov.items.isEmpty
              ? ProfEmptyState(
                  icon: Icons.workspace_premium_outlined,
                  title: 'etudiant_v2.packs.empty_title'.tr(),
                  subtitle: 'etudiant_v2.packs.empty_subtitle'.tr(),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: prov.items.length,
                  itemBuilder: (_, i) {
                    final p = prov.items[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: ProfCard(
                        child: ListTile(
                          title: Text('${p['nom'] ?? ''}'),
                          subtitle: Text('${p['formations_count'] ?? 0} ${'etudiant_v2.packs.formations'.tr()}'),
                          trailing: const Icon(Icons.play_circle_outline),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
