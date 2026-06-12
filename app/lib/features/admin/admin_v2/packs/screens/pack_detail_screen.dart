import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/pack_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/pack_v2_provider.dart';

class PackDetailScreen extends StatefulWidget {
  const PackDetailScreen({super.key, required this.id});
  final String id;

  @override
  State<PackDetailScreen> createState() => _PackDetailScreenState();
}

class _PackDetailScreenState extends State<PackDetailScreen> {
  final _repo = PackV2Repository();
  final _studentId = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PackV2Provider>().loadDetail(widget.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PackV2Provider>();
    final data = prov.detailData ?? const {};
    final pack = Map<String, dynamic>.from((data['pack'] ?? {}) as Map);
    final formations = (data['formations'] as List?) ?? const [];
    final etudiants = (data['etudiants'] as List?) ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text('admin_v2.packs.detail_title'.tr())),
      body: prov.loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                ProfCard(
                  child: ListTile(
                    title: Text('${pack['nom'] ?? ''}'),
                    subtitle: Text('${pack['categorie'] ?? ''}'),
                    trailing: Text('${pack['prix'] ?? 0} MAD'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('admin_v2.packs.formations'.tr(),
                    style: Theme.of(context).textTheme.titleMedium),
                ...formations.map((f) =>
                    ListTile(title: Text('${(f as Map)['titre'] ?? ''}'))),
                const SizedBox(height: AppSpacing.sm),
                Text('admin_v2.packs.etudiants'.tr(),
                    style: Theme.of(context).textTheme.titleMedium),
                ...etudiants.map((e) =>
                    ListTile(title: Text('${(e as Map)['nom_prenom'] ?? ''}'))),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _studentId,
                  decoration: InputDecoration(
                      labelText: 'admin_v2.packs.assign_etudiant_id'.tr()),
                ),
                const SizedBox(height: AppSpacing.sm),
                ProfButton(
                  label: 'admin_v2.packs.assign_button'.tr(),
                  onPressed: () async {
                    final id = int.tryParse(_studentId.text) ?? 0;
                    if (id <= 0) return;
                    await _repo.assign(widget.id, id);
                    if (!context.mounted) return;
                    context.read<PackV2Provider>().loadDetail(widget.id);
                  },
                ),
              ],
            ),
    );
  }
}
