import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/core/network/prof_school_api_dio.dart';
import 'package:profexcellent/core/providers/theme_provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:profexcellent/core/tenant/school_tenant_context.dart';
import 'package:profexcellent/legacy/app/providers/app_language_provider.dart';
import 'package:profexcellent/legacy/app/providers/drawer_provider.dart';
import 'package:profexcellent/legacy/app/providers/home_provider.dart';
import 'package:profexcellent/common/data/app_language.dart';
import 'package:profexcellent/features/auth/data/repositories/auth_repository.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/attendance/data/repositories/attendance_repository.dart';
import 'package:profexcellent/features/shared/attendance/providers/attendance_provider.dart';
import 'package:profexcellent/features/shared/exams/data/repositories/exam_repository.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';
import 'package:profexcellent/features/shared/students/data/repositories/student_repository.dart';
import 'package:profexcellent/features/shared/students/data/student_local_cache.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';
import 'package:profexcellent/features/shared/teachers/data/repositories/teacher_repository.dart';
import 'package:profexcellent/features/shared/teachers/providers/teacher_provider.dart';
import 'package:profexcellent/features/shared/hr/data/repositories/hr_repository.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';
import 'package:profexcellent/features/shared/admissions/data/repositories/admissions_repository.dart';
import 'package:profexcellent/features/shared/admissions/providers/admissions_provider.dart';
import 'package:profexcellent/features/shared/library/data/repositories/library_repository.dart';
import 'package:profexcellent/features/shared/library/providers/library_provider.dart';
import 'package:profexcellent/features/shared/chat/data/repositories/chat_repository.dart';
import 'package:profexcellent/features/shared/chat/providers/chat_provider.dart';
import 'package:profexcellent/features/notifications/data/repositories/notification_repository.dart';
import 'package:profexcellent/features/notifications/providers/notification_provider.dart';
import 'package:profexcellent/features/notifications/services/fcm_service.dart';
import 'package:profexcellent/features/shared/inventory/data/repositories/inventory_repository.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';
import 'package:profexcellent/features/shared/subscriptions/data/repositories/subscription_repository.dart';
import 'package:profexcellent/features/shared/subscriptions/providers/subscription_provider.dart';
import 'package:profexcellent/features/admin/super_admin/data/repositories/super_admin_repository.dart';
import 'package:profexcellent/features/admin/super_admin/providers/super_admin_provider.dart';
import 'package:profexcellent/features/admin/super_admin/lms/providers/lms_admin_provider.dart';
import 'package:profexcellent/features/shared/analytics/data/repositories/analytics_repository.dart';
import 'package:profexcellent/features/shared/analytics/providers/analytics_provider.dart';
import 'package:profexcellent/features/shared/fees/data/repositories/fees_repository.dart';
import 'package:profexcellent/features/shared/fees/providers/fees_provider.dart';
import 'package:profexcellent/features/shared/payments/payment_service.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/etudiants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/enseignants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/groupes_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/paiements_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/paie_enseignant_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/abonnements_scolaires_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/etudiants_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/enseignants_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/groupes_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/paiements_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/paie_enseignant_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/abonnements_scolaires_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/seances_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/presences_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/depenses_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/rapports_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/statistiques_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/formation_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/formation_categories_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/pack_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/notification_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/centre_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/export_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/rappel_v2_repository.dart';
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
import 'package:profexcellent/features/admin/admin_v2/live_courses/data/repositories/live_course_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/live_courses/providers/live_course_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/data/prof_v2_repository.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/student/services/etudiant_v2_repository.dart';
import 'package:profexcellent/features/student/services/student_dashboard_service.dart';
import 'package:profexcellent/features/student/controllers/etudiant_v2_provider.dart';
import 'package:profexcellent/features/student/controllers/student_dashboard_controller.dart';
import 'package:profexcellent/features/student/controllers/student_live_controller.dart';
import 'package:profexcellent/features/student/controllers/student_lessons_controller.dart';
import 'package:profexcellent/features/student/controllers/student_homework_controller.dart';
import 'package:profexcellent/features/student/controllers/student_grades_controller.dart';
import 'package:profexcellent/features/student/controllers/student_attendance_controller.dart';
import 'package:profexcellent/features/student/controllers/student_messages_controller.dart';
import 'package:profexcellent/features/student/services/student_live_service.dart';
import 'package:profexcellent/features/student/services/student_lessons_service.dart';
import 'package:profexcellent/features/student/services/student_homework_service.dart';
import 'package:profexcellent/features/student/services/student_grades_service.dart';
import 'package:profexcellent/features/student/services/student_attendance_service.dart';
import 'package:profexcellent/features/student/services/student_messages_service.dart';
import 'package:profexcellent/features/parent/services/parent_service.dart';
import 'package:profexcellent/features/parent/services/parent_messages_service.dart';
import 'package:profexcellent/features/parent/controllers/parent_controller.dart';
import 'package:profexcellent/features/parent/controllers/parent_messages_controller.dart';
import 'package:profexcellent/features/shared/timetable/data/repositories/timetable_repository.dart';
import 'package:profexcellent/features/shared/timetable/providers/timetable_provider.dart';
import 'package:profexcellent/features/shared/classroom/data/repositories/classroom_repository.dart';
import 'package:profexcellent/features/shared/classroom/providers/classroom_provider.dart';
import 'legacy/app/providers/filter_course_provider.dart';
import 'legacy/app/providers/page_provider.dart';
import 'legacy/app/providers/providers_provider.dart';
import 'legacy/app/providers/user_provider.dart';
import 'common/utils/currency_utils.dart';

