import 'package:flutter/foundation.dart';

@immutable
class GradeScaleLevelModel {
  const GradeScaleLevelModel({
    required this.minScore,
    required this.maxScore,
    required this.label,
    this.colorHex,
    this.gpaValue,
  });

  final double minScore;
  final double maxScore;
  final String label;
  final String? colorHex;
  final double? gpaValue;

  factory GradeScaleLevelModel.fromJson(Map<String, dynamic> json) {
    return GradeScaleLevelModel(
      minScore: double.tryParse('${json['min_score'] ?? 0}') ?? 0,
      maxScore: double.tryParse('${json['max_score'] ?? 0}') ?? 0,
      label: '${json['label'] ?? ''}',
      colorHex: json['color_hex']?.toString(),
      gpaValue: json['gpa_value'] != null
          ? double.tryParse('${json['gpa_value']}')
          : null,
    );
  }
}

@immutable
class GradeScaleModel {
  const GradeScaleModel({
    required this.id,
    required this.name,
    required this.type,
    required this.passThreshold,
    this.levels = const [],
  });

  final String id;
  final String name;
  final String type;
  final double passThreshold;
  final List<GradeScaleLevelModel> levels;

  factory GradeScaleModel.fromJson(Map<String, dynamic> json) {
    final lv = <GradeScaleLevelModel>[];
    final raw = json['levels'];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) {
          lv.add(GradeScaleLevelModel.fromJson(
            Map<String, dynamic>.from(e),
          ));
        }
      }
    }
    return GradeScaleModel(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      type: '${json['type'] ?? 'numeric_20'}',
      passThreshold: double.tryParse('${json['pass_threshold'] ?? 10}') ?? 10,
      levels: lv,
    );
  }
}
