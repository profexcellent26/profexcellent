import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/providers/theme_provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/subscriptions/screens/subscription_screen.dart';

/// Settings hub for school admin (replaces placeholder "More" tab).
class SchoolAdminMoreScreen extends StatelessWidget {
  const SchoolAdminMoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(
        title: Text('school_admin_more.title'.tr()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    child: Text(
                      user?.name.isNotEmpty == true
                          ? user!.name[0].toUpperCase()
                          : '?',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? '—',
                          style: AppTextStyles.forLocale(
                            context,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 18,
                            weight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          user?.email ?? '',
                          style: AppTextStyles.forLocale(
                            context,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.65),
                            size: 13,
                            weight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'school_admin_more.section_school'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 15,
              weight: FontWeight.w700,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.school_outlined),
            title: Text('school_admin_more.school_info'.tr()),
            subtitle: Text('school_admin_more.school_info_sub'.tr()),
            onTap: () => context.push('/school-admin/school-info'),
          ),
          const Divider(),
          Text(
            'SmartClass',
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 15,
              weight: FontWeight.w700,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.cast_for_education_outlined,
                color: AppColors.primary),
            title: const Text('Salle de classe numérique'),
            subtitle: const Text('Leçons, annotations PDF, gamification'),
            onTap: () => context.push('/school-admin/classroom'),
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined,
                color: AppColors.error),
            title: const Text('Exporter des rapports PDF'),
            subtitle: const Text('Bulletins élèves et rapports de classe'),
            onTap: () => context.push('/school-admin/reports-export'),
          ),
          ListTile(
            leading: const Icon(Icons.groups_outlined),
            title: Text('school_admin_more.users'.tr()),
            subtitle: Text('school_admin_more.users_sub'.tr()),
            onTap: () => context.push('/school-admin/teachers'),
          ),
          const Divider(),
          Text(
            'school_admin_more.section_app'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 15,
              weight: FontWeight.w700,
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: Text('school_admin_more.theme'.tr()),
            subtitle: Text('school_admin_more.theme_sub'.tr()),
            value: theme.isLightMode,
            onChanged: (v) => theme.setTheme(!v),
          ),
          ListTile(
            leading: const Icon(Icons.language_outlined),
            title: Text('school_admin_more.language'.tr()),
            subtitle: Text(context.locale.languageCode.toUpperCase()),
            onTap: () {
              final next = context.supportedLocales.firstWhere(
                (l) => l.languageCode != context.locale.languageCode,
                orElse: () => const Locale('fr'),
              );
              context.setLocale(next);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.workspace_premium_outlined),
            title: Text('school_admin_more.subscription'.tr()),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SubscriptionScreen(),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text('auth.logout'.tr()),
            onTap: () async {
              await auth.logout();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
    );
  }
}
