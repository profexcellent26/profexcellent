import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:profexcellent/features/auth/data/models/auth_user_model.dart';
import 'package:profexcellent/core/providers/theme_provider.dart';
import 'package:profexcellent/features/shared/admissions/providers/admissions_provider.dart';
import 'package:profexcellent/features/shared/analytics/providers/analytics_provider.dart';
import 'package:profexcellent/features/shared/attendance/providers/attendance_provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/chat/providers/chat_provider.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';
import 'package:profexcellent/features/shared/fees/providers/fees_provider.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';
import 'package:profexcellent/features/shared/library/providers/library_provider.dart';
import 'package:profexcellent/features/notifications/providers/notification_provider.dart';
import 'package:profexcellent/features/shared/prof/prof_excellent_entry.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';
import 'package:profexcellent/features/shared/subscriptions/providers/subscription_provider.dart';
import 'package:profexcellent/features/admin/super_admin/data/models/platform_stats_model.dart';
import 'package:profexcellent/features/admin/super_admin/data/repositories/super_admin_repository.dart';
import 'package:profexcellent/features/admin/super_admin/providers/super_admin_provider.dart';
import 'package:profexcellent/features/shared/teachers/providers/teacher_provider.dart';
import 'package:profexcellent/features/shared/timetable/providers/timetable_provider.dart';
import 'package:profexcellent/locator.dart';

import 'support/register_prof_excellent_test_locator.dart';

class _MockThemeProvider extends Mock implements ThemeProvider {}

class _MockAuthProvider extends Mock implements AuthProvider {}

class _MockStudentProvider extends Mock implements StudentProvider {}

class _MockTimetableProvider extends Mock implements TimetableProvider {}

class _MockAttendanceProvider extends Mock implements AttendanceProvider {}

class _MockExamProvider extends Mock implements ExamProvider {}

class _MockTeacherProvider extends Mock implements TeacherProvider {}

class _MockHrProvider extends Mock implements HrProvider {}

class _MockAdmissionsProvider extends Mock implements AdmissionsProvider {}

class _MockLibraryProvider extends Mock implements LibraryProvider {}

class _MockChatProvider extends Mock implements ChatProvider {}

class _MockNotificationProvider extends Mock implements NotificationProvider {}

class _MockInventoryProvider extends Mock implements InventoryProvider {}

class _MockSubscriptionProvider extends Mock implements SubscriptionProvider {}

class _MockSuperAdminRepository extends Mock implements SuperAdminRepository {}

class _MockAnalyticsProvider extends Mock implements AnalyticsProvider {}

class _MockFeesProvider extends Mock implements FeesProvider {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  setUp(() {
    locator.reset();

    final theme = _MockThemeProvider();
    final auth = _MockAuthProvider();

    when(() => theme.isLightMode).thenReturn(true);
    when(() => auth.status).thenReturn(AuthStatus.authenticated);
    when(() => auth.user).thenReturn(
      const AuthUserModel(
        id: '1',
        name: 'Test',
        email: 'test@test.com',
        role: 'super_admin',
      ),
    );
    when(() => auth.checkAuthStatus()).thenAnswer((_) async {});

    locator.registerSingleton<ThemeProvider>(theme);
    locator.registerSingleton<AuthProvider>(auth);
    locator.registerSingleton<StudentProvider>(_MockStudentProvider());
    locator.registerSingleton<TimetableProvider>(_MockTimetableProvider());
    locator.registerSingleton<AttendanceProvider>(_MockAttendanceProvider());
    locator.registerSingleton<ExamProvider>(_MockExamProvider());
    locator.registerSingleton<TeacherProvider>(_MockTeacherProvider());
    locator.registerSingleton<HrProvider>(_MockHrProvider());
    locator.registerSingleton<AdmissionsProvider>(_MockAdmissionsProvider());
    locator.registerSingleton<LibraryProvider>(_MockLibraryProvider());
    final chat = _MockChatProvider();
    when(() => chat.totalUnread).thenReturn(0);
    locator.registerSingleton<ChatProvider>(chat);
    final notif = _MockNotificationProvider();
    when(() => notif.unreadCount).thenReturn(0);
    locator.registerSingleton<NotificationProvider>(notif);
    locator.registerSingleton<InventoryProvider>(_MockInventoryProvider());
    locator.registerSingleton<SubscriptionProvider>(_MockSubscriptionProvider());
    final saRepo = _MockSuperAdminRepository();
    when(() => saRepo.loadDashboard()).thenAnswer(
      (_) async => PlatformStatsModel(
        totalSchools: 0,
        activeSchools: 0,
        trialSchools: 0,
        expiringSoonCount: 0,
        mrr: 1,
        arr: 1,
        newSchoolsThisMonth: 0,
        revenueByPlan: const [
          {'plan_name': 'Test', 'revenue': 10.0, 'count': 1},
        ],
        recentSignups: const [],
        expiringSubscriptions: const [],
      ),
    );
    locator.registerSingleton<SuperAdminProvider>(SuperAdminProvider(saRepo));
    locator.registerSingleton<AnalyticsProvider>(_MockAnalyticsProvider());
    locator.registerSingleton<FeesProvider>(_MockFeesProvider());
    registerProfExcellentMissingTestProviders();
  });

  tearDown(() async {
    await locator.reset();
  });

  testWidgets('ProfExcellentEntry renders without crashing', (tester) async {
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [
          Locale('fr'),
          Locale('en'),
          Locale('ar'),
        ],
        path: 'assets/translations',
        fallbackLocale: const Locale('fr'),
        startLocale: const Locale('en'),
        child: ChangeNotifierProvider<ThemeProvider>.value(
          value: locator<ThemeProvider>(),
          child: const ProfExcellentEntry(),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
}
