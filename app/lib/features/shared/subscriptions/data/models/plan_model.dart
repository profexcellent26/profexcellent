import 'package:flutter/material.dart';

class PlanModel {
  const PlanModel({
    required this.id,
    required this.name,
    required this.description,
    required this.priceMonthly,
    required this.priceYearly,
    this.maxStudents,
    this.maxTeachers,
    required this.maxStorageGb,
    required this.featuresJson,
    required this.trialDays,
    required this.isVisible,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final String description;
  final double priceMonthly;
  final double priceYearly;
  final int? maxStudents;
  final int? maxTeachers;
  final int maxStorageGb;
  final List<String> featuresJson;
  final int trialDays;
  final bool isVisible;
  final int sortOrder;

  bool get isUnlimited => maxStudents == null;

  bool hasFeature(String key) => featuresJson.contains(key);

  Color get accentColor {
    switch (sortOrder) {
      case 1:
        return Colors.blue;
      case 2:
        return Colors.purple;
      case 3:
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  factory PlanModel.fromJson(Map<String, dynamic> j) {
    final features = <String>[];
    final raw = j['features_json'];
    if (raw is List) {
      features.addAll(raw.map((e) => '$e'));
    } else if (raw is String && raw.isNotEmpty) {
      features.addAll(raw.split(',').map((e) => e.trim()));
    }
    return PlanModel(
      id: '${j['id'] ?? ''}',
      name: '${j['name'] ?? ''}',
      description: '${j['description'] ?? ''}',
      priceMonthly: double.tryParse('${j['price_monthly'] ?? 0}') ?? 0,
      priceYearly: double.tryParse('${j['price_yearly'] ?? 0}') ?? 0,
      maxStudents: j['max_students'] == null
          ? null
          : int.tryParse('${j['max_students']}'),
      maxTeachers: j['max_teachers'] == null
          ? null
          : int.tryParse('${j['max_teachers']}'),
      maxStorageGb: int.tryParse('${j['max_storage_gb'] ?? 5}') ?? 5,
      featuresJson: features,
      trialDays: int.tryParse('${j['trial_days'] ?? 30}') ?? 30,
      isVisible: j['is_visible'] == true || j['is_visible'] == 1,
      sortOrder: int.tryParse('${j['sort_order'] ?? 0}') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'price_monthly': priceMonthly,
        'price_yearly': priceYearly,
        'max_students': maxStudents,
        'max_teachers': maxTeachers,
        'max_storage_gb': maxStorageGb,
        'features_json': featuresJson,
        'trial_days': trialDays,
        'is_visible': isVisible,
        'sort_order': sortOrder,
      };
}
