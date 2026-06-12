import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

@immutable
class BookCategoryModel {
  const BookCategoryModel({
    required this.id,
    required this.schoolId,
    required this.name,
    this.colorHex = '#4CAF50',
    this.description,
    this.createdAt,
  });

  final String id;
  final String schoolId;
  final String name;
  final String colorHex;
  final String? description;
  final DateTime? createdAt;

  Color get color {
    try {
      final hex = colorHex.replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return const Color(0xFF4CAF50);
    }
  }

  factory BookCategoryModel.fromJson(Map<String, dynamic> json) {
    return BookCategoryModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      colorHex: '${json['color_hex'] ?? '#4CAF50'}',
      description: json['description']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'color_hex': colorHex,
        if (description != null) 'description': description,
      };
}
