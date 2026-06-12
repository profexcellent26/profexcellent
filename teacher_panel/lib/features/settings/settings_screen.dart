import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_shell.dart';
import '../auth/auth_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShellPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Settings', style: AppTextStyles.hero(context)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: AppDecorations.card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Account', style: AppTextStyles.sectionTitle(context)),
                const SizedBox(height: 12),
                Text(
                  'Clear locally stored tokens and profile cache (same as signing out on this device).',
                  style: AppTextStyles.small(context),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () async {
                    await StorageService.clearAll();
                    if (!context.mounted) return;
                    await context.read<AuthController>().onUnauthorized();
                    if (context.mounted) context.go('/login');
                  },
                  child: const Text('Clear stored session'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
