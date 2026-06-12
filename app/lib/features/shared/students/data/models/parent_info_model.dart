import 'package:flutter/foundation.dart';

@immutable
class ParentInfoModel {
  const ParentInfoModel({
    required this.id,
    required this.studentId,
    required this.schoolId,
    this.fatherName,
    this.motherName,
    this.phonePrimary,
    this.phoneSecondary,
    this.email,
    this.address,
    this.occupation,
    this.createdAt,
  });

  final String id;
  final String studentId;
  final String schoolId;
  final String? fatherName;
  final String? motherName;
  final String? phonePrimary;
  final String? phoneSecondary;
  final String? email;
  final String? address;
  final String? occupation;
  final DateTime? createdAt;

  factory ParentInfoModel.fromJson(Map<String, dynamic> json) {
    return ParentInfoModel(
      id: '${json['id'] ?? ''}',
      studentId: '${json['student_id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      fatherName: json['father_name']?.toString(),
      motherName: json['mother_name']?.toString(),
      phonePrimary: json['phone_primary']?.toString(),
      phoneSecondary: json['phone_secondary']?.toString(),
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      occupation: json['occupation']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