GetIt locator = GetIt.instance;

locatorSetup() async {
  locator.registerSingleton<SchoolTenantContext>(SchoolTenantContext());

  final legacyDio = Dio();
  legacyDio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) {
      final id = locator<SchoolTenantContext>().schoolId;
      if (id != null && id.isNotEmpty) {
        options.headers['x-school-id'] = id;
      }
      handler.next(options);
    },
  ));
  locator.registerSingleton<Dio>(legacyDio);

  locator.registerSingleton<ProfSchoolApiClient>(
    ProfSchoolApiClient(createProfSchoolApiDio()),
  );

  locator.registerSingleton<AppLanguage>(AppLanguage());
  locator.registerSingleton<CurrencyUtils>(CurrencyUtils());
  // locator.registerSingleton<AdvancedDrawerController>(AdvancedDrawerController());

  // Providers
  locator.registerSingleton<AppLanguageProvider>(AppLanguageProvider());
  locator.registerSingleton<PageProvider>(PageProvider());
  locator.registerSingleton<FilterCourseProvider>(FilterCourseProvider());
  locator.registerSingleton<ProvidersProvider>(ProvidersProvider());
  locator.registerSingleton<UserProvider>(UserProvider());
  locator.registerSingleton<DrawerProvider>(DrawerProvider());
  locator.registerSingleton<HomeProvider>(HomeProvider());
  locator.registerSingleton<ThemeProvider>(ThemeProvider());
  locator.registerSingleton<AdminThemeProvider>(AdminThemeProvider());

  locator.registerLazySingleton<AuthRepository>(
    () => AuthRepository(Hive.box(AuthRepository.hiveBoxName)),
  );
  locator.registerLazySingleton<AuthProvider>(
    () => AuthProvider(locator<AuthRepository>()),
  );
  locator.registerLazySingleton<StudentLocalCache>(
    () => StudentLocalCache(Hive.box<String>(StudentLocalCache.boxName)),
  );
  locator.registerLazySingleton<StudentRepository>(
    () => StudentRepository(locator<StudentLocalCache>()),
  );
  locator.registerLazySingleton<StudentProvider>(
    () => StudentProvider(locator<StudentRepository>()),
  );
  locator
      .registerLazySingleton<TimetableRepository>(() => TimetableRepository());
  locator.registerLazySingleton<TimetableProvider>(
    () => TimetableProvider(locator<TimetableRepository>()),
  );
  locator.registerLazySingleton<AttendanceRepository>(
      () => AttendanceRepository());
  locator.registerLazySingleton<AttendanceProvider>(
    () => AttendanceProvider(locator<AttendanceRepository>()),
  );
  locator.registerLazySingleton<ExamRepository>(() => ExamRepository());
  locator.registerLazySingleton<ExamProvider>(
    () => ExamProvider(locator<ExamRepository>()),
  );
  locator.registerLazySingleton<TeacherRepository>(() => TeacherRepository());
  locator.registerLazySingleton<TeacherProvider>(
    () => TeacherProvider(locator<TeacherRepository>()),
  );
  locator.registerLazySingleton<HrRepository>(() => HrRepository());
  locator.registerLazySingleton<HrProvider>(
    () => HrProvider(locator<HrRepository>()),
  );
  locator.registerLazySingleton<AdmissionsRepository>(
    () => AdmissionsRepository(),
  );
  locator.registerLazySingleton<AdmissionsProvider>(
    () => AdmissionsProvider(locator<AdmissionsRepository>()),
  );
  locator.registerLazySingleton<LibraryRepository>(
    () => LibraryRepository(),
  );
  locator.registerLazySingleton<LibraryProvider>(
    () => LibraryProvider(locator<LibraryRepository>()),
  );
  locator.registerLazySingleton<ChatRepository>(
    () => ChatRepository(),
  );
  locator.registerLazySingleton<ChatProvider>(
    () => ChatProvider(locator<ChatRepository>()),
  );
  locator.registerLazySingleton<NotificationRepository>(
    () => NotificationRepository(),
  );
  locator.registerLazySingleton<NotificationProvider>(
    () => NotificationProvider(locator<NotificationRepository>()),
  );
  locator.registerSingleton<FcmService>(
    FcmService(locator<NotificationRepository>()),
  );
  locator.registerLazySingleton<InventoryRepository>(
    () => InventoryRepository(),
  );
  locator.registerLazySingleton<InventoryProvider>(
    () => InventoryProvider(locator<InventoryRepository>()),
  );
  locator.registerLazySingleton<SubscriptionRepository>(
    () => SubscriptionRepository(),
  );
  locator.registerLazySingleton<SubscriptionProvider>(
    () => SubscriptionProvider(locator<SubscriptionRepository>()),
  );
  locator.registerLazySingleton<SuperAdminRepository>(
    () => SuperAdminRepository(),
  );
  locator.registerLazySingleton<SuperAdminProvider>(
    () => SuperAdminProvider(locator<SuperAdminRepository>()),
  );
  locator.registerLazySingleton<LmsAdminProvider>(() => LmsAdminProvider());
  locator.registerLazySingleton<AnalyticsRepository>(
    () => AnalyticsRepository(),
  );
  locator.registerLazySingleton<AnalyticsProvider>(
    () => AnalyticsProvider(locator<AnalyticsRepository>()),
  );
  locator.registerLazySingleton<FeesRepository>(
    () => FeesRepository(),
  );
  locator.registerLazySingleton<FeesProvider>(
    () => FeesProvider(locator<FeesRepository>()),
  );
  locator.registerLazySingleton<PaymentService>(() => NoOpPaymentService());
  locator.registerLazySingleton<EtudiantsV2Repository>(
    () => EtudiantsV2Repository(),
  );
  locator.registerLazySingleton<EnseignantsV2Repository>(
    () => EnseignantsV2Repository(),
  );
  locator.registerLazySingleton<GroupesV2Repository>(
    () => GroupesV2Repository(),
  );
  locator.registerLazySingleton<PaiementsV2Repository>(
    () => PaiementsV2Repository(),
  );
  locator.registerLazySingleton<PaieEnseignantV2Repository>(
    () => PaieEnseignantV2Repository(),
  );
  locator.registerLazySingleton<AbonnementsScolairesV2Repository>(
    () => AbonnementsScolairesV2Repository(),
  );
  locator.registerLazySingleton<EtudiantsV2Provider>(
    () => EtudiantsV2Provider(locator<EtudiantsV2Repository>()),
  );
  locator.registerLazySingleton<EnseignantsV2Provider>(
    () => EnseignantsV2Provider(locator<EnseignantsV2Repository>()),
  );
  locator.registerLazySingleton<GroupesV2Provider>(
    () => GroupesV2Provider(locator<GroupesV2Repository>()),
  );
  locator.registerLazySingleton<PaiementsV2Provider>(
    () => PaiementsV2Provider(locator<PaiementsV2Repository>()),
  );
  locator.registerLazySingleton<PaieEnseignantV2Provider>(
    () => PaieEnseignantV2Provider(locator<PaieEnseignantV2Repository>()),
  );
  locator.registerLazySingleton<AbonnementsScolairesV2Provider>(
    () => AbonnementsScolairesV2Provider(
      locator<AbonnementsScolairesV2Repository>(),
    ),
  );
  locator.registerLazySingleton<SeancesV2Repository>(
    () => SeancesV2Repository(),
  );
  locator.registerLazySingleton<PresencesV2Repository>(
    () => PresencesV2Repository(),
  );
  locator.registerLazySingleton<DepensesV2Repository>(
    () => DepensesV2Repository(),
  );
  locator.registerLazySingleton<RapportsV2Repository>(
    () => RapportsV2Repository(),
  );
  locator.registerLazySingleton<StatistiquesV2Repository>(
    () => StatistiquesV2Repository(),
  );
  locator.registerLazySingleton<FormationV2Repository>(
    () => FormationV2Repository(),
  );
  locator.registerLazySingleton<FormationCategoriesV2Repository>(
    () => FormationCategoriesV2Repository(),
  );
  locator.registerLazySingleton<PackV2Repository>(
    () => PackV2Repository(),
  );
  locator.registerLazySingleton<NotificationV2Repository>(
    () => NotificationV2Repository(),
  );
  locator.registerLazySingleton<CentreV2Repository>(
    () => CentreV2Repository(),
  );
  locator.registerLazySingleton<ExportV2Repository>(
    () => ExportV2Repository(),
  );
  locator.registerLazySingleton<RappelV2Repository>(
    () => RappelV2Repository(),
  );
  locator.registerLazySingleton<SeancesV2Provider>(
    () => SeancesV2Provider(locator<SeancesV2Repository>()),
  );
  locator.registerLazySingleton<PresencesV2Provider>(
    () => PresencesV2Provider(locator<PresencesV2Repository>()),
  );
  locator.registerLazySingleton<DepensesV2Provider>(
    () => DepensesV2Provider(locator<DepensesV2Repository>()),
  );
  locator.registerLazySingleton<RapportsV2Provider>(
    () => RapportsV2Provider(locator<RapportsV2Repository>()),
  );
  locator.registerLazySingleton<StatistiquesV2Provider>(
    () => StatistiquesV2Provider(locator<StatistiquesV2Repository>()),
  );
  locator.registerLazySingleton<FormationV2Provider>(
    () => FormationV2Provider(locator<FormationV2Repository>()),
  );
  locator.registerLazySingleton<CategoriesV2Provider>(
    () => CategoriesV2Provider(locator<FormationCategoriesV2Repository>()),
  );
  locator.registerLazySingleton<PackV2Provider>(
    () => PackV2Provider(locator<PackV2Repository>()),
  );
  locator.registerLazySingleton<NotificationV2Provider>(
    () => NotificationV2Provider(locator<NotificationV2Repository>()),
  );
  locator.registerLazySingleton<CentreV2Provider>(
    () => CentreV2Provider(locator<CentreV2Repository>()),
  );
  locator.registerLazySingleton<ExportV2Provider>(
    () => ExportV2Provider(locator<ExportV2Repository>()),
  );
  locator.registerLazySingleton<RappelV2Provider>(
    () => RappelV2Provider(locator<RappelV2Repository>()),
  );
  locator.registerLazySingleton<LiveCourseRepository>(
    () => LiveCourseRepository(),
  );
  locator.registerLazySingleton<LiveCourseProvider>(
    () => LiveCourseProvider(locator<LiveCourseRepository>()),
  );
  locator.registerLazySingleton<ProfV2Repository>(() => ProfV2Repository());
  locator.registerLazySingleton<ProfV2Provider>(
    () => ProfV2Provider(locator<ProfV2Repository>()),
  );
  locator.registerLazySingleton<EtudiantV2Repository>(
    () => EtudiantV2Repository(),
  );
  locator.registerLazySingleton<EtudiantV2Provider>(
    () => EtudiantV2Provider(locator<EtudiantV2Repository>()),
  );
  locator.registerLazySingleton<StudentDashboardService>(
    () => StudentDashboardService(),
  );
  locator.registerLazySingleton<StudentDashboardController>(
    () => StudentDashboardController(locator<StudentDashboardService>()),
  );
  locator.registerLazySingleton<StudentLessonsService>(
    () => StudentLessonsService(),
  );
  locator.registerLazySingleton<StudentLessonsController>(
    () => StudentLessonsController(locator<StudentLessonsService>()),
  );
  locator.registerLazySingleton<StudentLiveService>(() => StudentLiveService());
  locator.registerLazySingleton<StudentLiveController>(
    () => StudentLiveController(locator<StudentLiveService>()),
  );
  locator.registerLazySingleton<StudentHomeworkService>(
    () => StudentHomeworkService(),
  );
  locator.registerLazySingleton<StudentHomeworkController>(
    () => StudentHomeworkController(locator<StudentHomeworkService>()),
  );
  locator.registerLazySingleton<StudentGradesService>(
    () => StudentGradesService(),
  );
  locator.registerLazySingleton<StudentGradesController>(
    () => StudentGradesController(locator<StudentGradesService>()),
  );
  locator.registerLazySingleton<StudentAttendanceService>(
    () => StudentAttendanceService(),
  );
  locator.registerLazySingleton<StudentAttendanceController>(
    () => StudentAttendanceController(locator<StudentAttendanceService>()),
  );
  locator.registerLazySingleton<StudentMessagesService>(
    () => StudentMessagesService(),
  );
  locator.registerLazySingleton<StudentMessagesController>(
    () => StudentMessagesController(locator<StudentMessagesService>()),
  );
  locator.registerLazySingleton<ParentService>(() => ParentService());
  locator.registerLazySingleton<ParentMessagesService>(
    () => ParentMessagesService(),
  );
  locator.registerLazySingleton<ParentController>(
    () => ParentController(locator<ParentService>()),
  );
  locator.registerLazySingleton<ParentMessagesController>(
    () => ParentMessagesController(locator<ParentMessagesService>()),
  );
  // ── SmartClass ──────────────────────────────────────────────────────────────
  locator.registerLazySingleton<ClassroomRepository>(
    () => ClassroomRepository(locator<ProfSchoolApiClient>()),
  );
  locator.registerLazySingleton<ClassroomProvider>(
    () => ClassroomProvider(locator<ClassroomRepository>()),
  );
}
