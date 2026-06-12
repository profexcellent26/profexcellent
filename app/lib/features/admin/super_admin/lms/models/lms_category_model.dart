import 'package:flutter/material.dart';

class LmsCategoryModel {
  const LmsCategoryModel({
    required this.id,
    required this.title,
    required this.featured,
    required this.color,
    required this.active,
    required this.icon,
  });

  final String id;
  final String title;
  final bool featured;
  final Color color;
  final bool active;
  final IconData icon;

  LmsCategoryModel copyWith({
    String? id,
    String? title,
    bool? featured,
    Color? color,
    bool? active,
    IconData? icon,
  }) {
    return LmsCategoryModel(
      id: id ?? this.id,
      title: title ?? this.title,
      featured: featured ?? this.featured,
      color: color ?? this.color,
      active: active ?? this.active,
      icon: icon ?? this.icon,
    );
  }
}
