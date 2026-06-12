import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/theme/admin_lms_theme.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/admin/super_admin/widgets/super_admin_settings_sheet.dart';

/// Navigation latérale type Ready LMS (sections, sous-menus, pied d’icônes).
class SuperAdminReadySidebar extends StatelessWidget {
  const SuperAdminReadySidebar({
    super.key,
    required this.location,
    required this.onBeforeNavigate,
    this.embedded = false,
  });

  final String location;
  final VoidCallback onBeforeNavigate;
  final bool embedded;

  void _go(BuildContext context, String path) {
    onBeforeNavigate();
    context.go(path);
  }

  bool _courseOpen(String loc) {
    return loc.startsWith('/admin/lms/categories') ||
        loc.startsWith('/admin/lms/category') ||
        loc.startsWith('/admin/lms/chapters') ||
        (loc.contains('/admin/lms/courses/') && loc.contains('/chapters'));
  }

  bool _examOpen(String loc) {
    return loc.startsWith('/admin/lms/exams') ||
        (loc.contains('/admin/lms/courses/') && loc.contains('/exams'));
  }

  bool _quizOpen(String loc) {
    return loc.startsWith('/admin/lms/quizzes') ||
        (loc.contains('/admin/lms/courses/') && loc.contains('/quizzes'));
  }

  bool _couponOpen(String loc) {
    return loc.startsWith('/admin/lms/coupon') ||
        loc.startsWith('/admin/lms/coupons');
  }

  @override
  Widget build(BuildContext context) {
    final loc = location;
    final auth = context.watch<AuthProvider>();
    final surface = Theme.of(context).colorScheme.surface;
    final border = Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5);

    Widget sectionLabel(String key) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
          child: Text(
            key.tr(),
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        );

