import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/plan_model.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/subscription_model.dart';
import 'package:profexcellent/features/shared/subscriptions/data/repositories/subscription_repository.dart';
import 'package:profexcellent/features/shared/subscriptions/providers/subscription_provider.dart';

class _MockRepo extends Mock implements SubscriptionRepository {}

PlanModel _plan({List<String> features = const ['library', 'ai_analytics']}) {
  return PlanModel(
    id: '1',
    name: 'Pro',
    description: '',
    priceMonthly: 10,
    priceYearly: 100,
    maxStorageGb: 5,
    featuresJson: features,
    trialDays: 14,
    isVisible: true,
    sortOrder: 1,
  );
}

SubscriptionModel _sub({
  required String status,
  PlanModel? plan,
}) {
  final p = plan ?? _plan();
  final now = DateTime.now();
  return SubscriptionModel(
    id: '1',
    schoolId: '1',
    planId: p.id,
    plan: p,
    status: status,
    startDate: now.subtract(const Duration(days: 10)),
    endDate: now.add(const Duration(days: 20)),
    daysRemaining: 20,
    studentCount: 0,
    teacherCount: 0,
    storageUsedMb: 0,
  );
}

void main() {
  late _MockRepo repo;
  late SubscriptionProvider provider;

  setUp(() {
    repo = _MockRepo();
    provider = SubscriptionProvider(repo);
  });

  test('loadCurrentSubscription success', () async {
    when(() => repo.loadCurrentSubscription('1')).thenAnswer(
      (_) async => _sub(status: 'active'),
    );
    await provider.loadCurrentSubscription('1');
    expect(provider.state, SubscriptionUiState.loaded);
    expect(provider.currentSubscription, isNotNull);
  });

  test('canAccess library true when trial (via repository)', () async {
    final trial = _sub(status: 'trial');
    when(() => repo.loadCurrentSubscription('1')).thenAnswer((_) async => trial);
    when(() => repo.checkFeatureAccess('library', trial)).thenReturn(true);
    await provider.loadCurrentSubscription('1');
    expect(provider.canAccess('library'), isTrue);
  });

  test('canAccess library false when expired', () async {
    final ex = _sub(status: 'expired');
    when(() => repo.loadCurrentSubscription('1')).thenAnswer((_) async => ex);
    when(() => repo.checkFeatureAccess('library', ex)).thenReturn(false);
    await provider.loadCurrentSubscription('1');
    expect(provider.canAccess('library'), isFalse);
  });

  test('canAccess library false when suspended', () async {
    final sus = _sub(status: 'suspended');
    when(() => repo.loadCurrentSubscription('1')).thenAnswer((_) async => sus);
    when(() => repo.checkFeatureAccess('library', sus)).thenReturn(false);
    await provider.loadCurrentSubscription('1');
    expect(provider.canAccess('library'), isFalse);
  });

  test('canAccess ai_analytics true when plan includes it', () async {
    final sub = _sub(
      status: 'active',
      plan: _plan(features: const ['ai_analytics', 'library']),
    );
    when(() => repo.loadCurrentSubscription('1')).thenAnswer((_) async => sub);
    when(() => repo.checkFeatureAccess('ai_analytics', sub)).thenReturn(true);
    await provider.loadCurrentSubscription('1');
    expect(provider.canAccess('ai_analytics'), isTrue);
  });
}
