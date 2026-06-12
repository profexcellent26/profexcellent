import 'package:flutter/material.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/plan_model.dart';

class SubscriptionModel {
  const SubscriptionModel({
    required this.id,
    required this.schoolId,
    required this.planId,
    required this.plan,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.daysRemaining,
    required this.studentCount,
    required this.teacherCount,
    required this.storageUsedMb,
  });

  final String id;
  final String schoolId;
  final String planId;
  final PlanModel plan;
  final String status; // active | trial | expired | suspended
  final DateTime startDate;
  final DateTime endDate;
  final int daysRemaining;
  final int studentCount;
  final int teacherCount;
  final int storageUsedMb;

  bool get isActive => status == 'active';
  bool get isTrial => status == 'trial';
  bool get isExpired => status == 'expired';
  bool get isSuspended => status == 'suspended';

  double get expiryProgressValue {
    final total = endDate.difference(startDate).inDays;
    if (total <= 0) return 1.0;
    final elapsed = DateTime.now().difference(startDate).inDays;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  Color get expiryColor {
    if (daysRemaining < 7) return Colors.red;
    if (daysRemaining < 30) return Colors.amber;
    return Colors.green;
  }

  factory SubscriptionModel.fromJson(Map<String, dynamic> j) {
    return SubscriptionModel(
      id: '${j['id'] ?? ''}',
      schoolId: '${j['school_id'] ?? ''}',
      planId: '${j['plan_id'] ?? ''}',
      plan: j['plan'] != null
          ? PlanModel.fromJson(j['plan'] as Map<String, dynamic>)
          : PlanModel(
              id: '',
              name: '',
              description: '',
              priceMonthly: 0,
              priceYearly: 0,
              maxStorageGb: 5,
              featuresJson: [],
              trialDays: 30,
              isVisible: true,
              sortOrder: 0,
            ),
      status: '${j['status'] ?? 'trial'}',
      startDate: DateTime.tryParse('${j['start_date'] ?? ''}') ?? DateTime.now(),
      endDate: DateTime.tryParse('${j['end_date'] ?? ''}') ??
          DateTime.now().add(const Duration(days: 30)),
      daysRemaining: int.tryParse('${j['days_remaining'] ?? 0}') ?? 0,
      studentCount: int.tryParse('${j['student_count'] ?? 0}') ?? 0,
      teacherCount: int.tryParse('${j['teacher_count'] ?? 0}') ?? 0,
      storageUsedMb: int.tryParse('${j['storage_used_mb'] ?? 0}') ?? 0,
    );
  }
}
