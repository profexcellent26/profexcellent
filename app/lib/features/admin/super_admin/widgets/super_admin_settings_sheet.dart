import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/core/theme/admin_lms_theme.dart';

/// Paramètres rapides super-admin (remplace le bouton réglages vide).
Future<void> showSuperAdminSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Text(
              'super_admin.settings.sheet_title'.tr(),
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          ListTile(
            leading: Icon(Icons.notifications_active_outlined,
                color: AdminLmsColors.primary),
            title: Text('notification_prefs.title'.tr()),
            subtitle: Text('super_admin.settings.notif_subtitle'.tr()),
            onTap: () {
              Navigator.pop(ctx);
              context.push('/notification-preferences');
            },
          ),
          ListTile(
            leading:
                Icon(Icons.campaign_outlined, color: AdminLmsColors.primary),
            title: Text('announcements.title'.tr()),
            onTap: () {
              Navigator.pop(ctx);
              context.push('/announcements');
            },
          ),
          ListTile(
            leading: Icon(Icons.language, color: AdminLmsColors.primary),
            title: Text('super_admin.settings.language'.tr()),
            subtitle: Text(context.locale.languageCode.toUpperCase()),
            onTap: () {
              Navigator.pop(ctx);
              _showLanguagePicker(context);
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
}

void _showLanguagePicker(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('super_admin.settings.language'.tr()),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: const Text('Français'),
            onTap: () {
              context.setLocale(const Locale('fr'));
              Navigator.pop(ctx);
            },
          ),
          ListTile(
            title: const Text('English'),
            onTap: () {
              context.setLocale(const Locale('en'));
              Navigator.pop(ctx);
            },
          ),
          ListTile(
            title: const Text('العربية'),
            onTap: () {
              context.setLocale(const Locale('ar'));
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    ),
  );
}
