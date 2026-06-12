import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:profexcellent_teacher/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/auth/auth_controller.dart';
import '../constants/app_colors.dart';
import '../state/locale_prefs_controller.dart';
import '../state/teacher_profile_controller.dart';
import '../theme/app_theme.dart';
import '../utils/fullscreen_toggle.dart';
import 'teacher_avatar.dart';

class TopBar extends StatefulWidget implements PreferredSizeWidget {
  const TopBar({
    super.key,
    required this.title,
    required this.onMenuPressed,
    this.unreadNotifications = 0,
  });

  final String title;
  final VoidCallback onMenuPressed;
  final int unreadNotifications;

  static const double height = 56;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  State<TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<TopBar> {
  bool _fs = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final auth = context.watch<AuthController>();
    final profile = context.watch<TeacherProfileController>();
    final locCtrl = context.watch<LocalePrefsController>();
    final name = _resolveDisplayName(auth, profile);

    return Container(
      height: TopBar.height,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          IconButton(
            tooltip: l.menu_tooltip,
            icon: const Icon(Icons.menu),
            onPressed: widget.onMenuPressed,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(widget.title, style: AppTextStyles.pageTitle(context), overflow: TextOverflow.ellipsis),
          ),
          SizedBox(
            width: 280,
            height: 36,
            child: TextField(
              decoration: InputDecoration(
                hintText: l.search_hint,
                prefixIcon: const Icon(Icons.search, size: 16, color: AppColors.textMuted),
                prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                fillColor: AppColors.background,
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppDecorations.controlRadius,
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                border: OutlineInputBorder(
                  borderRadius: AppDecorations.controlRadius,
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          PopupMenuButton<Locale>(
            tooltip: 'Language',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_flag(locCtrl.locale), style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 6),
                  Text(locCtrl.labelFor(locCtrl.locale), style: AppTextStyles.small(context)),
                  const Icon(Icons.arrow_drop_down, size: 18, color: AppColors.textSecondary),
                ],
              ),
            ),
            onSelected: (locale) => locCtrl.setLocale(locale),
            itemBuilder: (ctx) => const [
              PopupMenuItem(value: Locale('fr'), child: Text('Français')),
              PopupMenuItem(value: Locale('en'), child: Text('English')),
              PopupMenuItem(value: Locale('ar'), child: Text('العربية')),
            ],
          ),
          if (kIsWeb) ...[
            IconButton(
              tooltip: _fs ? l.exit_fullscreen_tooltip : l.fullscreen_tooltip,
              icon: Icon(_fs ? Icons.fullscreen_exit : Icons.fullscreen),
              onPressed: () {
                if (_fs) {
                  exitBrowserFullscreen();
                } else {
                  requestBrowserFullscreen();
                }
                setState(() => _fs = !_fs);
              },
            ),
          ],
          _NotificationButton(unreadCount: widget.unreadNotifications),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TeacherAvatar(name: name, photoUrl: profile.photoUrl, size: 32, tintKey: name),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(name, overflow: TextOverflow.ellipsis, style: AppTextStyles.small(context)),
                  ),
                  const Icon(Icons.arrow_drop_down, size: 18, color: AppColors.textSecondary),
                ],
              ),
            ),
            onSelected: (v) async {
              if (v == 'profile') {
                if (context.mounted) context.go('/profile');
              } else if (v == 'security') {
                if (context.mounted) context.go('/profile/security');
              } else if (v == 'logout') {
                context.read<TeacherProfileController>().clear();
                await context.read<AuthController>().logout();
                if (context.mounted) context.go('/login');
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(value: 'profile', child: Text(l.user_profile)),
              PopupMenuItem(value: 'security', child: Text(l.security)),
              PopupMenuItem(value: 'logout', child: Text(l.logout)),
            ],
          ),
        ],
      ),
    );
  }

  static String _resolveDisplayName(AuthController auth, TeacherProfileController profile) {
    final fromProfile = profile.displayName?.trim();
    if (fromProfile != null && fromProfile.isNotEmpty) return fromProfile;
    final fromAuth = auth.displayName?.trim();
    if (fromAuth != null && fromAuth.isNotEmpty) return fromAuth;
    return 'Teacher';
  }

  static String _flag(Locale l) {
    switch (l.languageCode) {
      case 'en':
        return '🇬🇧';
      case 'ar':
        return '🇲🇦';
      default:
        return '🇫🇷';
    }
  }
}

class _NotificationButton extends StatelessWidget {
  const _NotificationButton({required this.unreadCount});
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return SizedBox(
      width: 36,
      height: 36,
      child: Stack(
        children: [
          Center(
            child: IconButton(
              tooltip: l.notif_tooltip,
              iconSize: 18,
              color: AppColors.textSecondary,
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () {},
            ),
          ),
          if (unreadCount > 0)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
