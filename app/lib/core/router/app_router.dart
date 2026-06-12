import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/classroom/providers/classroom_provider.dart';
import 'package:profexcellent/features/shared/classroom/screens/classroom_hub_screen.dart';
import 'package:profexcellent/features/shared/classroom/screens/classroom_viewer_screen.dart';
import 'package:profexcellent/features/shared/media/data/models/media_item_model.dart';
import 'package:profexcellent/features/shared/media/screens/video_player_screen.dart';
import 'package:profexcellent/features/parent/screens/parent_child_progress_screen.dart';
import 'package:profexcellent/features/shared/reports/screens/reports_export_screen.dart';
import 'package:profexcellent/features/shared/students/screens/student_progress_screen.dart';
import 'package:profexcellent/features/shared/dashboard/teacher_analytics_screen.dart';
import 'package:profexcellent/features/shared/dashboard/teacher_live_screen.dart';
import 'package:profexcellent/features/shared/dashboard/teacher_subjects_screen.dart';
import 'package:profexcellent/features/auth/screens/forgot_password_screen.dart';
import 'package:profexcellent/features/auth/screens/login_screen.dart';
import 'package:profexcellent/features/auth/screens/splash_screen.dart';
import 'package:profexcellent/features/shared/attendance/screens/attendance_history_screen.dart';
import 'package:profexcellent/features/shared/attendance/screens/attendance_report_screen.dart';
import 'package:profexcellent/features/shared/attendance/screens/mark_attendance_screen.dart';
import 'package:profexcellent/features/shared/dashboard/prof_workspace_scaffold.dart';
import 'package:profexcellent/features/shared/dashboard/school_admin_more_screen.dart';
import 'package:profexcellent/features/shared/school_admin/screens/school_info_screen.dart';
import 'package:profexcellent/features/shared/dashboard/student_courses_screen.dart';
import 'package:profexcellent/features/shared/dashboard/student_home_page.dart';
import 'package:profexcellent/features/shared/dashboard/teacher_home_page.dart';
import 'package:profexcellent/features/shared/dashboard/teacher_more_screen.dart';
import 'package:profexcellent/features/shared/fees/screens/fees_list_screen.dart';
import 'package:profexcellent/features/shared/fees/screens/student_fees_detail_screen.dart';
import 'package:profexcellent/features/shared/exams/screens/class_gradebook_screen.dart';
import 'package:profexcellent/features/shared/exams/screens/exam_form_screen.dart';
import 'package:profexcellent/features/shared/exams/screens/exams_list_screen.dart';
import 'package:profexcellent/features/shared/exams/screens/mark_entry_screen.dart';
import 'package:profexcellent/features/shared/students/screens/student_detail_screen.dart';
import 'package:profexcellent/features/shared/students/screens/student_form_screen.dart';
import 'package:profexcellent/features/shared/students/screens/student_import_screen.dart';
import 'package:profexcellent/features/shared/students/screens/students_list_screen.dart';
import 'package:profexcellent/features/shared/teachers/screens/teacher_assignments_screen.dart';
import 'package:profexcellent/features/shared/teachers/screens/teacher_detail_screen.dart';
import 'package:profexcellent/features/shared/teachers/screens/teacher_form_screen.dart';
import 'package:profexcellent/features/shared/teachers/screens/teacher_portal_screen.dart';
import 'package:profexcellent/features/shared/teachers/screens/teachers_list_screen.dart';
import 'package:profexcellent/features/shared/hr/screens/staff_list_screen.dart';
import 'package:profexcellent/features/shared/hr/screens/staff_detail_screen.dart';
import 'package:profexcellent/features/shared/hr/screens/staff_form_screen.dart';
import 'package:profexcellent/features/shared/hr/screens/staff_portal_screen.dart';
import 'package:profexcellent/features/shared/hr/screens/hr_attendance_screen.dart';
import 'package:profexcellent/features/shared/hr/screens/leave_management_screen.dart';
import 'package:profexcellent/features/shared/hr/screens/leave_request_screen.dart';
import 'package:profexcellent/features/shared/hr/screens/payroll_screen.dart';
import 'package:profexcellent/features/shared/hr/screens/payslip_detail_screen.dart';
import 'package:profexcellent/features/shared/hr/screens/payslip_loader_screen.dart';
import 'package:profexcellent/features/shared/hr/screens/salary_structure_screen.dart';
import 'package:profexcellent/features/shared/hr/data/models/payslip_model.dart';
import 'package:profexcellent/features/shared/admissions/screens/academic_years_screen.dart';
import 'package:profexcellent/features/shared/admissions/screens/admissions_dashboard_screen.dart';
import 'package:profexcellent/features/shared/admissions/screens/application_detail_screen.dart';
import 'package:profexcellent/features/shared/admissions/screens/applications_list_screen.dart';
import 'package:profexcellent/features/shared/admissions/screens/public_application_screen.dart';
import 'package:profexcellent/features/shared/library/screens/book_detail_screen.dart';
import 'package:profexcellent/features/shared/library/screens/book_form_screen.dart';
import 'package:profexcellent/features/shared/library/screens/books_catalog_screen.dart';
import 'package:profexcellent/features/shared/library/screens/borrower_history_screen.dart';
import 'package:profexcellent/features/shared/library/screens/issue_book_screen.dart';
import 'package:profexcellent/features/shared/library/screens/library_home_screen.dart';
import 'package:profexcellent/features/shared/library/screens/library_settings_screen.dart';
import 'package:profexcellent/features/shared/library/screens/overdue_books_screen.dart';
import 'package:profexcellent/features/shared/library/screens/return_book_screen.dart';
import 'package:profexcellent/features/shared/chat/screens/chats_list_screen.dart';
import 'package:profexcellent/features/shared/chat/screens/chat_screen.dart';
import 'package:profexcellent/features/shared/chat/screens/new_chat_screen.dart';
import 'package:profexcellent/features/notifications/screens/notifications_screen.dart';
import 'package:profexcellent/features/notifications/services/fcm_service.dart';
import 'package:profexcellent/features/notifications/screens/announcements_screen.dart';
import 'package:profexcellent/features/notifications/screens/create_announcement_screen.dart';
import 'package:profexcellent/features/notifications/screens/notification_preferences_screen.dart';
import 'package:profexcellent/features/shared/timetable/screens/room_management_screen.dart';
import 'package:profexcellent/features/shared/timetable/screens/subject_management_screen.dart';
import 'package:profexcellent/features/shared/timetable/screens/substitution_screen.dart';
import 'package:profexcellent/features/shared/timetable/screens/timetable_admin_screen.dart';
import 'package:profexcellent/features/shared/timetable/screens/timetable_screen.dart';
import 'package:profexcellent/features/shared/inventory/screens/inventory_home_screen.dart';
import 'package:profexcellent/features/shared/inventory/screens/assets_list_screen.dart';
import 'package:profexcellent/features/shared/inventory/screens/asset_detail_screen.dart';
import 'package:profexcellent/features/shared/inventory/screens/asset_form_screen.dart';
import 'package:profexcellent/features/shared/inventory/screens/stock_list_screen.dart';
import 'package:profexcellent/features/shared/inventory/screens/stock_item_detail_screen.dart';
import 'package:profexcellent/features/shared/inventory/screens/stock_item_form_screen.dart';
import 'package:profexcellent/features/shared/inventory/screens/stock_transaction_screen.dart';
import 'package:profexcellent/features/shared/inventory/screens/maintenance_list_screen.dart';
import 'package:profexcellent/features/shared/inventory/screens/maintenance_form_screen.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';
import 'package:profexcellent/features/shared/subscriptions/screens/subscription_screen.dart';
import 'package:profexcellent/features/shared/subscriptions/screens/plan_upgrade_screen.dart';
import 'package:profexcellent/features/admin/super_admin/screens/super_admin_dashboard_screen.dart';
import 'package:profexcellent/features/admin/super_admin/screens/schools_management_screen.dart';
import 'package:profexcellent/features/admin/super_admin/screens/school_detail_admin_screen.dart';
import 'package:profexcellent/features/admin/super_admin/screens/plans_management_screen.dart';
import 'package:profexcellent/features/admin/super_admin/screens/plan_form_screen.dart';
import 'package:profexcellent/features/admin/super_admin/screens/revenue_screen.dart';
import 'package:profexcellent/features/admin/super_admin/screens/subscriptions_list_screen.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_categories_list_screen.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_category_form_screen.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_coupon_form_screen.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_coupons_list_screen.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_assessment_form_screen.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_assessment_list_screen.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_chapter_course_select_screen.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_chapter_form_screen.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_chapter_list_screen.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_exam_course_select_screen.dart';
import 'package:profexcellent/features/admin/super_admin/lms/screens/lms_quiz_course_select_screen.dart';
import 'package:profexcellent/features/admin/super_admin/providers/super_admin_provider.dart';
import 'package:profexcellent/features/shared/analytics/screens/analytics_dashboard_screen.dart';
import 'package:profexcellent/features/shared/analytics/screens/analytics_report_detail_screen.dart';
import 'package:profexcellent/features/shared/analytics/screens/analytics_chat_screen.dart';
import 'package:profexcellent/core/guards/feature_gate_widget.dart';
import 'package:profexcellent/core/guards/feature_guard.dart';
import 'package:profexcellent/config/app_config.dart';
import 'package:profexcellent/locator.dart';
import 'package:profexcellent/features/admin/admin_v2/etudiants/screens/etudiants_list_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/etudiants/screens/etudiant_form_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/etudiants/screens/etudiant_detail_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/etudiants/screens/etudiants_partis_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/enseignants/screens/enseignants_list_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/enseignants/screens/enseignant_form_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/enseignants/screens/enseignant_detail_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/groupes/screens/groupes_list_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/groupes/screens/groupe_form_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/referentiel/screens/matieres_import_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/referentiel/screens/matieres_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/referentiel/screens/niveaux_scolaires_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/paiements/screens/paiements_list_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/abonnements/screens/abonnements_list_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/paiements/screens/paiement_form_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/seances/screens/seances_list_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/seances/screens/seance_form_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/seances/screens/emploi_du_temps_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/presences/screens/mark_presence_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/presences/screens/presence_absence_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/depenses/screens/depenses_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/frais/screens/frais_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/rapports/screens/rapport_etudiant_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/dashboard/admin_dashboard_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/formations/screens/formations_list_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/formations/screens/formation_form_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/formations/screens/categories_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/formations/screens/categorie_form_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/formations/screens/cours_list_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/formations/screens/cours_form_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/live_courses/screens/live_course_form_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/live_courses/screens/live_courses_list_screen.dart';
import 'package:profexcellent/features/student/screens/student_live_screen.dart';
import 'package:profexcellent/features/student/screens/student_live_player_screen.dart';
import 'package:profexcellent/features/student/screens/student_hls_live_player_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/packs/screens/packs_list_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/packs/screens/pack_form_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/packs/screens/pack_detail_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/notifications/screens/envoyer_notification_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/notifications/screens/rappels_historique_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/parametres/screens/parametres_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/settings/screens/admin_settings_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/support/screens/support_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/notification_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/shell/admin_shell_screen.dart';
import 'package:profexcellent/features/teacher/prof_v2/prof_shell_screen.dart';
import 'package:profexcellent/features/teacher/prof_v2/dashboard/prof_dashboard_screen.dart';
import 'package:profexcellent/features/shared/school_admin/teacher/presentation/screens/teacher_web_dashboard_screen.dart';
import 'package:profexcellent/features/teacher/prof_v2/etudiants/etudiants_list_screen.dart'
    as prof_etudiants_list;
