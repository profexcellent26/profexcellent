import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../core/services/api_client.dart';
import '../core/services/storage_service.dart';
import '../features/attendance/services/attendance_service.dart';
import '../features/auth/auth_controller.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/dashboard/dashboard_controller.dart';
import '../features/dashboard/services/dashboard_service.dart';
import '../features/grades/services/grades_service.dart';
import '../features/groups/services/groups_service.dart';
import '../features/homework/services/homework_service.dart';
import '../features/lessons/services/lessons_service.dart';
import '../features/live/services/live_service.dart';
import '../features/courses/services/courses_service.dart';
import '../features/messages/services/messages_service.dart';
import '../core/state/teacher_profile_controller.dart';
import '../features/profile/teacher_profile_service.dart';
import '../features/salaries/salaries_service.dart';
import '../features/students/services/students_service.dart';
import 'environment.dart';

final GetIt sl = GetIt.instance;

Future<void> configureDependencies() async {
  final api = Dio(
    BaseOptions(
      baseUrl: Environment.apiBaseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );
  api.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await StorageService.getAccessToken();
        if (token != null && token.trim().isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          await StorageService.clearAll();
          sl<TeacherProfileController>().clear();
          await authSessionRef.controller?.onUnauthorized();
        }
        handler.next(error);
      },
    ),
  );
  sl.registerSingleton<Dio>(api);

  final apiClient = ApiClient(api);
  sl.registerSingleton<ApiClient>(apiClient);

  final authController = AuthController(AuthRepository(api));
  authSessionRef.controller = authController;
  sl.registerSingleton<AuthController>(authController);

  sl.registerSingleton<DashboardService>(DashboardService(apiClient));
  sl.registerSingleton<GroupsService>(GroupsService(apiClient));
  sl.registerSingleton<LessonsService>(LessonsService(apiClient));
  sl.registerSingleton<LiveService>(LiveService(apiClient));
  sl.registerSingleton<AttendanceService>(AttendanceService(apiClient));
  sl.registerSingleton<GradesService>(GradesService(apiClient));
  sl.registerSingleton<HomeworkService>(HomeworkService(apiClient));
  sl.registerSingleton<MessagesService>(MessagesService(apiClient));
  sl.registerSingleton<StudentsService>(StudentsService(apiClient));
  sl.registerSingleton<CoursesService>(CoursesService(apiClient));
  sl.registerSingleton<TeacherProfileService>(TeacherProfileService(apiClient));
  sl.registerLazySingleton<TeacherProfileController>(
    () => TeacherProfileController(sl<TeacherProfileService>()),
  );
  sl.registerSingleton<SalariesService>(SalariesService(apiClient));
  sl.registerSingleton<DashboardController>(DashboardController(sl<DashboardService>()));
}