    Widget navTile({
      required IconData icon,
      required String titleKey,
      required String path,
      String? subtitleKey,
      bool selected = false,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: ListTile(
          leading: Icon(icon, size: 22),
          title: Text(titleKey.tr()),
          subtitle: subtitleKey != null ? Text(subtitleKey.tr()) : null,
          selected: selected,
          selectedTileColor: AdminLmsColors.primary.withValues(alpha: 0.14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          onTap: () => _go(context, path),
        ),
      );
    }

    final scroll = ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AdminLmsColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.school_rounded,
                    color: AdminLmsColors.primary, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'app.name'.tr(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
        ),
        sectionLabel('super_admin.nav.section_dashboard'),
        navTile(
          icon: Icons.dashboard_outlined,
          titleKey: 'nav.dashboard',
          path: '/admin/platform/dashboard',
          selected: loc == '/admin/platform/dashboard',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: ListTile(
            leading: const Icon(Icons.hub_outlined),
            title: const Text('Admin Centre V2 →'),
            onTap: () => _go(context, '/admin/dashboard'),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        sectionLabel('super_admin.nav.section_subscriptions'),
        navTile(
          icon: Icons.layers_outlined,
          titleKey: 'super_admin.nav.plan_mgmt',
          path: '/admin/platform/plans',
          selected: loc.startsWith('/admin/platform/plans'),
        ),
        navTile(
          icon: Icons.payment_outlined,
          titleKey: 'super_admin.nav.subscriber_mgmt',
          path: '/admin/platform/subscriptions',
          selected: loc.startsWith('/admin/platform/subscriptions'),
        ),
        sectionLabel('super_admin.nav.section_platform'),
        navTile(
          icon: Icons.apartment,
          titleKey: 'nav.schools',
          path: '/admin/platform/schools',
          selected: loc.startsWith('/admin/platform/schools'),
        ),
        navTile(
          icon: Icons.bar_chart,
          titleKey: 'super_admin.revenue.title',
          path: '/admin/platform/revenue',
          selected: loc.startsWith('/admin/platform/revenue'),
        ),
        sectionLabel('super_admin.nav.section_course'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: _courseOpen(loc),
              leading: const Icon(Icons.school_outlined),
              title: Text('lms.nav.course_mgmt'.tr()),
              childrenPadding: const EdgeInsetsDirectional.only(start: 8),
              children: [
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.folder_outlined, size: 20),
                  title: Text('lms.categories.title'.tr()),
                  selected: loc.startsWith('/admin/lms/categories') ||
                      loc.startsWith('/admin/lms/category'),
                  selectedTileColor: AdminLmsColors.primary.withValues(alpha: 0.14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  onTap: () => _go(context, '/admin/lms/categories'),
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.ondemand_video_outlined, size: 20),
                  title: Text('lms.courses.title'.tr()),
                  subtitle: Text('lms.courses.soon'.tr()),
                  enabled: false,
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.list_alt_outlined, size: 20),
                  title: Text('lms.chapters.title'.tr()),
                  selected: loc.startsWith('/admin/lms/chapters') ||
                      (loc.contains('/admin/lms/courses/') &&
                          loc.contains('/chapters')),
                  selectedTileColor: AdminLmsColors.primary.withValues(alpha: 0.14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  onTap: () => _go(context, '/admin/lms/chapters'),
                ),
              ],
            ),
          ),
        ),
        sectionLabel('super_admin.nav.section_exam'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: _examOpen(loc) || _quizOpen(loc),
              leading: const Icon(Icons.quiz_outlined),
              title: Text('lms.nav.exam_mgmt'.tr()),
              childrenPadding: const EdgeInsetsDirectional.only(start: 8),
              children: [
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.assignment_outlined, size: 20),
                  title: Text('lms.exams.title'.tr()),
                  selected: _examOpen(loc),
                  selectedTileColor: AdminLmsColors.primary.withValues(alpha: 0.14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  onTap: () => _go(context, '/admin/lms/exams'),
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.lightbulb_outline, size: 20),
                  title: Text('lms.quizzes.title'.tr()),
                  selected: _quizOpen(loc),
                  selectedTileColor: AdminLmsColors.primary.withValues(alpha: 0.14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  onTap: () => _go(context, '/admin/lms/quizzes'),
                ),
              ],
            ),
          ),
        ),
        sectionLabel('super_admin.nav.section_coupon'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: _couponOpen(loc),
              leading: const Icon(Icons.local_offer_outlined),
              title: Text('lms.nav.coupon_mgmt'.tr()),
              childrenPadding: const EdgeInsetsDirectional.only(start: 8),
              children: [
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.list_alt_outlined, size: 20),
                  title: Text('lms.coupons.list_title'.tr()),
                  selected: loc == '/admin/lms/coupons' ||
                      (loc.startsWith('/admin/lms/coupon/') &&
                          loc.contains('/edit')),
                  selectedTileColor: AdminLmsColors.primary.withValues(alpha: 0.14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  onTap: () => _go(context, '/admin/lms/coupons'),
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.add, size: 20),
                  title: Text('lms.coupons.new'.tr()),
                  selected: loc == '/admin/lms/coupon/new',
                  selectedTileColor: AdminLmsColors.primary.withValues(alpha: 0.14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  onTap: () => _go(context, '/admin/lms/coupon/new'),
                ),
              ],
            ),
          ),
        ),
        sectionLabel('super_admin.nav.section_banner'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: ListTile(
            leading: const Icon(Icons.image_outlined),
            title: Text('super_admin.nav.banner_mgmt'.tr()),
            subtitle: Text('super_admin.nav.soon'.tr()),
            enabled: false,
          ),
        ),
        const Divider(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: Text('notifications.title'.tr()),
            onTap: () {
              onBeforeNavigate();
              context.push('/notifications');
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: Text('announcements.title'.tr()),
            onTap: () {
              onBeforeNavigate();
              context.push('/announcements');
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ListTile(
            leading: const Icon(Icons.tune_outlined),
            title: Text('notification_prefs.title'.tr()),
            onTap: () {
              onBeforeNavigate();
              context.push('/notification-preferences');
            },
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                tooltip: 'nav.settings'.tr(),
                onPressed: () {
                  onBeforeNavigate();
                  showSuperAdminSettingsSheet(context);
                },
                icon: const Icon(Icons.settings_outlined),
              ),
              IconButton(
                tooltip: 'super_admin.nav.fullscreen'.tr(),
                onPressed: () {
                  onBeforeNavigate();
                  if (kIsWeb) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'super_admin.nav.fullscreen_web_hint'.tr()),
                      ),
                    );
                    return;
                  }
                  SystemChrome.setEnabledSystemUIMode(
                      SystemUiMode.immersiveSticky);
                },
                icon: const Icon(Icons.fullscreen_outlined),
              ),
              IconButton(
                tooltip: 'auth.logout'.tr(),
                onPressed: () async {
                  onBeforeNavigate();
                  await auth.logout();
                  if (context.mounted) context.go('/login');
                },
                icon: const Icon(Icons.power_settings_new_outlined, color: Colors.redAccent),
              ),
            ],
          ),
        ),
      ],
    );

    if (embedded) {
      return Material(
        color: surface,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: border)),
          ),
          child: SizedBox(
            width: 280,
            child: scroll,
          ),
        ),
      );
    }

    return Material(
      color: surface,
      child: SafeArea(child: scroll),
    );
  }
}
