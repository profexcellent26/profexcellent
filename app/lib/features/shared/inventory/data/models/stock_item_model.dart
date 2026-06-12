import 'package:flutter/foundation.dart';

@immutable
class StockItemModel {
  const StockItemModel({
    required this.id,
    required this.schoolId,
    this.categoryId,
    this.categoryName,
    required this.name,
    this.description,
    this.itemCode,
    this.unit = 'piece',
    this.currentQuantity = 0,
    this.minimumQuantity = 0,
    this.reorderQuantity = 0,
    this.unitPrice,
    this.supplier,
    this.locationShelf,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String schoolId;
  final String? categoryId;
  final String? categoryName;
  final String name;
  final String? description;
  final String? itemCode;
  final String unit;
  final double currentQuantity;
  final double minimumQuantity;
  final double reorderQuantity;
  final double? unitPrice;
  final String? supplier;
  final String? locationShelf;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isLowStock => currentQuantity <= minimumQuantity;

  double get stockPercentage {
    if (reorderQuantity <= 0) {
      if (minimumQuantity <= 0) return 1.0;
      return (currentQuantity / (minimumQuantity * 2)).clamp(0.0, 1.0);
    }
    return (currentQuantity / reorderQuantity).clamp(0.0, 1.0);
  }

  double get totalValue => (unitPrice ?? 0) * currentQuantity;

  factory StockItemModel.fromJson(Map<String, dynamic> j) {
    return StockItemModel(
      id: '${j['id']}',
      schoolId: '${j['school_id']}',
      categoryId: j['category_id']?.toString(),
      categoryName: j['category_name'] as String?,
      name: j['name'] as String? ?? '',
      description: j['description'] as String?,
      itemCode: j['item_code'] as String?,
      unit: j['unit'] as String? ?? 'piece',
      currentQuantity: _dbl(j['current_quantity']) ?? 0,
      minimumQuantity: _dbl(j['minimum_quantity']) ?? 0,
      reorderQuantity: _dbl(j['reorder_quantity']) ?? 0,
      unitPrice: _dbl(j['unit_price']),
      supplier: j['supplier'] as String?,
      locationShelf: j['location_shelf'] as String?,
      createdAt: j['created_at'] != null
          ? DateTime.tryParse(j['created_at'].toString())
          : null,
      updatedAt: j['updated_at'] != null
          ? DateTime.tryParse(j['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        if (categoryId != null) 'category_id': categoryId,
        if (description != null) 'description': description,
        'unit': unit,
        'current_quantity': currentQuantity,
        'minimum_quantity': minimumQuantity,
        'reorder_quantity': reorderQuantity,
        if (unitPrice != null) 'unit_price': unitPrice,
        if (supplier != null) 'supplier': supplier,
        if (locationShelf != null) 'location_shelf': locationShelf,
      };
}

double? _dbl(dynamic v) => v == null ? null : double.tryParse('$v');
