import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

@immutable
class AssetModel {
  const AssetModel({
    required this.id,
    required this.schoolId,
    this.categoryId,
    this.categoryName,
    required this.name,
    this.description,
    this.assetCode,
    this.brand,
    this.model,
    this.serialNumber,
    this.purchaseDate,
    this.purchasePrice,
    this.currentValue,
    this.supplier,
    this.locationRoom,
    this.locationBuilding,
    this.assignedToUserId,
    this.assignedToName,
    this.assignedToRoom,
    this.condition = 'good',
    this.status = 'available',
    this.warrantyExpiresAt,
    this.photoUrl,
    this.qrCode,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String schoolId;
  final String? categoryId;
  final String? categoryName;
  final String name;
  final String? description;
  final String? assetCode;
  final String? brand;
  final String? model;
  final String? serialNumber;
  final DateTime? purchaseDate;
  final double? purchasePrice;
  final double? currentValue;
  final String? supplier;
  final String? locationRoom;
  final String? locationBuilding;
  final String? assignedToUserId;
  final String? assignedToName;
  final String? assignedToRoom;
  final String condition;
  final String status;
  final DateTime? warrantyExpiresAt;
  final String? photoUrl;
  final String? qrCode;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isWarrantyExpired =>
      warrantyExpiresAt != null &&
      warrantyExpiresAt!.isBefore(DateTime.now());

  int get warrantyDaysRemaining {
    if (warrantyExpiresAt == null) return 0;
    return warrantyExpiresAt!.difference(DateTime.now()).inDays;
  }

  Color get conditionColor {
    switch (condition) {
      case 'excellent':
        return AppColors.success;
      case 'good':
        return const Color(0xFF4CAF50);
      case 'fair':
        return AppColors.warning;
      case 'needs_repair':
        return Colors.orange;
      case 'damaged':
        return AppColors.error;
      case 'disposed':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  IconData get conditionIcon {
    switch (condition) {
      case 'excellent':
        return Icons.verified;
      case 'good':
        return Icons.check_circle_outline;
      case 'fair':
        return Icons.info_outline;
      case 'needs_repair':
        return Icons.build_outlined;
      case 'damaged':
        return Icons.warning_outlined;
      case 'disposed':
        return Icons.delete_outline;
      default:
        return Icons.help_outline;
    }
  }

  Color get statusColor {
    switch (status) {
      case 'available':
        return AppColors.success;
      case 'in_use':
        return AppColors.primary;
      case 'under_maintenance':
        return AppColors.warning;
      case 'disposed':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  factory AssetModel.fromJson(Map<String, dynamic> j) {
    return AssetModel(
      id: '${j['id']}',
      schoolId: '${j['school_id']}',
      categoryId: j['category_id']?.toString(),
      categoryName: j['category_name'] as String?,
      name: j['name'] as String? ?? '',
      description: j['description'] as String?,
      assetCode: j['asset_code'] as String?,
      brand: j['brand'] as String?,
      model: j['model'] as String?,
      serialNumber: j['serial_number'] as String?,
      purchaseDate: j['purchase_date'] != null
          ? DateTime.tryParse(j['purchase_date'].toString())
          : null,
      purchasePrice: _double(j['purchase_price']),
      currentValue: _double(j['current_value']),
      supplier: j['supplier'] as String?,
      locationRoom: j['location_room'] as String?,
      locationBuilding: j['location_building'] as String?,
      assignedToUserId: j['assigned_to_user_id']?.toString(),
      assignedToName: j['assigned_to_name'] as String?,
      assignedToRoom: j['assigned_to_room'] as String?,
      condition: j['condition'] as String? ?? 'good',
      status: j['status'] as String? ?? 'available',
      warrantyExpiresAt: j['warranty_expires_at'] != null
          ? DateTime.tryParse(j['warranty_expires_at'].toString())
          : null,
      photoUrl: j['photo_url'] as String?,
      qrCode: j['qr_code'] as String?,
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
        if (brand != null) 'brand': brand,
        if (model != null) 'model': model,
        if (serialNumber != null) 'serial_number': serialNumber,
        if (purchaseDate != null)
          'purchase_date': purchaseDate!.toIso8601String().split('T').first,
        if (purchasePrice != null) 'purchase_price': purchasePrice,
        if (currentValue != null) 'current_value': currentValue,
        if (supplier != null) 'supplier': supplier,
        if (locationRoom != null) 'location_room': locationRoom,
        if (locationBuilding != null) 'location_building': locationBuilding,
        'condition': condition,
        'status': status,
        if (warrantyExpiresAt != null)
          'warranty_expires_at':
              warrantyExpiresAt!.toIso8601String().split('T').first,
        if (photoUrl != null) 'photo_url': photoUrl,
      };
}

double? _double(dynamic v) =>
    v == null ? null : double.tryParse('$v');
