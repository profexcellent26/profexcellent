import 'package:flutter/foundation.dart';

@immutable
class SalaryComponentModel {
  const SalaryComponentModel({
    required this.id,
    required this.name,
    required this.type,
    required this.calculationType,
    required this.value,
    this.isTaxable = false,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final String type;            // earning | deduction
  final String calculationType; // fixed | percentage
  final double value;
  final bool isTaxable;
  final int sortOrder;

  factory SalaryComponentModel.fromJson(Map<String, dynamic> json) {
    return SalaryComponentModel(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      type: '${json['type'] ?? 'earning'}',
      calculationType:
          '${json['calculation_type'] ?? 'fixed'}',
      value: double.tryParse('${json['value'] ?? 0}') ?? 0,
      isTaxable: json['is_taxable'] == true || json['is_taxable'] == 1,
      sortOrder: int.tryParse('${json['sort_order'] ?? 0}') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'type': type,
        'calculation_type': calculationType,
        'value': value,
        'is_taxable': isTaxable,
        'sort_order': sortOrder,
      };
}

@immutable
class SalaryStructureModel {
  const SalaryStructureModel({
    required this.id,
    required this.schoolId,
    required this.name,
    this.description,
    this.components = const [],
    this.createdAt,
  });

  final String id;
  final String schoolId;
  final String name;
  final String? description;
  final List<SalaryComponentModel> components;
  final DateTime? createdAt;

  factory SalaryStructureModel.fromJson(Map<String, dynamic> json) {
    final comps = <SalaryComponentModel>[];
    if (json['components'] is List) {
      for (final c in json['components'] as List) {
        if (c is Map) {
          comps.add(SalaryComponentModel.fromJson(
              Map<String, dynamic>.from(c)));
        }
      }
    }
    return SalaryStructureModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      description: json['description']?.toString(),
      components: comps,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

@immutable
class EmployeeSalaryAssignment {
  const EmployeeSalaryAssignment({
    required this.id,
    required this.employeeId,
    required this.employeeType,
    required this.structureId,
    required this.structureName,
    required this.baseSalary,
    required this.effectiveFrom,
    this.effectiveTo,
  });

  final String id;
  final String employeeId;
  final String employeeType;
  final String structureId;
  final String structureName;
  final double baseSalary;
  final DateTime effectiveFrom;
  final DateTime? effectiveTo;

  factory EmployeeSalaryAssignment.fromJson(Map<String, dynamic> json) {
    return EmployeeSalaryAssignment(
      id: '${json['id'] ?? ''}',
      employeeId: '${json['employee_id'] ?? ''}',
      employeeType: '${json['employee_type'] ?? 'staff'}',
      structureId: '${json['structure_id'] ?? ''}',
      structureName: '${json['structure_name'] ?? ''}',
      baseSalary: double.tryParse('${json['base_salary'] ?? 0}') ?? 0,
      effectiveFrom:
          DateTime.tryParse('${json['effective_from'] ?? ''}') ??
              DateTime.now(),
      effectiveTo: json['effective_to'] != null
          ? DateTime.tryParse(json['effective_to'].toString())
          : null,
    );
  }
}
