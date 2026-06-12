import 'dart:async' show unawaited;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';
import 'package:profexcellent/features/shared/students/data/models/student_model.dart';
import 'package:profexcellent/features/shared/students/data/repositories/student_repository.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';
import 'package:profexcellent/features/shared/students/screens/students_list_screen.dart';

class _MockRepo extends Mock implements StudentRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final student = const StudentModel(
    id: '1',
    schoolId: '1',
    firstName: 'Test',
    lastName: 'User',
    gender: 'male',
    status: 'active',
    className: 'CM1',
  );

  Widget buildHarness(StudentProvider prov) {
    final router = GoRouter(
      initialLocation: '/school-admin/students',
      routes: [
        GoRoute(
          path: '/school-admin/students',
          builder: (_, __) => ChangeNotifierProvider<StudentProvider>.value(
            value: prov,
            child: const StudentsListScreen(autoLoadStudents: false),
          ),
        ),
      ],
    );

    return KeyedSubtree(
      key: UniqueKey(),
      child: EasyLocalization(
        supportedLocales: const [Locale('en')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('en'),
        child: Builder(
          builder: (context) {
            return MaterialApp.router(
              localizationsDelegates: [
                ...context.localizationDelegates,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
              ],
              supportedLocales: context.supportedLocales,
              routerConfig: router,
            );
          },
        ),
      ),
    );
  }

  void stubFetchClasses(_MockRepo r) {
    when(() => r.fetchClasses(academicYear: any(named: 'academicYear')))
        .thenAnswer(
      (_) async => (classes: <ClassModel>[], fromCache: false),
    );
  }

  Future<void> pumpScreenLoaded(WidgetTester tester, StudentProvider prov) async {
    await tester.pumpWidget(buildHarness(prov));
    await tester.pump();
    await prov.loadClasses();
    await prov.loadStudents();
    await tester.pumpAndSettle();
  }

  Future<void> resetUi(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    resetMocktailState();
    SharedPreferences.setMockInitialValues({});
  }

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  /// One [testWidgets] so [WidgetTester] / mocktail state does not flake across cases.
  testWidgets('StudentsListScreen: list, empty, error, loading skeleton', (tester) async {
    // 1) List with data
    final rList = _MockRepo();
    stubFetchClasses(rList);
    when(
      () => rList.fetchStudents(
        search: any(named: 'search'),
        classId: any(named: 'classId'),
        status: any(named: 'status'),
        page: any(named: 'page'),
        perPage: any(named: 'perPage'),
      ),
    ).thenAnswer(
      (_) async => (
        items: [student],
        lastPage: 1,
        currentPage: 1,
        fromCache: false,
      ),
    );
    await pumpScreenLoaded(tester, StudentProvider(rList));
    expect(find.text('Test User'), findsOneWidget);
    expect(find.text('CM1'), findsOneWidget);

    await resetUi(tester);

    // 2) Empty
    final rEmpty = _MockRepo();
    stubFetchClasses(rEmpty);
    when(
      () => rEmpty.fetchStudents(
        search: any(named: 'search'),
        classId: any(named: 'classId'),
        status: any(named: 'status'),
        page: any(named: 'page'),
        perPage: any(named: 'perPage'),
      ),
    ).thenAnswer(
      (_) async => (
        items: <StudentModel>[],
        lastPage: 1,
        currentPage: 1,
        fromCache: false,
      ),
    );
    await pumpScreenLoaded(tester, StudentProvider(rEmpty));
    expect(find.byType(ProfEmptyState), findsOneWidget);

    await resetUi(tester);

    // 3) Network error
    final rErr = _MockRepo();
    stubFetchClasses(rErr);
    when(
      () => rErr.fetchStudents(
        search: any(named: 'search'),
        classId: any(named: 'classId'),
        status: any(named: 'status'),
        page: any(named: 'page'),
        perPage: any(named: 'perPage'),
      ),
    ).thenAnswer(
      (_) => Future.error(StudentRepositoryException('app.error.network')),
    );
    await pumpScreenLoaded(tester, StudentProvider(rErr));
    expect(find.text('Network error'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await resetUi(tester);

    // 4) Skeleton while delayed fetch
    final rSlow = _MockRepo();
    stubFetchClasses(rSlow);
    when(
      () => rSlow.fetchStudents(
        search: any(named: 'search'),
        classId: any(named: 'classId'),
        status: any(named: 'status'),
        page: any(named: 'page'),
        perPage: any(named: 'perPage'),
      ),
    ).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      return (
        items: <StudentModel>[student],
        lastPage: 1,
        currentPage: 1,
        fromCache: false,
      );
    });
    final provSlow = StudentProvider(rSlow);
    await tester.pumpWidget(buildHarness(provSlow));
    await tester.pump();
    await provSlow.loadClasses();
    unawaited(provSlow.loadStudents());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byType(ProfSkeletonLoader), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Test User'), findsOneWidget);
  });
}
