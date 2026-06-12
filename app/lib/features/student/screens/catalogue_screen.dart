import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/pack_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/pack_v2_provider.dart';

class CatalogueScreen extends StatefulWidget {
  const CatalogueScreen({super.key});

  @override
  State<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends State<CatalogueScreen> {
  final _repo = PackV2Repository();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PackV2Provider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PackV2Provider>();
    return Scaffold(
      appBar: AppBar(title: Text('etudiant_v2.catalogue.title'.tr())),
      body: prov.loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
          : prov.items.isEmpty
              ? ProfEmptyState(
                  icon: Icons.local_offer_outlined,
                  title: 'etudiant_v2.catalogue.empty_title'.tr(),
                  subtitle: 'etudiant_v2.catalogue.empty_subtitle'.tr(),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: prov.items.length,
                  itemBuilder: (_, i) {
                    final p = prov.items[i];
                    final featured = i == 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Container(
                        decoration: BoxDecoration(
                          color: featured ? const Color(0xFFFFF6E6) : null,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ProfCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                            ListTile(
                              title: Text('${p['nom'] ?? ''}'),
                              subtitle: Text('${p['categorie']} • ${p['prix']} MAD'),
                            ),
                            ProfButton(
                              label: 'etudiant_v2.catalogue.reserve'.tr(),
                              onPressed: () async {
                                await _repo.reserve('${p['id']}');
                              },
                            ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