import 'package:profexcellent/features/teacher/prof_v2/etudiants/etudiant_form_screen.dart'
    as prof_etudiant_form;
import 'package:profexcellent/features/teacher/prof_v2/groupes/groupes_list_screen.dart'
    as prof_groupes;
import 'package:profexcellent/features/teacher/prof_v2/matieres/matieres_screen.dart'
    as prof_matieres;
import 'package:profexcellent/features/teacher/prof_v2/seances/seances_list_screen.dart'
    as prof_seances_list;
import 'package:profexcellent/features/teacher/prof_v2/seances/seance_form_screen.dart'
    as prof_seance_form;
import 'package:profexcellent/features/teacher/prof_v2/live/live_classe_screen.dart'
    as prof_live;
import 'package:profexcellent/features/teacher/prof_v2/exams/exams_list_screen.dart'
    as prof_exams_list;
import 'package:profexcellent/features/teacher/prof_v2/exams/exam_form_screen.dart'
    as prof_exam_form;
import 'package:profexcellent/features/teacher/prof_v2/exams/exam_grades_screen.dart'
    as prof_exam_grades;
import 'package:profexcellent/features/teacher/prof_v2/rapports/rapports_screen.dart'
    as prof_rapports;
import 'package:profexcellent/features/teacher/prof_v2/emploi_du_temps/emploi_du_temps_screen.dart'
    as prof_emploi;
import 'package:profexcellent/features/teacher/prof_v2/finance/finance_screen.dart'
    as prof_finance;
import 'package:profexcellent/features/teacher/prof_v2/parametres/parametres_screen.dart'
    as prof_parametres;
import 'package:profexcellent/features/teacher/prof_v2/presences/presences_screen.dart'
    as prof_presences;
import 'package:profexcellent/features/teacher/prof_v2/paiements/prof_paiements_screen.dart';
import 'package:profexcellent/features/student/widgets/student_etudiant_shell_screen.dart';
import 'package:profexcellent/features/student/student_shell.dart';
import 'package:profexcellent/features/student/screens/student_home_screen.dart';
import 'package:profexcellent/features/student/screens/mes_seances_screen.dart';
import 'package:profexcellent/features/student/screens/mes_paiements_screen.dart';
import 'package:profexcellent/features/student/screens/etudiant_mes_presences_screen.dart';
import 'package:profexcellent/features/student/screens/etudiant_mes_rapports_screen.dart';
import 'package:profexcellent/features/student/screens/student_attendance_screen.dart';
import 'package:profexcellent/features/student/screens/student_grades_screen.dart';
import 'package:profexcellent/features/student/screens/student_profile_screen.dart';
import 'package:profexcellent/features/student/screens/student_lesson_detail_screen.dart';
import 'package:profexcellent/features/student/screens/student_lessons_screen.dart';
import 'package:profexcellent/features/student/screens/student_homework_screen.dart';
import 'package:profexcellent/features/student/screens/etudiant_mes_notifications_screen.dart';
import 'package:profexcellent/features/student/screens/student_messages_screen.dart';
import 'package:profexcellent/features/student/screens/student_chat_screen.dart';
import 'package:profexcellent/features/parent/parent_shell.dart';
import 'package:profexcellent/features/parent/screens/parent_home_screen.dart';
import 'package:profexcellent/features/parent/screens/parent_progress_screen.dart';
import 'package:profexcellent/features/parent/screens/parent_messages_screen.dart';
import 'package:profexcellent/features/parent/screens/parent_chat_screen.dart';
import 'package:profexcellent/features/parent/screens/parent_profile_screen.dart';
import 'package:profexcellent/features/student/screens/mes_packs_screen.dart';
import 'package:profexcellent/features/student/screens/catalogue_screen.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/router/browser_route_uri.dart';

/// Set while [ProfExcellentEntry] is mounted — global navigations (e.g. 401).
GoRouter? activeProfGoRouter;

/// Hash URLs expose [Uri.fragment] as `/route` (leading slash). Building `/$fragment`
/// would yield `//route` and breaks [GoRouter] matching and [String.startsWith] checks.
String normalizeBrowserRoutePath(Uri uri) {
  final fragment = uri.fragment.trim();
  if (fragment.isNotEmpty) {
    return fragment.startsWith('/') ? fragment : '/$fragment';
  }
  var p = uri.path;
  if (p.isEmpty || p == '/') return '/';
  return p.startsWith('/') ? p : '/$p';
}

/// Bookmarks and external links may still use `/super-admin/*`.
String? _legacySuperAdminBookmarkRedirect(String path) {
  if (path.startsWith('/super-admin/lms')) {
    return path.replaceFirst('/super-admin/lms', '/admin/lms');
  }
  if (path.startsWith('/super-admin')) {
    final rest = (path == '/super-admin' || path == '/super-admin/')
        ? '/dashboard'
        : path.substring('/super-admin'.length);
    final normalized = rest.isEmpty
        ? '/dashboard'
        : (rest.startsWith('/') ? rest : '/$rest');
    if (AppConfig.forceCentreAdminV2 && normalized == '/dashboard') {
      return '/admin/dashboard';
    }
    return '/admin/platform$normalized';
  }
  return null;
}

/// After authentication, enforce coarse role ↔ URL namespace alignment.
String? _roleTreeRedirect(BuildContext context, GoRouterState state) {
  final auth = locator<AuthProvider>();
  if (auth.status != AuthStatus.authenticated || auth.user == null) {
    return null;
  }
  final role = auth.user!.role;
  final loc = state.matchedLocation;

  if (loc == '/login' ||
      loc == '/forgot-password' ||
      loc == '/splash' ||
      loc.startsWith('/apply/')) {
    return null;
  }

  bool globalShared(String l) {
    return l.startsWith('/chat') ||
        l.startsWith('/notifications') ||
        l.startsWith('/announcements') ||
        l.startsWith('/notification-preferences') ||
        l.startsWith('/classroom/video-player');
  }

  if (globalShared(loc)) return null;

  if (loc.startsWith('/parent') && role != 'parent') {
    return profDashboardPathForRole(role);
  }

  final isPlatform =
      loc.startsWith('/admin/platform') || loc.startsWith('/admin/lms');
  final isCentreAdmin = loc.startsWith('/admin/') && !isPlatform;
  final isSchoolShell = loc.startsWith('/school-admin');
  final isTeacherArea = loc.startsWith('/teacher') || loc.startsWith('/prof');
  final isStudentArea =
      loc.startsWith('/student') || loc.startsWith('/etudiant');
  final isParentArea = loc.startsWith('/parent');

  if (role == 'super_admin') {
    return null;
  }
  if (role == 'school_admin') {
    if (isPlatform) return '/school-admin/dashboard';
    if (isTeacherArea || isStudentArea || isParentArea) {
      return '/school-admin/dashboard';
    }
    return null;
  }
  if (role == 'teacher') {
    if (isPlatform || isCentreAdmin || isSchoolShell) {
      return '/teacher/dashboard';
    }
    return null;
  }
  if (role == 'student') {
    if (isPlatform ||
        isCentreAdmin ||
        isSchoolShell ||
        isTeacherArea ||
        isParentArea) {
      return '/student/dashboard';
    }
    return null;
  }
    if (role == 'parent') {
      if (isPlatform ||
          isCentreAdmin ||
          isSchoolShell ||
          isTeacherArea ||
          isStudentArea) {
      return '/parent/home';
    }
    return null;
  }
  if (role == 'prof') {
    if (isPlatform || isCentreAdmin || isSchoolShell) {
      return '/prof/dashboard';
    }
    return null;
  }
  if (role == 'etudiant') {
    if (isPlatform || isCentreAdmin || isSchoolShell || isTeacherArea) {
      return '/student/home';
    }
    return null;
  }
  if (role == 'staff') {
    if (isPlatform ||
        isCentreAdmin ||
        isSchoolShell ||
        isTeacherArea ||
        isStudentArea ||
        isParentArea) {
      return '/staff/portal';
    }
    return null;
  }
  return null;
}

/// Default landing route per authenticated role (login redirects, deep links).
String profDashboardPathForRole(String role) {
  switch (role) {
    case 'admin':
      return '/admin/dashboard';
    case 'prof':
      return '/prof/dashboard';
    case 'etudiant':
      return '/student/home';
    case 'super_admin':
      return AppConfig.forceCentreAdminV2
          ? '/admin/dashboard'
          : '/admin/platform/dashboard';
    case 'school_admin':
      return '/school-admin/dashboard';
    case 'teacher':
      return '/teacher/dashboard';
    case 'student':
      return '/student/dashboard';
    case 'parent':
      return '/parent/home';
    case 'staff':
      return '/staff/portal';
    default:
      return '/student/home';
  }
}

