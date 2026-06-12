import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/providers/theme_provider.dart';
import 'package:profexcellent/core/router/app_router.dart';
import 'package:profexcellent/core/theme/app_theme.dart';
import 'package:profexcellent/features/shared/attendance/providers/attendance_provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';
import 'package:profexcellent/features/shared/teachers/providers/teacher_provider.dart';
import 'package:profexcellent/features/shared/timetable/providers/timetable_provider.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';
import 'package:profexcellent/features/shared/admissions/providers/admissions_provider.dart';
import 'package:profexcellent/features/shared/library/providers/library_provider.dart';
import 'package:profexcellent/features/shared/chat/providers/chat_provider.dart';
import 'package:profexcellent/features/notifications/providers/notification_provider.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';
import 'package:profexcellent/features/shared/subscriptions/providers/subscription_provider.dart';
import 'package:profexcellent/features/admin/super_admin/providers/super_admin_provider.dart';
import 'package:profexcellent/features/admin/super_admin/lms/providers/lms_admin_provider.dart';
import 'package:profexcellent/features/shared/analytics/providers/analytics_provider.dart';
import 'package:profexcellent/features/shared/fees/providers/fees_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/etudiants_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/enseignants_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/groupes_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/paiements_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/paie_enseignant_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/abonnements_scolaires_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/seances_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/presences_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/depenses_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/rapports_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/statistiques_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/formation_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/categories_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/pack_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/notification_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/centre_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/export_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/rappel_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/live_courses/providers/live_course_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/student/controllers/etudiant_v2_provider.dart';
import 'package:profexcellent/features/student/controllers/student_dashboard_controller.dart';
import 'package:profexcellent/features/student/controllers/student_live_controller.dart';
import 'package:profexcellent/features/student/controllers/student_lessons_controller.dart';
import 'package:profexcellent/features/student/controllers/student_homework_controller.dart';
import 'package:profexcellent/features/student/controllers/student_grades_controller.dart';
import 'package:profexcellent/features/student/controllers/student_attendance_controller.dart';
import 'package:profexcellent/features/student/controllers/student_messages_controller.dart';
import 'package:profexcellent/features/parent/controllers/parent_controller.dart';
import 'package:profexcellent/features/parent/controllers/parent_messages_controller.dart';
import 'package:profexcellent/features/notifications/notification_handler.dart';
import 'package:profexcellent/locator.dart';

/// Nested ProfExcellent app (GoRouter) — open from LMS via [Navigator.push].
///
/// Builds a fresh [ProfGoRouter] when this subtree mounts so [initialLocation]
/// matches the browser URL (singleton DI had a stale router / wrong cold start).
class ProfExcellentEntry extends StatefulWidget {
  const ProfExcellentEntry({super.key});

  @override
  State<ProfExcellentEntry> createState() => _ProfExcellentEntryState();
}

class _ProfExcellentEntryState extends State<ProfExcellentEntry> {
  late final ProfGoRouter _profRouter =
      ProfGoRouter(locator<AuthProvider>());

  @override
  void initState() {
    super.initState();
    activeProfGoRouter = _profRouter.router;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      consumePendingProfFcmInitialMessage();
    });
  }

  @override
  void dispose() {
    if (identical(activeProfGoRouter, _profRouter.router)) {
      activeProfGoRouter = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: locator<AuthProvider>()),
        ChangeNotifierProvider.value(value: locator<StudentProvider>()),
        ChangeNotifierProvider.value(value: locator<TimetableProvider>()),
        ChangeNotifierProvider.value(value: locator<AttendanceProvider>()),
        ChangeNotifierProvider.value(value: locator<ExamProvider>()),
        ChangeNotifierProvider.value(value: locator<TeacherProvider>()),
        ChangeNotifierProvider.value(value: locator<HrProvider>()),
        ChangeNotifierProvider.value(value: locator<AdmissionsProvider>()),
        ChangeNotifierProvider.value(value: locator<LibraryProvider>()),
        ChangeNotifierProvider.value(value: locator<ChatProvider>()),
        ChangeNotifierProvider.value(value: locator<NotificationProvider>()),
        ChangeNotifierProvider.value(value: locator<InventoryProvider>()),
        ChangeNotifierProvider.value(value: locator<SubscriptionProvider>()),
        ChangeNotifierProvider.value(value: locator<SuperAdminProvider>()),
        ChangeNotifierProvider.value(value: locator<LmsAdminProvider>()),
        ChangeNotifierProvider.value(value: locator<AnalyticsProvider>()),
        ChangeNotifierProvider.value(value: locator<FeesProvider>()),
        ChangeNotifierProvider.value(value: locator<EtudiantsV2Provider>()),
        ChangeNotifierProvider.value(value: locator<EnseignantsV2Provider>()),
        ChangeNotifierProvider.value(value: locator<GroupesV2Provider>()),
        ChangeNotifierProvider.value(value: locator<PaiementsV2Provider>()),
        ChangeNotifierProvider.value(
            value: locator<PaieEnseignantV2Provider>()),
        ChangeNotifierProvider.value(
          value: locator<AbonnementsScolairesV2Provider>(),
        ),
        ChangeNotifierProvider.value(value: locator<SeancesV2Provider>()),
        ChangeNotifierProvider.value(value: locator<PresencesV2Provider>()),
        ChangeNotifierProvider.value(value: locator<DepensesV2Provider>()),
        ChangeNotifierProvider.value(value: locator<RapportsV2Provider>()),
        ChangeNotifierProvider.value(value: locator<StatistiquesV2Provider>()),
        ChangeNotifierProvider.value(value: locator<FormationV2Provider>()),
        ChangeNotifierProvider.value(value: locator<CategoriesV2Provider>()),
        ChangeNotifierProvider.value(value: locator<PackV2Provider>()),
        ChangeNotifierProvider.value(value: locator<NotificationV2Provider>()),
        ChangeNotifierProvider.value(value: locator<CentreV2Provider>()),
        ChangeNotifierProvider.value(value: locator<ExportV2Provider>()),
        ChangeNotifierProvider.value(value: locator<RappelV2Provider>()),
        ChangeNotifierProvider.value(value: locator<LiveCourseProvider>()),
        ChangeNotifierProvider.value(value: locator<ProfV2Provider>()),
        ChangeNotifierProvider.value(value: locator<EtudiantV2Provider>()),
        ChangeNotifierProvider.value(
            value: locator<StudentDashboardController>()),
        ChangeNotifierProvider.value(
            value: locator<StudentLessonsController>()),
        ChangeNotifierProvider.value(
            value: locator<StudentHomeworkController>()),
        ChangeNotifierProvider.value(
            value: locator<StudentGradesController>()),
        ChangeNotifierProvider.value(
            value: locator<StudentAttendanceController>()),
        ChangeNotifierProvider.value(
            value: locator<StudentMessagesController>()),
        ChangeNotifierProvider.value(value: locator<ParentController>()),
        ChangeNotifierProvider.value(
            value: locator<ParentMessagesController>()),
        ChangeNotifierProvider.value(value: locator<StudentLiveController>()),
        ChangeNotifierProvider.value(value: locator<AdminThemeProvider>()),
      ],
      child: Consumer<AdminThemeProvider>(
        builder: (context, adminTheme, _) {
          return MaterialApp.router(
            routerConfig: _profRouter.router,
            theme: AppTheme.lightTheme(),
            darkTheme: AppTheme.darkTheme(),
            themeMode: adminTheme.mode,
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: [
              ...context.localizationDelegates,
              FlutterQuillLocalizations.delegate,
            ],
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}
