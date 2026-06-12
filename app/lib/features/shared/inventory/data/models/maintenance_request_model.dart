import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

@immutable
class MaintenanceRequestModel {
  const MaintenanceRequestModel({
    required this.id,
    required this.schoolId,
    required this.assetId,
    this.assetName,
    this.assetCode,
    this.categoryName,
    this.requestedBy,
    this.requestedByName,
    required this.issueDescription,
    this.priority = 'medium',
    this.status = 'pending',
    this.assignedTo,
    this.estimatedCost,
    this.actualCost,
    this.resolutionNotes,
    this.requestedAt,
    this.resolvedAt,
  });

  final String id;
  final String schoolId;
  final String assetId;
  final String? assetName;
  final String? assetCode;
  final String? categoryName;
  final String? requestedBy;
  final String? requestedByName;
  final String issueDescription;
  final String priority;
  final String status;
  final String? assignedTo;
  final double? estimatedCost;
  final double? actualCost;
  final String? resolutionNotes;
  final DateTime? requestedAt;
  final DateTime? resolvedAt;

  bool get isResolved => status == 'completed' || status == 'cancelled';

  Color get priorityColor {
    switch (priority) {
      case 'critical':
        return AppColors.error;
      case 'high':
        return Colors.orange;
      case 'medium':
        return AppColors.warning;
      case 'low':
        return AppColors.primary;
      default:
        return Colors.grey;
    }
  }

  IconData get priorityIcon {
    switch (priority) {
      case 'critical':
        return Icons.emergency;
      case 'high':
        return Icons.priority_high;
      case 'medium':
        return Icons.remove;
      case 'low':
        return Icons.arrow_downward;
      default:
        return Icons.help_outline;
    }
  }

  Color get statusColor {
    switch (status) {
      case 'pending':
        return AppColors.warning;
      case 'in_progress':
        return AppColors.primary;
      case 'completed':
        return AppColors.success;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  factory MaintenanceRequestModel.fromJson(Map<String, dynamic> j) {
    return MaintenanceRequestModel(
      id: '${j['id']}',
      schoolId: '${j['school_id']}',
      assetId: '${j['asset_id']}',
      assetName: j['asset_name'] as String?,
      assetCode: j['asset_code'] as String?,
      categoryName: j['category_name'] as String?,
      requestedBy: j['requested_by']?.toString(),
      requestedByName: j['requested_by_name'] as String?,
      issueDescription: j['issue_description'] as String? ?? '',
      priority: j['priority'] as String? ?? 'medium',
      status: j['status'] as String? ?? 'pending',
      assignedTo: j['assigned_to'] as String?,
      estimatedCost: _dbl(j['estimated_cost']),
      actualCost: _dbl(j['actual_cost']),
      resolutionNotes: j['resolution_notes'] as String?,
      requestedAt: j['requested_at'] != null
          ? DateTime.tryParse(j['requested_at'].toString())
          : null,
      resolvedAt: j['resolved_at'] != null
          ? DateTime.tryParse(j['resolved_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'asset_id': assetId,
        'issue_description': issueDescription,
        'priority': priority,
        if (assignedTo != null) 'assigned_to': assignedTo,
        if (estimatedCost != null) 'estimated_cost': estimatedCost,
      };
}

double? _dbl(dynamic v) => v == null ? null : double.tryParse('$v');