/// Routes under `/student/*` used by the English LMS workspace (`role: student`).
bool _isEnglishStudentWorkspacePath(String loc) {
  const prefixes = <String>[
    '/student/dashboard',
    '/student/courses',
    '/student/timetable',
    '/student/chat',
    '/student/library',
    '/student/progress',
    '/student/classroom',
    '/student/live',
  ];
  for (final p in prefixes) {
    if (loc == p || loc.startsWith('$p/')) return true;
  }
  if (loc.startsWith('/student/classroom-viewer/')) return true;
  return false;
}

/// Centre élève workspace (`/student/home`, lessons, homework, …).
bool _isCentreEleveStudentPath(String loc) {
  const prefixes = <String>[
    '/student/home',
    '/student/lessons',
    '/student/live',
    '/student/homework',
    '/student/profile',
    '/student/messages',
    '/student/grades',
    '/student/attendance',
  ];
  for (final p in prefixes) {
    if (loc == p || loc.startsWith('$p/')) {
      return true;
    }
  }
  return false;
}

/// Split `/student/*` between LMS (`student`) and centre élève (`etudiant`).
String? _studentNamespaceRedirect(BuildContext context, GoRouterState state) {
  final loc = state.matchedLocation;
  if (!loc.startsWith('/student')) return null;

  final auth = locator<AuthProvider>();
  if (auth.status != AuthStatus.authenticated || auth.user == null) {
    return null;
  }
  final role = auth.user!.role;

    if (_isEnglishStudentWorkspacePath(loc)) {
    if (role == 'etudiant') {
      return '/student/home';
    }
    if (role != 'student') {
      return profDashboardPathForRole(role);
    }
    return null;
  }

  // Centre élève routes under `/student/*` (home, lessons, live, …)
  if (_isCentreEleveStudentPath(loc)) {
    if (role == 'etudiant' || role == 'student') {
      return null;
    }

    return profDashboardPathForRole(role);
  }

  if (role == 'etudiant') return null;
  if (role == 'student') {
    return '/student/dashboard';
  }
  return profDashboardPathForRole(role);
}

String? _authRedirect(BuildContext context, GoRouterState state) {
  final auth = locator<AuthProvider>();
  final loc = state.matchedLocation;
  final onPublic = loc == '/login' || loc == '/forgot-password';
  final role = auth.user?.role;
  debugPrint('[_authRedirect] location=$loc status=${auth.status} role=$role');

  if (AppConfig.forceAdminEntry &&
      (loc.startsWith('/admin/platform') ||
          loc.startsWith('/admin/lms') ||
          loc.startsWith('/school-admin'))) {
    return null;
  }

  if (auth.status == AuthStatus.authenticated && auth.user != null) {
    if (onPublic) {
      return profDashboardPathForRole(auth.user!.role);
    }
    return null;
  }

  // Auth not resolved yet: never mount secured teacher/admin shells (avoids blank / half-built UI).
  if (auth.status == AuthStatus.initial || auth.status == AuthStatus.loading) {
    final secured = loc.startsWith('/admin/platform') ||
        loc.startsWith('/school-admin') ||
        loc.startsWith('/admin') ||
        loc.startsWith('/prof') ||
        loc.startsWith('/etudiant') ||
        loc.startsWith('/teacher') ||
        loc.startsWith('/student') ||
        loc.startsWith('/parent') ||
        loc.startsWith('/staff');
    if (secured && loc != '/splash') {
      return '/splash';
    }
    return null;
  }

  if (auth.status == AuthStatus.unauthenticated ||
      auth.status == AuthStatus.error) {
    final secured = loc.startsWith('/admin/platform') ||
        loc.startsWith('/school-admin') ||
        loc.startsWith('/admin') ||
        loc.startsWith('/prof') ||
        loc.startsWith('/etudiant') ||
        loc.startsWith('/teacher') ||
        loc.startsWith('/student') ||
        loc.startsWith('/parent') ||
        loc.startsWith('/staff');
    if (secured) {
      return '/login';
    }
  }

  return null;
}

/// Fixes malformed paths (e.g. `//admin/platform/...` from bad hash handling) before auth redirect.
String? _normalizeLeadingSlashesRedirect(
    BuildContext context, GoRouterState state) {
  final raw = state.uri.path;
  if (raw.startsWith('//')) {
    return raw.replaceFirst(RegExp(r'^/+'), '/');
  }
  final bookmark = _legacySuperAdminBookmarkRedirect(raw);
  if (bookmark != null) {
    return bookmark;
  }
  final studentNs = _studentNamespaceRedirect(context, state);
  if (studentNs != null) return studentNs;
  // Single admin home: platform dashboard URLs → centre admin V2 when forced.
  if (AppConfig.forceCentreAdminV2) {
    final p = state.uri.path;
    if (p == '/admin/platform' || p == '/admin/platform/') {
      return '/admin/dashboard';
    }
    if (p == '/admin/platform/dashboard') {
      return '/admin/dashboard';
    }
  }
  final authRedirect = _authRedirect(context, state);
  if (authRedirect != null) return authRedirect;
  return _roleTreeRedirect(context, state);
}

