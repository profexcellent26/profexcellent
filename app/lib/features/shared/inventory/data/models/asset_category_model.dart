import 'package:flutter/material.dart';

@immutable
class AssetCategoryModel {
  const AssetCategoryModel({
    required this.id,
    required this.schoolId,
    required this.name,
    this.icon = 'inventory_2',
    this.colorHex = '#607D8B',
    this.description,
    this.assetCount = 0,
    this.createdAt,
  });

  final String id;
  final String schoolId;
  final String name;
  final String icon;
  final String colorHex;
  final String? description;
  final int assetCount;
  final DateTime? createdAt;

  Color get color {
    final hex = colorHex.replaceFirst('#', '');
    final value = int.tryParse('FF$hex', radix: 16) ?? 0xFF607D8B;
    return Color(value);
  }

  factory AssetCategoryModel.fromJson(Map<String, dynamic> j) {
    return AssetCategoryModel(
      id: '${j['id']}',
      schoolId: '${j['school_id']}',
      name: j['name'] as String? ?? '',
      icon: j['icon'] as String? ?? 'inventory_2',
      colorHex: j['color_hex'] as String? ?? '#607D8B',
      description: j['description'] as String?,
      assetCount: _int(j['asset_count']) ?? 0,
      createdAt: j['created_at'] != null
          ? DateTime.tryParse(j['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'icon': icon,
        'color_hex': colorHex,
        if (description != null) 'description': description,
      };
}

int? _int(dynamic v) => v == null ? null : int.tryParse('$v');
