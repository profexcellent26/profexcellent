import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:profexcellent/features/admin/admin_v2/paiements/screens/paiements_list_screen.dart';

class ProfPaiementsScreen extends StatelessWidget {
  const ProfPaiementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: const PaiementsListScreen()),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text('prof_v2.paiements.read_only'.tr()),
        ),
      ],
    );
  }
}