List<RouteBase> _profRoutes() {
  return [
    if (AppConfig.forceCentreAdminV2)
      GoRoute(
        path: '/',
        redirect: (_, __) => '/admin/dashboard',
      ),
    GoRoute(
      path: '/splash',
      builder: (_, __) => const ProfSplashScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (_, __) => const ProfLoginScreen(),
    ),
    GoRoute(
      path: '/forgot-password',
      builder: (_, __) => const ProfForgotPasswordScreen(),
    ),
    GoRoute(
      path: '/apply/:schoolDomain',
      builder: (_, s) => PublicApplicationScreen(
        schoolDomain: s.pathParameters['schoolDomain']!,
      ),
    ),
    // Global routes — accessible from all roles
    GoRoute(
      path: '/chat',
      builder: (_, __) => const FeatureGateWidget(
        featureKey: FeatureKeys.chat,
        child: ChatsListScreen(),
      ),
    ),
    GoRoute(
      path: '/chat/new',
      builder: (_, __) => const NewChatScreen(),
    ),
    GoRoute(
      path: '/chat/:chatId',
      builder: (_, s) => ChatScreen(chatId: s.pathParameters['chatId']!),
    ),
    GoRoute(
      path: '/notifications',
      builder: (_, __) => const NotificationsScreen(),
    ),
    GoRoute(
      path: '/announcements',
      builder: (_, __) => const AnnouncementsScreen(),
    ),
    GoRoute(
      path: '/announcements/new',
      builder: (_, __) => const CreateAnnouncementScreen(),
    ),
    GoRoute(
      path: '/notification-preferences',
      builder: (_, __) => const NotificationPreferencesScreen(),
    ),
    // ── Inventory — all roles (admin only in practice) ──────────────────────
    GoRoute(
      path: '/school-admin/inventory',
      builder: (_, __) => const FeatureGateWidget(
        featureKey: FeatureKeys.inventory,
        child: InventoryHomeScreen(),
      ),
    ),
    GoRoute(
      path: '/school-admin/inventory/assets',
      builder: (_, __) => const AssetsListScreen(),
    ),
    GoRoute(
      path: '/school-admin/inventory/assets/new',
      builder: (_, __) => const AssetFormScreen(),
    ),
    GoRoute(
      path: '/school-admin/inventory/assets/:assetId',
      builder: (_, s) =>
          AssetDetailScreen(assetId: s.pathParameters['assetId']!),
    ),
    GoRoute(
      path: '/school-admin/inventory/assets/:assetId/edit',
      builder: (_, s) {
        final prov = locator<InventoryProvider>();
        return AssetFormScreen(asset: prov.selectedAsset);
      },
    ),
    GoRoute(
      path: '/school-admin/inventory/stock',
      builder: (_, __) => const StockListScreen(),
    ),
    GoRoute(
      path: '/school-admin/inventory/stock/new',
      builder: (_, __) => const StockItemFormScreen(),
    ),
    GoRoute(
      path: '/school-admin/inventory/stock/:itemId',
      builder: (_, s) =>
          StockItemDetailScreen(itemId: s.pathParameters['itemId']!),
    ),
    GoRoute(
      path: '/school-admin/inventory/stock/:itemId/edit',
      builder: (_, s) {
        final prov = locator<InventoryProvider>();
        return StockItemFormScreen(item: prov.selectedStockItem);
      },
    ),
    GoRoute(
      path: '/school-admin/inventory/stock/:itemId/transaction',
      builder: (_, s) => StockTransactionScreen(
        itemId: s.pathParameters['itemId']!,
        initialType: s.uri.queryParameters['type'],
      ),
    ),
    GoRoute(
      path: '/school-admin/inventory/maintenance',
      builder: (_, __) => const MaintenanceListScreen(),
    ),
    GoRoute(
      path: '/school-admin/inventory/maintenance/new',
      builder: (_, s) => MaintenanceFormScreen(
        preselectedAssetId: s.uri.queryParameters['asset_id'],
      ),
    ),
    GoRoute(
      path: '/school-admin/inventory/maintenance/:requestId',
      builder: (_, s) {
        final prov = locator<InventoryProvider>();
        final req = prov.maintenanceRequests
            .where((r) => r.id == s.pathParameters['requestId'])
            .firstOrNull;
        final isResolve = s.uri.queryParameters['resolve'] == '1';
        return MaintenanceFormScreen(
          request: req,
          resolveMode: isResolve,
        );
      },
    ),
    // ── Subscription routes ──────────────────────────────────────────────────
    GoRoute(
      path: '/school-admin/subscription',
      builder: (_, __) => const SubscriptionScreen(),
    ),
    GoRoute(
      path: '/school-admin/subscription/upgrade',
      builder: (_, s) => PlanUpgradeScreen(
        initialPlan: s.extra as dynamic,
      ),
    ),
    // ── AI Analytics routes ───────────────────────────────────────────────────
    GoRoute(
      path: '/school-admin/analytics',
      builder: (_, __) => const FeatureGateWidget(
        featureKey: FeatureKeys.aiAnalytics,
        child: AnalyticsDashboardScreen(),
      ),
    ),
    GoRoute(
      path: '/school-admin/analytics/chat',
      builder: (_, __) => const FeatureGateWidget(
        featureKey: FeatureKeys.aiAnalytics,
        child: AnalyticsChatScreen(),
      ),
    ),
    GoRoute(
      path: '/school-admin/analytics/reports/:reportId',
      builder: (_, s) => FeatureGateWidget(
        featureKey: FeatureKeys.aiAnalytics,
        child: AnalyticsReportDetailScreen(
          reportId: s.pathParameters['reportId']!,
        ),
      ),
    ),
    // ── SmartClass: Classroom (school_admin + teacher) ──────────────────────
    GoRoute(
      path: '/school-admin/classroom',
      builder: (_, __) => ChangeNotifierProvider.value(
        value: locator<ClassroomProvider>(),
        child: const ClassroomHubScreen(),
      ),
    ),
    GoRoute(
      path: '/school-admin/classroom-viewer/:lessonId',
      builder: (_, s) => ChangeNotifierProvider.value(
        value: locator<ClassroomProvider>(),
        child: ClassroomViewerScreen(
            lessonId: s.pathParameters['lessonId']!),
      ),
    ),
    GoRoute(
      path: '/teacher/classroom',
      builder: (_, __) => ChangeNotifierProvider.value(
        value: locator<ClassroomProvider>(),
        child: const ClassroomHubScreen(),
      ),
    ),
    GoRoute(
      path: '/teacher/classroom-viewer/:lessonId',
      builder: (_, s) => ChangeNotifierProvider.value(
        value: locator<ClassroomProvider>(),
        child: ClassroomViewerScreen(
            lessonId: s.pathParameters['lessonId']!),
      ),
    ),
    // ── SmartClass: Student read-only classroom ─────────────────────────────
    GoRoute(
      path: '/student/classroom',
      builder: (_, __) => ChangeNotifierProvider.value(
        value: locator<ClassroomProvider>(),
        child: const ClassroomHubScreen(),
      ),
    ),
    GoRoute(
      path: '/student/classroom-viewer/:lessonId',
      builder: (_, s) => ChangeNotifierProvider.value(
        value: locator<ClassroomProvider>(),
        child: ClassroomViewerScreen(
            lessonId: s.pathParameters['lessonId']!),
      ),
    ),
    ShellRoute(
      builder: (context, state, child) => StudentShell(child: child),
      routes: [
        GoRoute(
          path: '/student/home',
          builder: (_, __) => const StudentHomeScreen(),
        ),
        GoRoute(
          path: '/student/lessons/:id',
          builder: (_, s) => StudentLessonDetailScreen(
            lessonId: int.tryParse(s.pathParameters['id'] ?? '') ?? 0,
          ),
        ),
        GoRoute(
          path: '/student/lessons',
          builder: (_, __) => const StudentLessonsScreen(),
        ),
        GoRoute(
          path: '/student/live',
          builder: (_, __) => const StudentLiveScreen(),
        ),
        GoRoute(
          path: '/student/homework',
          builder: (_, __) => const StudentHomeworkScreen(),
        ),
        GoRoute(
          path: '/student/grades',
          builder: (_, __) => const StudentGradesScreen(),
        ),
        GoRoute(
          path: '/student/attendance',
          builder: (_, __) => const StudentAttendanceScreen(),
        ),
        GoRoute(
          path: '/student/messages/:conversationId',
          builder: (_, s) {
            final id =
                int.tryParse(s.pathParameters['conversationId'] ?? '') ?? 0;
            return StudentChatScreen(conversationId: id);
          },
        ),
        GoRoute(
          path: '/student/messages',
          builder: (_, __) => const StudentMessagesScreen(),
        ),
        GoRoute(
          path: '/student/profile',
          builder: (_, __) => const StudentProfileScreen(),
        ),
      ],
    ),
        // ── SmartClass: Reports export ──────────────────────────────────────────
    GoRoute(
      path: '/school-admin/reports-export',
      builder: (_, __) => const ReportsExportScreen(),
    ),
    GoRoute(
      path: '/teacher/reports-export',
      builder: (_, __) => const ReportsExportScreen(),
    ),
    // ── SmartClass: Video player ────────────────────────────────────────────
    GoRoute(
      path: '/classroom/video-player',
      builder: (_, s) => VideoPlayerScreen(
        item: s.extra as MediaItemModel,
      ),
    ),
    // ── SmartClass: Student progress ────────────────────────────────────────
    GoRoute(
      path: '/student/progress',
      builder: (_, __) => const StudentProgressScreen(),
    ),
    // ── SmartClass: Parent child progress ───────────────────────────────────
    GoRoute(
      path: '/parent/child-progress',
      builder: (_, __) => const ParentChildProgressScreen(),
    ),
    ShellRoute(
      builder: (context, state, child) {
        return ProfWorkspaceScaffold(
          roleKey: 'super_admin',
          useReadyLmsAdminLayout: true,
          paths: const [
            '/admin/platform/dashboard',
            '/admin/platform/schools',
            '/admin/platform/subscriptions',
            '/admin/platform/revenue',
            '/admin/platform/plans',
            '/admin/lms',
          ],
          navKeys: const [
            'nav.dashboard',
            'nav.schools',
            'nav.subscriptions',
            'super_admin.revenue.title',
            'super_admin.plans.title',
            'lms.nav.online_courses',
          ],
          icons: const [
            Icons.dashboard_outlined,
            Icons.apartment,
            Icons.payment,
            Icons.bar_chart,
            Icons.layers_outlined,
            Icons.menu_book_outlined,
          ],
          child: child,
        );
      },
      routes: [
        GoRoute(
          path: '/admin/platform/dashboard',
          builder: (_, __) {
            try {
              return const SuperAdminDashboardScreen();
            } catch (e) {
              return Scaffold(
                body: Center(
                  child: Text('Error: $e'),
                ),
              );
            }
          },
        ),
        GoRoute(
          path: '/admin/platform/schools',
          builder: (_, __) => const SchoolsManagementScreen(),
        ),
        GoRoute(
          path: '/admin/platform/subscriptions',
          builder: (_, __) => const SubscriptionsListScreen(),
        ),
        GoRoute(
          path: '/admin/platform/revenue',
          builder: (_, __) => const RevenueScreen(),
        ),
        GoRoute(
          path: '/admin/platform/plans',
          builder: (_, __) => const PlansManagementScreen(),
        ),
        GoRoute(
          path: '/admin/lms',
          redirect: (_, __) => '/admin/lms/categories',
        ),
        GoRoute(
          path: '/admin/lms/courses',
          builder: (_, __) => const LmsChapterCourseSelectScreen(),
        ),
        GoRoute(
          path: '/admin/lms/categories',
          builder: (_, __) => const LmsCategoriesListScreen(),
        ),
        GoRoute(
          path: '/admin/lms/category/new',
          builder: (_, __) => const LmsCategoryFormScreen(),
        ),
        GoRoute(
          path: '/admin/lms/category/:categoryId/edit',
          builder: (_, s) => LmsCategoryFormScreen(
            categoryId: s.pathParameters['categoryId']!,
          ),
        ),
        GoRoute(
          path: '/admin/lms/chapters',
          builder: (_, __) => const LmsChapterCourseSelectScreen(),
        ),
        GoRoute(
          path: '/admin/lms/courses/:courseId/chapters',
          builder: (_, s) => LmsChapterListScreen(
            courseId: s.pathParameters['courseId']!,
          ),
        ),
        GoRoute(
          path: '/admin/lms/courses/:courseId/chapters/new',
          builder: (_, s) => LmsChapterFormScreen(
            courseId: s.pathParameters['courseId']!,
          ),
        ),
        GoRoute(
          path: '/admin/lms/courses/:courseId/chapters/:chapterId/edit',
          builder: (_, s) => LmsChapterFormScreen(
            courseId: s.pathParameters['courseId']!,
            chapterId: s.pathParameters['chapterId'],
          ),
        ),
        GoRoute(
          path: '/admin/lms/exams',
          builder: (_, __) => const LmsExamCourseSelectScreen(),
        ),
        GoRoute(
          path: '/admin/lms/quizzes',
          builder: (_, __) => const LmsQuizCourseSelectScreen(),
        ),
        GoRoute(
          path: '/admin/lms/courses/:courseId/exams/new',
          builder: (_, s) => LmsAssessmentFormScreen(
            courseId: s.pathParameters['courseId']!,
            isQuiz: false,
          ),
        ),
        GoRoute(
          path: '/admin/lms/courses/:courseId/exams/:examId/edit',
          builder: (_, s) => LmsAssessmentFormScreen(
            courseId: s.pathParameters['courseId']!,
            isQuiz: false,
            assessmentId: s.pathParameters['examId']!,
          ),
        ),
        GoRoute(
          path: '/admin/lms/courses/:courseId/exams',
          builder: (_, s) => LmsAssessmentListScreen(
            courseId: s.pathParameters['courseId']!,
            isQuiz: false,
          ),
        ),
        GoRoute(
          path: '/admin/lms/courses/:courseId/quizzes/new',
          builder: (_, s) => LmsAssessmentFormScreen(
            courseId: s.pathParameters['courseId']!,
            isQuiz: true,
          ),
        ),
        GoRoute(
          path: '/admin/lms/courses/:courseId/quizzes/:quizId/edit',
          builder: (_, s) => LmsAssessmentFormScreen(
            courseId: s.pathParameters['courseId']!,
            isQuiz: true,
            assessmentId: s.pathParameters['quizId']!,
          ),
        ),
        GoRoute(
          path: '/admin/lms/courses/:courseId/quizzes',
          builder: (_, s) => LmsAssessmentListScreen(
            courseId: s.pathParameters['courseId']!,
            isQuiz: true,
          ),
        ),
        GoRoute(
          path: '/admin/lms/coupon/new',
          builder: (_, __) => const LmsCouponFormScreen(),
        ),
        GoRoute(
          path: '/admin/lms/coupon/:couponId/edit',
          builder: (_, s) => LmsCouponFormScreen(
            couponId: s.pathParameters['couponId']!,
          ),
        ),
        GoRoute(
          path: '/admin/lms/coupon/list',
          redirect: (_, __) => '/admin/lms/coupons',
        ),
        GoRoute(
          path: '/admin/lms/coupons',
          builder: (_, __) => const LmsCouponsListScreen(),
        ),
      ],
    ),
    // ── Super admin detail routes ────────────────────────────────────────────
    GoRoute(
      path: '/admin/platform/schools/:schoolId',
      builder: (_, s) =>
          SchoolDetailAdminScreen(schoolId: s.pathParameters['schoolId']!),
    ),
    GoRoute(
      path: '/admin/platform/plans/new',
      builder: (_, __) => const PlanFormScreen(),
    ),
    GoRoute(
      path: '/admin/platform/plans/:planId/edit',
      builder: (_, s) {
        final prov = locator<SuperAdminProvider>();
        final plan = prov.plans
            .where((p) => p.id == s.pathParameters['planId'])
            .firstOrNull;
        return PlanFormScreen(plan: plan);
      },
    ),
    ShellRoute(
      builder: (context, state, child) {
        final currentPath = state.matchedLocation;
        final notifProvider = locator<NotificationV2Provider>();
        final unread =
            notifProvider.items.where((e) => (e['lu'] ?? 0) == 0).length;
        return ProfWorkspaceScaffold(
          roleKey: 'school_admin',
          paths: const [
            '/school-admin/dashboard',
            '/school-admin/students',
            '/school-admin/attendance/report',
            '/school-admin/fees',
            '/school-admin/more',
          ],
          navKeys: const [
            'nav.dashboard',
            'nav.students',
            'nav.attendance',
            'nav.fees',
            'nav.more',
          ],
          icons: const [
            Icons.dashboard_outlined,
            Icons.groups_outlined,
            Icons.event_available_outlined,
            Icons.payments_outlined,
            Icons.menu,
          ],
          drawerMiddleTiles: [
            ExpansionTile(
              leading: const Icon(Icons.school_outlined),
              title: Text('nav.academic'.tr()),
              children: [
                ListTile(
                  title: Text('timetable.title'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go('/school-admin/timetable');
                  },
                ),
                ListTile(
                  title: Text('subjects.title'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go('/school-admin/timetable/subjects');
                  },
                ),
                ListTile(
                  title: Text('rooms.title'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go('/school-admin/timetable/rooms');
                  },
                ),
                ListTile(
                  title: Text('timetable.substitution.title'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go('/school-admin/timetable/substitution');
                  },
                ),
              ],
            ),
            ListTile(
              leading: const Icon(Icons.person_pin_outlined),
              title: Text('teachers.title'.tr()),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/school-admin/teachers');
              },
            ),
            ListTile(
              leading: const Icon(Icons.school_outlined),
              title: Text('admin_v2.nav.etudiants'.tr()),
              selected: currentPath.startsWith('/admin/etudiants'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/etudiants');
              },
            ),
            ListTile(
              leading: const Icon(Icons.groups_2_outlined),
              title: Text('admin_v2.nav.enseignants'.tr()),
              selected: currentPath.startsWith('/admin/enseignants'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/enseignants');
              },
            ),
            ListTile(
              leading: const Icon(Icons.layers_outlined),
              title: Text('admin_v2.nav.school_levels'.tr()),
              selected: currentPath.startsWith('/admin/niveaux-scolaires'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/niveaux-scolaires');
              },
            ),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text('admin_v2.nav.subjects_referentiel'.tr()),
              selected: currentPath.startsWith('/admin/matieres'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/matieres');
              },
            ),
            ListTile(
              leading: const Icon(Icons.class_outlined),
              title: Text('admin_v2.nav.groupes'.tr()),
              selected: currentPath.startsWith('/admin/groupes'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/groupes');
              },
            ),
            ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: Text('admin_v2.nav.paiements'.tr()),
              selected: currentPath.startsWith('/admin/paiements'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/paiements');
              },
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month_outlined),
              title: Text('admin_v2.nav.emploi_du_temps'.tr()),
              selected: currentPath.startsWith('/admin/emploi-du-temps'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/emploi-du-temps');
              },
            ),
            ListTile(
              leading: const Icon(Icons.how_to_reg_outlined),
              title: Text('admin_v2.nav.students_presence'.tr()),
              selected: currentPath.startsWith('/admin/etudiants/presences') ||
                  currentPath.startsWith('/admin/presences'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/etudiants/presences');
              },
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: Text('admin_ui.nav.fees'.tr()),
              selected: currentPath.startsWith('/admin/frais'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/frais');
              },
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: Text('admin_v2.nav.depenses'.tr()),
              selected: currentPath.startsWith('/admin/depenses'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/depenses');
              },
            ),
            ListTile(
              leading: const Icon(Icons.subscriptions_outlined),
              title: Text('admin_v2.nav.abonnements'.tr()),
              selected: currentPath.startsWith('/admin/abonnements'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/abonnements');
              },
            ),
            ListTile(
              leading: const Icon(Icons.bar_chart_outlined),
              title: Text('admin_v2.nav.rapports'.tr()),
              selected: currentPath.startsWith('/admin/rapports'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/rapports');
              },
            ),
            // ── SmartClass tiles ─────────────────────────────────────────────
            const Divider(),
            ListTile(
              leading: const Icon(Icons.cast_for_education_outlined),
              title: const Text('SmartClass — Leçons'),
              selected: currentPath.startsWith('/school-admin/classroom'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/school-admin/classroom');
              },
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Rapports PDF'),
              selected:
                  currentPath.startsWith('/school-admin/reports-export'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/school-admin/reports-export');
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text('admin_v2.nav.formations'.tr()),
              selected: currentPath.startsWith('/admin/formations'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/formations');
              },
            ),
            ListTile(
              leading: const Icon(Icons.card_giftcard_outlined),
              title: Text('admin_v2.nav.packs'.tr()),
              selected: currentPath.startsWith('/admin/packs'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/packs');
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications_outlined),
              title: Text('admin_v2.nav.notifications'.tr()),
              selected: currentPath.startsWith('/admin/notifications'),
              trailing: unread > 0
                  ? CircleAvatar(
                      radius: 10,
                      backgroundColor: AppColors.error,
                      child: Text(
                        '$unread',
                        style:
                            const TextStyle(fontSize: 11, color: Colors.white),
                      ),
                    )
                  : null,
              onTap: () {
                Navigator.of(context).pop();
                notifProvider.load();
                context.go('/admin/notifications');
              },
            ),
            ListTile(
              leading: const Icon(Icons.apartment_outlined),
              title: Text('admin_v2.nav.centre'.tr()),
              selected: currentPath == '/admin/parametres',
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/parametres');
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout_outlined),
              title: Text('admin_v2.nav.etudiants_partis'.tr()),
              selected: currentPath.startsWith('/admin/etudiants/partis'),
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/etudiants/partis');
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text('admin_v2.nav.parametres_app'.tr()),
              selected: currentPath == '/admin/parametres/app',
              onTap: () {
                Navigator.of(context).pop();
                context.go('/admin/parametres/app');
              },
            ),
            ExpansionTile(
              leading: const Icon(Icons.groups_outlined),
              title: Text('hr.title'.tr()),
              children: [
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: Text('hr.staff.title'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go('/school-admin/staff');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.check_circle_outline),
                  title: Text('hr.attendance.title'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/school-admin/hr/attendance');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.event_busy_outlined),
                  title: Text('hr.leave.title'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/school-admin/hr/leaves');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: Text('hr.payroll.title'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/school-admin/hr/payroll');
                  },
                ),
              ],
            ),
            ExpansionTile(
              leading: const Icon(Icons.assignment_ind_outlined),
              title: Text('admissions.title'.tr()),
              children: [
                ListTile(
                  leading: const Icon(Icons.dashboard_outlined),
                  title: Text('admissions.dashboard'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/school-admin/admissions');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.list_alt_outlined),
                  title: Text('admissions.title'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/school-admin/admissions/list');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text('academic_years.title'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/school-admin/academic-years');
                  },
                ),
              ],
            ),
            ExpansionTile(
              leading: const Icon(Icons.local_library_outlined),
              title: Text('library.title'.tr()),
              children: [
                ListTile(
                  leading: const Icon(Icons.dashboard_outlined),
                  title: Text('library.title'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/school-admin/library');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.library_books_outlined),
                  title: Text('library.catalog'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/school-admin/library/catalog');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.warning_amber_outlined),
                  title: Text('library.overdue.title'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/school-admin/library/overdue');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: Text('library.settings.title'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/school-admin/library/settings');
                  },
                ),
              ],
            ),
            ExpansionTile(
              leading: const Icon(Icons.inventory_2_outlined),
              title: Text('inventory.title'.tr()),
              children: [
                ListTile(
                  leading: const Icon(Icons.devices_other_outlined),
                  title: Text('inventory.tabs.assets'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/school-admin/inventory/assets');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.inventory_outlined),
                  title: Text('inventory.tabs.stock'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/school-admin/inventory/stock');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.build_outlined),
                  title: Text('inventory.tabs.maintenance'.tr()),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/school-admin/inventory/maintenance');
                  },
                ),
              ],
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: Text('analytics.title'.tr()),
              onTap: () {
                Navigator.of(context).pop();
                context.push('/school-admin/analytics');
              },
            ),
            // ── Mon abonnement ───────────────────────────────────────────────
            ListTile(
              leading: const Icon(Icons.credit_card_outlined),
              title: Text('subscription.title'.tr()),
              onTap: () {
                Navigator.of(context).pop();
                context.push('/school-admin/subscription');
              },
            ),
          ],
          child: child,
        );
      },
      routes: [
        GoRoute(
          path: '/school-admin/dashboard',
          builder: (_, __) => const AdminDashboardScreen(),
        ),
        GoRoute(
          path: '/school-admin/timetable',
          builder: (_, __) => const TimetableAdminScreen(),
        ),
        GoRoute(
          path: '/school-admin/timetable/subjects',
          builder: (_, __) => const SubjectManagementScreen(),
        ),
        GoRoute(
          path: '/school-admin/timetable/rooms',
          builder: (_, __) => const RoomManagementScreen(),
        ),
        GoRoute(
          path: '/school-admin/timetable/substitution',
          builder: (_, __) => const SubstitutionScreen(),
        ),
        GoRoute(
          path: '/school-admin/attendance/report',
          builder: (_, __) => const AttendanceReportScreen(),
        ),
        GoRoute(
          path: '/school-admin/exams',
          builder: (_, __) => const ExamsListScreen(isSchoolAdmin: true),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, __) => const ExamFormScreen(),
            ),
            GoRoute(
              path: ':examId/marks',
              builder: (_, s) => MarkEntryScreen(
                examId: s.pathParameters['examId']!,
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/school-admin/gradebook/:classId',
          builder: (_, s) => ClassGradebookScreen(
            classId: s.pathParameters['classId']!,
          ),
        ),
        GoRoute(
          path: '/school-admin/fees',
          builder: (_, __) => const FeesListScreen(),
          routes: [
            GoRoute(
              path: 'student/:studentId',
              builder: (_, s) => StudentFeesDetailScreen(
                studentId: s.pathParameters['studentId']!,
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/school-admin/more',
          builder: (_, __) => const SchoolAdminMoreScreen(),
        ),
        GoRoute(
          path: '/school-admin/school-info',
          builder: (_, __) => const SchoolInfoScreen(),
        ),
        GoRoute(
          path: '/school-admin/teachers',
          builder: (_, __) => const TeachersListScreen(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, __) => const TeacherFormScreen(),
            ),
            GoRoute(
              path: ':teacherId',
              builder: (_, s) => TeacherDetailScreen(
                teacherId: s.pathParameters['teacherId']!,
              ),
              routes: [
                GoRoute(
                  path: 'edit',
                  builder: (_, s) => TeacherFormScreen(
                    teacherId: s.pathParameters['teacherId'],
                  ),
                ),
                GoRoute(
                  path: 'assignments',
                  builder: (_, s) => TeacherAssignmentsScreen(
                    teacherId: s.pathParameters['teacherId']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/school-admin/staff',
          builder: (_, __) => const StaffListScreen(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, __) => const StaffFormScreen(),
            ),
            GoRoute(
              path: ':staffId',
              builder: (_, s) =>
                  StaffDetailScreen(staffId: s.pathParameters['staffId']!),
              routes: [
                GoRoute(
                  path: 'edit',
                  builder: (_, s) => StaffFormScreen(
                    staffId: s.pathParameters['staffId'],
                  ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/school-admin/hr/attendance',
          builder: (_, __) => const FeatureGateWidget(
            featureKey: FeatureKeys.hrPayroll,
            child: HrAttendanceScreen(),
          ),
        ),
        GoRoute(
          path: '/school-admin/hr/leaves',
          builder: (_, __) => const FeatureGateWidget(
            featureKey: FeatureKeys.hrPayroll,
            child: LeaveManagementScreen(),
          ),
        ),
        GoRoute(
          path: '/school-admin/hr/payroll',
          builder: (_, __) => const FeatureGateWidget(
            featureKey: FeatureKeys.hrPayroll,
            child: PayrollScreen(),
          ),
        ),
        GoRoute(
          path: '/school-admin/hr/salary-structures',
          builder: (_, __) => const FeatureGateWidget(
            featureKey: FeatureKeys.hrPayroll,
            child: SalaryStructureScreen(),
          ),
        ),
        GoRoute(
          path: '/school-admin/admissions',
          builder: (_, __) => const AdmissionsDashboardScreen(),
        ),
        GoRoute(
          path: '/school-admin/admissions/list',
          builder: (_, s) => ApplicationsListScreen(
            initialStatus: s.extra is String ? s.extra as String : null,
          ),
        ),
        GoRoute(
          path: '/school-admin/admissions/:admissionId',
          builder: (_, s) => ApplicationDetailScreen(
            applicationId: s.pathParameters['admissionId']!,
          ),
        ),
        GoRoute(
          path: '/school-admin/academic-years',
          builder: (_, __) => const AcademicYearsScreen(),
        ),
        GoRoute(
          path: '/school-admin/library',
          builder: (_, __) => const FeatureGateWidget(
            featureKey: FeatureKeys.library,
            child: LibraryHomeScreen(),
          ),
        ),
        GoRoute(
          path: '/school-admin/library/catalog',
          builder: (_, __) => const FeatureGateWidget(
            featureKey: FeatureKeys.library,
            child: BooksCatalogScreen(),
          ),
        ),
        GoRoute(
          path: '/school-admin/library/books/new',
          builder: (_, __) => const BookFormScreen(),
        ),
        GoRoute(
          path: '/school-admin/library/books/:bookId',
          builder: (_, s) =>
              BookDetailScreen(bookId: s.pathParameters['bookId']!),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (_, s) =>
                  BookFormScreen(bookId: s.pathParameters['bookId']),
            ),
          ],
        ),
        GoRoute(
          path: '/school-admin/library/issue',
          builder: (_, s) => IssueBookScreen(
            preselectedBook: null,
          ),
        ),
        GoRoute(
          path: '/school-admin/library/return',
          builder: (_, __) => const ReturnBookScreen(),
        ),
        GoRoute(
          path: '/school-admin/library/overdue',
          builder: (_, __) => const OverdueBooksScreen(),
        ),
        GoRoute(
          path: '/school-admin/library/settings',
          builder: (_, __) => const LibrarySettingsScreen(),
        ),
        GoRoute(
          path: '/school-admin/library/borrower/:borrowerId',
          builder: (_, s) {
            final extra = s.extra as Map<String, String>?;
            return BorrowerHistoryScreen(
              borrowerId: s.pathParameters['borrowerId']!,
              borrowerType: extra?['type'] ?? 'student',
              borrowerName: extra?['name'],
            );
          },
        ),
        GoRoute(
          path: '/school-admin/payslip/:payslipId',
          builder: (_, s) {
            final extra = s.extra;
            if (extra is PayslipModel) {
              return PayslipDetailScreen(payslip: extra);
            }
            return PayslipLoaderScreen(
              payslipId: s.pathParameters['payslipId']!,
            );
          },
        ),
        GoRoute(
          path: '/school-admin/students',
          builder: (_, __) => const StudentsListScreen(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, __) => const StudentFormScreen(),
            ),
            GoRoute(
              path: 'import',
              builder: (_, __) => const StudentImportScreen(),
            ),
            GoRoute(
              path: ':studentId',
              builder: (_, s) => StudentDetailScreen(
                  studentId: s.pathParameters['studentId']!),
              routes: [
                GoRoute(
                  path: 'edit',
                  builder: (_, s) => StudentFormScreen(
                    studentId: s.pathParameters['studentId'],
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    ShellRoute(
      builder: (context, state, child) => AdminShellScreen(child: child),
      routes: [
        GoRoute(
          path: '/admin/dashboard',
          builder: (_, __) => const AdminDashboardScreen(),
        ),
        GoRoute(
          path: '/admin/etudiants',
          builder: (_, __) => const EtudiantsListScreen(),
        ),
        GoRoute(
          path: '/admin/etudiants/new',
          builder: (_, __) => const EtudiantFormScreen(),
        ),
        GoRoute(
          path: '/admin/etudiants/partis',
          builder: (_, __) => const EtudiantsPartisScreen(),
        ),
        GoRoute(
          path: '/admin/etudiants/presences',
          builder: (context, state) {
            final tab = state.uri.queryParameters['tab'] ?? 'daily';
            return PresenceAbsenceScreen(
              initialTab: tab == 'monthly' ? 1 : 0,
            );
          },
        ),
        GoRoute(
          path: '/admin/etudiants/:id',
          builder: (_, s) => EtudiantDetailScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/admin/etudiants/:id/edit',
          builder: (_, s) =>
              EtudiantFormScreen(etudiantId: s.pathParameters['id']),
        ),
        GoRoute(
          path: '/admin/enseignants',
          builder: (_, __) => const EnseignantsListScreen(),
        ),
        GoRoute(
          path: '/admin/enseignants/new',
          builder: (_, __) => const EnseignantFormScreen(),
        ),
        GoRoute(
          path: '/admin/enseignants/:id/edit',
          builder: (_, s) =>
              EnseignantFormScreen(enseignantId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/admin/enseignants/:id',
          builder: (_, s) =>
              EnseignantDetailScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/admin/niveaux-matieres',
          redirect: (_, __) => '/admin/niveaux-scolaires',
        ),
        GoRoute(
          path: '/admin/niveaux-scolaires',
          builder: (_, __) => const NiveauxScolairesScreen(),
        ),
        GoRoute(
          path: '/admin/matieres',
          builder: (_, __) => const MatieresScreen(),
          routes: [
            GoRoute(
              path: 'import',
              builder: (_, __) => const MatieresImportScreen(),
            ),
          ],
        ),
        GoRoute(
          path: '/admin/groupes',
          builder: (_, __) => const GroupesListScreen(),
        ),
        GoRoute(
          path: '/admin/groupes/new',
          builder: (_, __) => const GroupeFormScreen(),
        ),
        GoRoute(
          path: '/admin/groupes/:id/edit',
          builder: (_, s) =>
              GroupeFormScreen(groupeId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/admin/paiements',
          builder: (_, __) => const PaiementsListScreen(),
        ),
        GoRoute(
          path: '/admin/paiements/new',
          builder: (_, __) => const PaiementFormScreen(),
        ),
        GoRoute(
          path: '/admin/paiements/:etudiantId/new',
          builder: (_, s) =>
              PaiementFormScreen(etudiantId: s.pathParameters['etudiantId']!),
        ),
        GoRoute(
          path: '/admin/abonnements',
          builder: (_, __) => const AbonnementsListScreen(),
        ),
        GoRoute(
          path: '/admin/seances',
          builder: (_, __) => const SeancesListScreen(),
        ),
        GoRoute(
          path: '/admin/seances/new',
          builder: (_, __) => const SeanceFormScreen(),
        ),
        GoRoute(
          path: '/admin/seances/:id',
          builder: (_, __) => const SeancesListScreen(),
        ),
        GoRoute(
          path: '/admin/emploi-du-temps',
          builder: (_, __) => const EmploiDuTempsScreen(),
        ),
        GoRoute(
          path: '/admin/presences',
          redirect: (_, __) => '/admin/etudiants/presences',
        ),
        GoRoute(
          path: '/admin/presences/:seanceId/marquer',
          builder: (_, s) =>
              MarkPresenceScreen(seanceId: s.pathParameters['seanceId']!),
        ),
        GoRoute(
          path: '/admin/presences/rapport',
          redirect: (_, __) => '/admin/etudiants/presences?tab=monthly',
        ),
        GoRoute(
          path: '/admin/frais',
          builder: (_, __) => const FraisScreen(),
        ),
        GoRoute(
          path: '/admin/depenses',
          builder: (_, __) => const DepensesScreen(),
        ),
        GoRoute(
          path: '/admin/depenses/new',
          redirect: (_, __) => '/admin/depenses',
        ),
        GoRoute(
          path: '/admin/rapports',
          builder: (_, __) => const RapportEtudiantScreen(),
        ),
        GoRoute(
          path: '/admin/rapports/etudiant/:id',
          builder: (_, s) =>
              RapportEtudiantScreen(etudiantId: s.pathParameters['id']),
        ),
        GoRoute(
          path: '/admin/cours',
          builder: (_, __) => const CoursListScreen(),
        ),
        GoRoute(
          path: '/admin/cours/new',
          builder: (_, __) => const CoursFormScreen(),
        ),
        GoRoute(
          path: '/admin/cours/:id',
          builder: (_, s) => CoursFormScreen(coursId: s.pathParameters['id']),
        ),
        GoRoute(
          path: '/admin/formations',
          builder: (_, __) => const FormationsListScreen(),
        ),
        GoRoute(
          path: '/admin/formations/new',
          builder: (_, __) => const FormationFormScreen(),
        ),
        GoRoute(
          path: '/admin/formations/categories',
          builder: (_, __) => const CategoriesScreen(),
        ),
        GoRoute(
          path: '/admin/formations/categories/new',
          builder: (_, __) => const CategorieFormScreen(),
        ),
        GoRoute(
          path: '/admin/formations/categories/:id/edit',
          builder: (_, s) => CategorieFormScreen(id: s.pathParameters['id']),
        ),
        GoRoute(
          path: '/admin/formations/:id',
          builder: (_, s) =>
              FormationFormScreen(formationId: s.pathParameters['id']),
        ),
        GoRoute(
          path: '/admin/live-courses',
          builder: (_, __) => const LiveCoursesListScreen(),
        ),
        GoRoute(
          path: '/admin/live-courses/new',
          builder: (_, __) => const LiveCourseFormScreen(),
        ),
        GoRoute(
          path: '/admin/live-courses/:id/edit',
          builder: (_, s) =>
              LiveCourseFormScreen(courseId: s.pathParameters['id']),
        ),
        GoRoute(
          path: '/admin/packs',
          builder: (_, __) => const PacksListScreen(),
        ),
        GoRoute(
          path: '/admin/packs/new',
          builder: (_, __) => const PackFormScreen(),
        ),
        GoRoute(
          path: '/admin/packs/:id/edit',
          builder: (_, s) => PackFormScreen(packId: s.pathParameters['id']),
        ),
        GoRoute(
          path: '/admin/packs/:id',
          builder: (_, s) => PackDetailScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/admin/notifications',
          builder: (_, __) => const EnvoyerNotificationScreen(),
        ),
        GoRoute(
          path: '/admin/rappels/historique',
          builder: (_, __) => const RappelsHistoriqueScreen(),
        ),
        GoRoute(
          path: '/admin/settings',
          builder: (_, __) => const AdminSettingsScreen(),
        ),
        GoRoute(
          path: '/admin/parametres',
          builder: (_, __) => const ParametresScreen(),
        ),
        GoRoute(
          path: '/admin/parametres/app',
          builder: (_, __) => const ParametresScreen(appOnly: true),
        ),
        GoRoute(
          path: '/admin/parametres/langues',
          builder: (_, __) =>
              const ParametresScreen(appOnly: true, focusLanguages: true),
        ),
        GoRoute(
          path: '/admin/support',
          builder: (_, __) => const SupportScreen(),
        ),
      ],
    ),
    /// Teacher Web desktop dashboard — full-screen [TeacherWebLayout] (not nested in [ProfV2ShellScreen]).
    GoRoute(
      path: '/prof/web',
      builder: (_, __) => const TeacherWebDashboardScreen(),
    ),
    ShellRoute(
      builder: (context, state, child) => ProfV2ShellScreen(child: child),
      routes: [
        GoRoute(
          path: '/prof/dashboard',
          builder: (_, __) => const ProfDashboardScreen(),
        ),
        // ── Étudiants ────────────────────────────────────────────────────
        GoRoute(
          path: '/prof/etudiants',
          builder: (_, __) =>
              const prof_etudiants_list.EtudiantsListScreen(),
        ),
        GoRoute(
          path: '/prof/etudiants/new',
          builder: (_, __) =>
              const prof_etudiant_form.EtudiantFormScreen(),
        ),
        GoRoute(
          path: '/prof/etudiants/:id/edit',
          builder: (_, s) => prof_etudiant_form.EtudiantFormScreen(
              etudiantId: s.pathParameters['id']),
        ),
        // ── Groupes ──────────────────────────────────────────────────────
        GoRoute(
          path: '/prof/groupes',
          builder: (_, __) =>
              const prof_groupes.GroupesListScreen(),
        ),
        // ── Matières ─────────────────────────────────────────────────────
        GoRoute(
          path: '/prof/matieres',
          builder: (_, __) => const prof_matieres.MatieresScreen(),
        ),
        // ── Séances ──────────────────────────────────────────────────────
        GoRoute(
          path: '/prof/seances',
          builder: (_, __) =>
              const prof_seances_list.SeancesListScreen(),
        ),
        GoRoute(
          path: '/prof/seances/new',
          builder: (_, __) =>
              const prof_seance_form.SeanceFormScreen(),
        ),
        GoRoute(
          path: '/prof/seances/:id/edit',
          builder: (_, s) => prof_seance_form.SeanceFormScreen(
              seanceId: s.pathParameters['id']),
        ),
        // ── Live ─────────────────────────────────────────────────────────
        GoRoute(
          path: '/prof/live',
          builder: (_, __) =>
              const prof_live.LiveClasseScreen(),
        ),
        // ── Examens ──────────────────────────────────────────────────────
        GoRoute(
          path: '/prof/exams',
          builder: (_, __) =>
              const prof_exams_list.ExamsListScreen(),
        ),
        GoRoute(
          path: '/prof/exams/new',
          builder: (_, __) =>
              const prof_exam_form.ExamFormScreen(),
        ),
        GoRoute(
          path: '/prof/exams/:id/edit',
          builder: (_, s) => prof_exam_form.ExamFormScreen(
              examId: s.pathParameters['id']),
        ),
        GoRoute(
          path: '/prof/exams/:id/notes',
          builder: (_, s) => prof_exam_grades.ExamGradesScreen(
              examId: s.pathParameters['id']!),
        ),
        // ── Présences ────────────────────────────────────────────────────
        GoRoute(
          path: '/prof/presences',
          builder: (_, __) =>
              const prof_presences.PresencesScreen(),
        ),
        // ── Rapports ─────────────────────────────────────────────────────
        GoRoute(
          path: '/prof/rapports',
          builder: (_, __) => const prof_rapports.RapportsScreen(),
        ),
        // ── Emploi du temps ──────────────────────────────────────────────
        GoRoute(
          path: '/prof/emploi-du-temps',
          builder: (_, __) =>
              const prof_emploi.EmploiDuTempsScreen(),
        ),
        // ── Finance ──────────────────────────────────────────────────────
        GoRoute(
          path: '/prof/finance',
          builder: (_, __) => const prof_finance.FinanceScreen(),
        ),
        // ── Paramètres ───────────────────────────────────────────────────
        GoRoute(
          path: '/prof/parametres',
          builder: (_, __) =>
              const prof_parametres.ParametresScreen(),
        ),
        // ── Paiements (legacy) ───────────────────────────────────────────
        GoRoute(
          path: '/prof/paiements',
          builder: (_, __) => const ProfPaiementsScreen(),
        ),
      ],
    ),
    ShellRoute(
      builder: (context, state, child) => EtudiantV2ShellScreen(child: child),
      routes: [
        GoRoute(
          path: '/etudiant/dashboard',
          redirect: (_, __) => '/student/home',
        ),
        GoRoute(
          path: '/etudiant/seances',
          builder: (_, __) => const EtudiantMesSeancesScreen(),
        ),
        GoRoute(
          path: '/etudiant/paiements',
          builder: (_, __) => const EtudiantMesPaiementsScreen(),
        ),
        GoRoute(
          path: '/etudiant/presences',
          builder: (_, __) => const EtudiantMesPresencesScreen(),
        ),
        GoRoute(
          path: '/etudiant/rapports',
          builder: (_, __) => const EtudiantMesRapportsScreen(),
        ),
        GoRoute(
          path: '/etudiant/formations',
          builder: (_, __) => const EtudiantMesFormationsScreen(),
        ),
        GoRoute(
          path: '/etudiant/notifications',
          builder: (_, __) => const EtudiantMesNotificationsScreen(),
        ),
        GoRoute(
          path: '/etudiant/packs',
          builder: (_, __) => const MesPacksScreen(),
        ),
        GoRoute(
          path: '/etudiant/catalogue',
          builder: (_, __) => const CatalogueScreen(),
        ),
        GoRoute(
          path: '/etudiant/live',
          builder: (_, __) => const LiveCoursesScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/etudiant/live/:courseId',
      builder: (_, s) =>
          LivePlayerScreen(courseId: s.pathParameters['courseId']!),
    ),
    GoRoute(
      path: '/student/live/:sessionId',
      builder: (_, s) {
        final id =
            int.tryParse(s.pathParameters['sessionId'] ?? '') ?? 0;
        final extra = s.extra;
        var subject = '';
        var teacher = '';
        var title = '';
        if (extra is Map) {
          subject = '${extra['subject'] ?? ''}'.trim();
          teacher = '${extra['teacher'] ?? ''}'.trim();
          title = '${extra['title'] ?? ''}'.trim();
        }
        return StudentLivePlayerScreen(
          sessionId: id,
          subjectLabel: subject,
          teacherName: teacher,
          title: title,
        );
      },
    ),
    GoRoute(
      path: '/prof/live/:courseId',
      builder: (_, s) =>
          LivePlayerScreen(courseId: s.pathParameters['courseId']!),
    ),
    ShellRoute(
      builder: (context, state, child) {
        return ProfWorkspaceScaffold(
          roleKey: 'teacher',
          paths: const [
            '/teacher/dashboard',
            '/teacher/timetable',
            '/teacher/exams',
            '/teacher/chat',
            '/teacher/more',
          ],
          navKeys: const [
            'nav.dashboard',
            'nav.timetable',
            'nav.exams',
            'nav.chat',
            'nav.more',
          ],
          icons: const [
            Icons.dashboard_outlined,
            Icons.calendar_month_outlined,
            Icons.edit_note,
            Icons.chat_bubble_outline,
            Icons.menu,
          ],
          child: child,
        );
      },
      routes: [
        GoRoute(
          path: '/teacher/dashboard',
          builder: (_, __) => const TeacherHomePage(),
        ),
        GoRoute(
          path: '/teacher/timetable',
          builder: (_, __) =>
              const TimetableScreen(audience: TimetableAudience.teacher),
        ),
        GoRoute(
          path: '/teacher/attendance',
          builder: (_, s) => MarkAttendanceScreen(
            initialClassId: s.uri.queryParameters['classId'],
          ),
        ),
        GoRoute(
          path: '/teacher/attendance/history',
          builder: (_, __) => const AttendanceHistoryScreen(),
        ),
        GoRoute(
          path: '/teacher/exams',
          builder: (_, __) => const ExamsListScreen(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, __) => const ExamFormScreen(),
            ),
            GoRoute(
              path: ':examId/marks',
              builder: (_, s) => MarkEntryScreen(
                examId: s.pathParameters['examId']!,
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/teacher/gradebook/:classId',
          builder: (_, s) => ClassGradebookScreen(
            classId: s.pathParameters['classId']!,
          ),
        ),
        GoRoute(
          path: '/teacher/chat',
          builder: (_, __) => const ChatsListScreen(),
        ),
        GoRoute(
          path: '/teacher/more',
          builder: (_, __) => const TeacherMoreScreen(),
        ),
        GoRoute(
          path: '/teacher/portal',
          builder: (_, __) => const TeacherPortalScreen(),
        ),
        GoRoute(
          path: '/teacher/leave',
          builder: (_, __) => const LeaveRequestScreen(),
        ),
        GoRoute(
          path: '/teacher/payslips',
          builder: (_, __) => const StaffPortalScreen(),
        ),
        GoRoute(
          path: '/teacher/payslip/:payslipId',
          builder: (_, s) {
            final extra = s.extra;
            if (extra is PayslipModel) {
              return PayslipDetailScreen(payslip: extra);
            }
            return PayslipLoaderScreen(
              payslipId: s.pathParameters['payslipId']!,
            );
          },
        ),
        GoRoute(
          path: '/teacher/students',
          builder: (_, __) => const StudentsListScreen(),
          routes: [
            GoRoute(
              path: ':studentId',
              builder: (_, s) => StudentDetailScreen(
                  studentId: s.pathParameters['studentId']!),
            ),
          ],
        ),
        // ── SmartClass (teacher) ──────────────────────────────────────────
        GoRoute(
          path: '/teacher/classroom',
          builder: (_, __) => ChangeNotifierProvider.value(
            value: locator<ClassroomProvider>(),
            child: const ClassroomHubScreen(),
          ),
        ),
        GoRoute(
          path: '/teacher/classroom-viewer/:lessonId',
          builder: (_, s) => ChangeNotifierProvider.value(
            value: locator<ClassroomProvider>(),
            child: ClassroomViewerScreen(
                lessonId: s.pathParameters['lessonId']!),
          ),
        ),
        GoRoute(
          path: '/teacher/reports-export',
          builder: (_, __) => const ReportsExportScreen(),
        ),
        GoRoute(
          path: '/teacher/analytics',
          builder: (_, __) => const TeacherAnalyticsScreen(),
        ),
        GoRoute(
          path: '/teacher/live',
          builder: (_, __) => const TeacherLiveScreen(),
        ),
        GoRoute(
          path: '/teacher/subjects',
          builder: (_, __) => const TeacherSubjectsScreen(),
        ),
      ],
    ),
    // Staff self-service portal
    ShellRoute(
      builder: (context, state, child) {
        return ProfWorkspaceScaffold(
          roleKey: 'staff',
          paths: const [
            '/staff/portal',
            '/staff/leave',
          ],
          navKeys: const [
            'nav.dashboard',
            'hr.leave.title',
          ],
          icons: const [
            Icons.badge_outlined,
            Icons.event_busy_outlined,
          ],
          child: child,
        );
      },
      routes: [
        GoRoute(
          path: '/staff/portal',
          builder: (_, __) => const StaffPortalScreen(),
        ),
        GoRoute(
          path: '/staff/leave',
          builder: (_, __) => const LeaveRequestScreen(),
        ),
        GoRoute(
          path: '/staff/payslip/:payslipId',
          builder: (_, s) {
            final extra = s.extra;
            if (extra is PayslipModel) {
              return PayslipDetailScreen(payslip: extra);
            }
            return PayslipLoaderScreen(
              payslipId: s.pathParameters['payslipId']!,
            );
          },
        ),
      ],
    ),
    ShellRoute(
      builder: (context, state, child) {
        return ProfWorkspaceScaffold(
          roleKey: 'student',
          paths: const [
            '/student/dashboard',
            '/student/courses',
            '/student/timetable',
            '/student/grades',
            '/student/chat',
          ],
          navKeys: const [
            'nav.dashboard',
            'nav.courses',
            'nav.timetable',
            'nav.grades',
            'nav.chat',
          ],
          icons: const [
            Icons.dashboard_outlined,
            Icons.menu_book_outlined,
            Icons.calendar_month_outlined,
            Icons.bar_chart,
            Icons.chat_bubble_outline,
          ],
          child: child,
        );
      },
      routes: [
        GoRoute(
          path: '/student/dashboard',
          builder: (_, __) => const StudentHomePage(),
        ),
        GoRoute(
          path: '/student/courses',
          builder: (_, __) => const StudentCoursesScreen(),
        ),
        GoRoute(
          path: '/student/timetable',
          builder: (_, __) =>
              const TimetableScreen(audience: TimetableAudience.student),
        ),
        GoRoute(
          path: '/student/chat',
          builder: (_, __) => const ChatsListScreen(),
        ),
        GoRoute(
          path: '/student/live',
          builder: (_, __) => const StudentLiveScreen(),
        ),
        GoRoute(
          path: '/student/library',
          builder: (_, __) => BorrowerHistoryScreen(
            borrowerId: locator<AuthProvider>().user?.id ?? '',
            borrowerType: 'student',
            borrowerName: locator<AuthProvider>().user?.name,
          ),
        ),
        // ── SmartClass (student) ──────────────────────────────────────────
        GoRoute(
          path: '/student/progress',
          builder: (_, __) => const StudentProgressScreen(),
        ),
        GoRoute(
          path: '/student/classroom',
          builder: (_, __) => ChangeNotifierProvider.value(
            value: locator<ClassroomProvider>(),
            child: const ClassroomHubScreen(),
          ),
        ),
        GoRoute(
          path: '/student/classroom-viewer/:lessonId',
          builder: (_, s) => ChangeNotifierProvider.value(
            value: locator<ClassroomProvider>(),
            child: ClassroomViewerScreen(
                lessonId: s.pathParameters['lessonId']!),
          ),
        ),
      ],
    ),
    ShellRoute(
      builder: (context, state, child) => ParentShell(child: child),
      routes: [
        GoRoute(
          path: '/parent/home',
          builder: (_, __) => const ParentHomeScreen(),
        ),
        GoRoute(
          path: '/parent/progress',
          builder: (_, __) => const ParentProgressScreen(),
        ),
        GoRoute(
          path: '/parent/messages/:conversationId',
          builder: (_, s) {
            final id =
                int.tryParse(s.pathParameters['conversationId'] ?? '') ?? 0;
            return ParentChatScreen(conversationId: id);
          },
        ),
        GoRoute(
          path: '/parent/messages',
          builder: (_, __) => const ParentMessagesScreen(),
        ),
        GoRoute(
          path: '/parent/profile',
          builder: (_, __) => const ParentProfileScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/parent/dashboard',
      redirect: (_, __) => '/parent/home',
    ),
  ];
}

/// GoRouter for the ProfExcellent mini-app (nested `MaterialApp.router`).
class ProfGoRouter {
  ProfGoRouter(this._auth);

  final AuthProvider _auth;

  static String _initialProfLocation() {
    final uri = browserUriForRouting();
    final defaultRoot = AppConfig.forceCentreAdminV2
        ? '/admin/dashboard'
        : '/admin/platform/dashboard';
    // Native mobile/desktop: Uri.base is `file:` — start at splash, not admin shell.
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      return '/splash';
    }
    final basePath = normalizeBrowserRoutePath(uri);
    debugPrint(
      '[_initialProfLocation] fragment="${uri.fragment}" route=$basePath',
    );
    final fromLegacyBookmark = _legacySuperAdminBookmarkRedirect(basePath);
    if (fromLegacyBookmark != null) {
      return fromLegacyBookmark;
    }
    if (AppConfig.forceCentreAdminV2 &&
        (basePath == '/admin/platform' ||
            basePath == '/admin/platform/' ||
            basePath == '/admin/platform/dashboard')) {
      return '/admin/dashboard';
    }
    // Preserve deep links for all top-level route namespaces used by this router.
    // (Previously `/prof/*` and `/admin/*` fell through to [defaultRoot], so cold
    // loads like `/#/prof/web` never matched [initialLocation] → blank / wrong UI.)
    if (basePath.startsWith('/admin/platform') ||
        basePath.startsWith('/admin/lms') ||
        basePath.startsWith('/school-admin') ||
        basePath.startsWith('/admin') ||
        basePath.startsWith('/prof') ||
        basePath.startsWith('/etudiant') ||
        basePath.startsWith('/teacher') ||
        basePath.startsWith('/student') ||
        basePath.startsWith('/parent') ||
        basePath.startsWith('/staff')) {
      return basePath;
    }
    if (basePath == '/login' ||
        basePath == '/forgot-password' ||
        basePath == '/splash') {
      return basePath;
    }
    if (AppConfig.forceCentreAdminV2 && (basePath == '/' || basePath.isEmpty)) {
      return '/admin/dashboard';
    }
    return defaultRoot;
  }

  late final GoRouter router = GoRouter(
    navigatorKey: profNavigatorKey,
    initialLocation: _initialProfLocation(),
    refreshListenable: _auth,
    redirect: _normalizeLeadingSlashesRedirect,
    errorBuilder: (context, state) {
      final location = state.uri.toString();
      return Scaffold(
        body: Center(
          child: Text('Route error: $location'),
        ),
      );
    },
    routes: _profRoutes(),
  );
}
