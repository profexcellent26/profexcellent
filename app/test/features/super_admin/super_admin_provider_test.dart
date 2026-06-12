import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profexcellent/features/admin/super_admin/data/models/platform_stats_model.dart';
import 'package:profexcellent/features/admin/super_admin/data/models/school_overview_model.dart';
import 'package:profexcellent/features/admin/super_admin/data/repositories/super_admin_repository.dart';
import 'package:profexcellent/features/admin/super_admin/providers/super_admin_provider.dart';

class _MockRepo extends Mock implements SuperAdminRepository {}

void main() {
  late _MockRepo repo;
  late SuperAdminProvider provider;

  setUp(() {
    repo = _MockRepo();
    provider = SuperAdminProvider(repo);
  });

  test('loadDashboard success', () async {
    when(() => repo.loadDashboard()).thenAnswer(
      (_) async => const PlatformStatsModel(
        totalSchools: 1,
        activeSchools: 1,
        trialSchools: 0,
        expiringSoonCount: 0,
        mrr: 0,
        arr: 0,
        newSchoolsThisMonth: 0,
        revenueByPlan: [],
        recentSignups: [],
        expiringSubscriptions: [],
      ),
    );
    await provider.loadDashboard();
    expect(provider.state, SuperAdminUiState.loaded);
    expect(provider.stats?.totalSchools, 1);
  });

  test('loadDashboard error', () async {
    when(() => repo.loadDashboard()).thenThrow(
      SuperAdminRepositoryException('app.error.generic'),
    );
    await provider.loadDashboard();
    expect(provider.state, SuperAdminUiState.error);
    expect(provider.error, isNotNull);
  });

  test('loadSchools pagination', () async {
    var pageCalls = 0;
    when(() => repo.loadSchools(
          status: any(named: 'status'),
          planId: any(named: 'planId'),
          search: any(named: 'search'),
          page: any(named: 'page'),
        )).thenAnswer((_) async {
      pageCalls++;
      if (pageCalls == 1) {
        return SuperAdminPage(
          items: [
            SchoolOverviewModel(
              id: '1',
              name: 'A',
              logo: null,
              domain: 'a.test',
              status: 'active',
              planName: 'P',
              planColor: '',
              studentCount: 0,
              teacherCount: 0,
              adminEmail: 'a@a.com',
              createdAt: DateTime.now(),
            ),
          ],
          lastPage: 2,
        );
      }
      return const SuperAdminPage(items: [], lastPage: 2);
    });
    await provider.loadSchools(refresh: true);
    expect(provider.schools.length, 1);
    await provider.loadSchools();
    expect(provider.schools.length, 1);
    expect(provider.hasMoreSchools, isFalse);
  });

  test('updateSchoolStatus optimistic', () async {
    provider = SuperAdminProvider(repo);
    when(() => repo.loadSchools(
          status: any(named: 'status'),
          planId: any(named: 'planId'),
          search: any(named: 'search'),
          page: any(named: 'page'),
        )).thenAnswer(
      (_) async => SuperAdminPage(
        items: [
          SchoolOverviewModel(
            id: '9',
            name: 'S',
            logo: null,
            domain: 's.test',
            status: 'active',
            planName: 'P',
            planColor: '',
            studentCount: 0,
            teacherCount: 0,
            adminEmail: 's@s.com',
            createdAt: DateTime.now(),
          ),
        ],
        lastPage: 1,
      ),
    );
    when(() => repo.updateSchoolStatus('9', 'suspended', 'r')).thenAnswer(
      (_) async {},
    );
    await provider.loadSchools(refresh: true);
    await provider.updateSchoolStatus('9', 'suspended', 'r');
    expect(provider.schools.first.status, 'suspended');
  });
}
