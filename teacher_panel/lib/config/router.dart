import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/services/storage_service.dart';
import '../core/widgets/app_shell.dart';
import '../features/attendance/attendance_screen.dart';
import '../features/auth/auth_controller.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/grades/grades_screen.dart';
import '../features/groups/groups_screen.dart';
import '../features/homework/homework_screen.dart';
import '../features/lessons/lessons_screen.dart';
import '../features/courses/course_detail_screen.dart';
import '../features/courses/courses_screen.dart';
import '../features/live/live_screen.dart';
import '../features/live/live_workspace_screen.dart';
import '../features/messages/messages_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/salaries/salaries_screen.dart';
import '../features/students/students_screen.dart';
import '../features/settings/settings_screen.dart';

GoRouter createRouter(AuthController auth) {
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: auth,
    redirect: (BuildContext context, GoRouterState state) async {
      if (!auth.isReady) return null;

      final isLoggedIn =
          auth.isAuthenticated || await StorageService.isLoggedIn();
      final isLoginPage = state.matchedLocation == '/login';
      final isRegisterPage = state.matchedLocation == '/register';
      final isForgotPage = state.matchedLocation == '/forgot-password';

      if (!isLoggedIn && !isLoginPage && !isRegisterPage && !isForgotPage) {
        return '/login';
      }
      if (isLoggedIn && (isLoginPage || isRegisterPage || isForgotPage)) {
        return '/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(
        path: '/live/workspace/:sessionId',
        builder: (context, state) => LiveWorkspaceScreen(sessionId: state.pathParameters['sessionId'] ?? 'unknown'),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: DashboardScreen()),
          ),
          GoRoute(
            path: '/groups',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: GroupsScreen()),
          ),
          GoRoute(
            path: '/students',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: StudentsScreen()),
          ),
          GoRoute(
            path: '/courses',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: CoursesScreen()),
            routes: [
              GoRoute(
                path: ':courseId',
                pageBuilder: (context, state) => NoTransitionPage<void>(
                  child: CourseDetailScreen(courseId: state.pathParameters['courseId'] ?? ''),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/lessons',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: LessonsScreen()),
          ),
          GoRoute(
            path: '/live',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: LiveScreen()),
          ),
          GoRoute(
            path: '/attendance',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: AttendanceScreen()),
          ),
          GoRoute(
            path: '/grades',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: GradesScreen()),
          ),
          GoRoute(
            path: '/homework',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: HomeworkScreen()),
          ),
          GoRoute(
            path: '/salaries',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: SalariesScreen()),
          ),
          GoRoute(
            path: '/messages',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: MessagesScreen()),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: SettingsScreen()),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: ProfileScreen(initialTab: 0)),
          ),
          GoRoute(
            path: '/profile/security',
            pageBuilder: (_, __) => const NoTransitionPage<void>(child: ProfileScreen(initialTab: 1)),
          ),
        ],
      ),
    ],
  );
}
