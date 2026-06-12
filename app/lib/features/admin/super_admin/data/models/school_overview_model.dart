import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

class SchoolOverviewModel {
  const SchoolOverviewModel({
    required this.id,
    required this.name,
    this.logo,
    required this.domain,
    required this.status,
    required this.planName,
    required this.planColor,
    required this.studentCount,
    required this.teacherCount,
    this.subscriptionEnd,
    required this.adminEmail,
    this.adminPhone,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? logo;
  final String domain;
  final String status;
  final String planName;
  final String planColor;
  final int studentCount;
  final int teacherCount;
  final DateTime? subscriptionEnd;
  final String adminEmail;
  final String? adminPhone;
  final DateTime createdAt;

  int get daysUntilExpiry {
    if (subscriptionEnd == null) return 0;
    return subscriptionEnd!.difference(DateTime.now()).inDays;
  }

  Color get expiryColor {
    if (daysUntilExpiry < 7) return AppColors.error;
    if (daysUntilExpiry < 30) return AppColors.warning;
    return AppColors.success;
  }

  Color get planAccentColor {
    if (planColor.isNotEmpty) {
      try {
        final hex = planColor.replaceAll('#', '');
        return Color(int.parse('FF$hex', radix: 16));
      } catch (_) {}
    }
    return AppColors.primary;
  }

  SchoolOverviewModel copyWith({String? status}) {
    return SchoolOverviewModel(
      id: id,
      name: name,
      logo: logo,
      domain: domain,
      status: status ?? this.status,
      planName: planName,
      planColor: planColor,
      studentCount: studentCount,
      teacherCount: teacherCount,
      subscriptionEnd: subscriptionEnd,
      adminEmail: adminEmail,
      adminPhone: adminPhone,
      createdAt: createdAt,
    );
  }

  factory SchoolOverviewModel.fromJson(Map<String, dynamic> j) {
    return SchoolOverviewModel(
      id: '${j['id'] ?? ''}',
      name: '${j['name'] ?? ''}',
      logo: j['logo']?.toString(),
      domain: '${j['domain'] ?? ''}',
      status: '${j['status'] ?? 'active'}',
      planName: '${j['plan_name'] ?? ''}',
      planColor: '${j['plan_color'] ?? ''}',
      studentCount: int.tryParse('${j['student_count'] ?? 0}') ?? 0,
      teacherCount: int.tryParse('${j['teacher_count'] ?? 0}') ?? 0,
      subscriptionEnd: j['subscription_end'] != null
          ? DateTime.tryParse('${j['subscription_end']}')
          : null,
      adminEmail: '${j['admin_email'] ?? ''}',
      adminPhone: j['admin_phone']?.toString(),
      createdAt:
          DateTime.tryParse('${j['created_at'] ?? ''}') ?? DateTime.now(),
    );
  }
}
