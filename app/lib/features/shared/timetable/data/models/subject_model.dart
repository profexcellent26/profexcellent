import 'package:flutter/foundation.dart';

@immutable
class SubjectModel {
  const SubjectModel({
    required this.id,
    required this.schoolId,
    required this.name,
    this.code,
    required this.colorHex,
    this.description,
    this.createdAt,
  });

  final String id;
  final String schoolId;
  final String name;
  final String? code;
  final String colorHex;
  final String? description;
  final DateTime? createdAt;

  factory SubjectModel.fromJson(Map<String, dynamic> json) {
    return SubjectModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      code: json['code']?.toString(),
      colorHex: '${json['color_hex'] ?? '#4F46E5'}',
      description: json['description']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        if (code != null) 'code': code,
        'color_hex': colorHex,
        if (description != null) 'description': description,
      };
}
