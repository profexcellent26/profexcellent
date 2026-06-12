import 'package:flutter/foundation.dart';

@immutable
class StaffProfileModel {
  const StaffProfileModel({
    required this.id,
    required this.userId,
    required this.schoolId,
    required this.employeeId,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.photoUrl,
    required this.department,
    this.jobTitle,
    this.phone,
    this.address,
    this.joinDate,
    required this.contractType,
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String schoolId;
  final String employeeId;
  final String firstName;
  final String lastName;
  final String email;
  final String? photoUrl;
  final String department;
  final String? jobTitle;
  final String? phone;
  final String? address;
  final DateTime? joinDate;
  final String contractType;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get fullName => '$firstName $lastName'.trim();

  factory StaffProfileModel.fromJson(Map<String, dynamic> json) {
    return StaffProfileModel(
      id: '${json['id'] ?? ''}',
      userId: '${json['user_id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      employeeId: '${json['employee_id'] ?? ''}',
      firstName: '${json['first_name'] ?? ''}',
      lastName: '${json['last_name'] ?? ''}',
      email: '${json['email'] ?? ''}',
      photoUrl: json['photo_url']?.toString(),
      department: '${json['department'] ?? 'administration'}',
      jobTitle: json['job_title']?.toString(),
      phone: json['phone']?.toString(),
      address: json['address']?.toString(),
      joinDate: _parseDate(json['join_date']),
      contractType: '${json['contract_type'] ?? 'permanent'}',
      status: '${json['status'] ?? 'active'}',
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'department': department,
        'job_title': jobTitle,
        'phone': phone,
        'address': address,
        'join_date': joinDate?.toIso8601String(),
        'contract_type': contractType,
        'status': status,
      };

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString());
  }
}
