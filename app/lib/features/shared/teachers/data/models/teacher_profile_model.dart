import 'package:flutter/foundation.dart';

@immutable
class TeacherProfileModel {
  const TeacherProfileModel({
    required this.id,
    required this.userId,
    required this.schoolId,
    required this.employeeId,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.photoUrl,
    this.specialization,
    this.qualifications,
    this.yearsExperience = 0,
    this.phone,
    this.address,
    this.joinDate,
    required this.contractType,
    required this.status,
    this.bio,
    this.avgRating,
    this.ratingCount = 0,
    this.subjectNames = const [],
    this.subjectColors = const [],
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
  final String? specialization;
  final String? qualifications;
  final int yearsExperience;
  final String? phone;
  final String? address;
  final DateTime? joinDate;
  final String contractType;
  final String status;
  final String? bio;
  final double? avgRating;
  final int ratingCount;
  final List<String> subjectNames;
  final List<String> subjectColors;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get fullName => '$firstName $lastName'.trim();

  factory TeacherProfileModel.fromJson(Map<String, dynamic> json) {
    final subjects = json['subjects'];
    final names = <String>[];
    final colors = <String>[];
    if (subjects is List) {
      for (final s in subjects) {
        if (s is Map) {
          names.add('${s['name'] ?? ''}');
          colors.add('${s['color'] ?? '#4F46E5'}');
        }
      }
    }
    return TeacherProfileModel(
      id: '${json['id'] ?? ''}',
      userId: '${json['user_id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      employeeId: '${json['employee_id'] ?? ''}',
      firstName: '${json['first_name'] ?? ''}',
      lastName: '${json['last_name'] ?? ''}',
      email: '${json['email'] ?? ''}',
      photoUrl: json['photo_url']?.toString(),
      specialization: json['specialization']?.toString(),
      qualifications: json['qualifications']?.toString(),
      yearsExperience:
          int.tryParse('${json['years_experience'] ?? 0}') ?? 0,
      phone: json['phone']?.toString(),
      address: json['address']?.toString(),
      joinDate: _parseDate(json['join_date']),
      contractType: '${json['contract_type'] ?? 'permanent'}',
      status: '${json['status'] ?? 'active'}',
      bio: json['bio']?.toString(),
      avgRating: double.tryParse('${json['avg_rating'] ?? ''}'),
      ratingCount: int.tryParse('${json['rating_count'] ?? 0}') ?? 0,
      subjectNames: names,
      subjectColors: colors,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'school_id': schoolId,
        'employee_id': employeeId,
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'photo_url': photoUrl,
        'specialization': specialization,
        'qualifications': qualifications,
        'years_experience': yearsExperience,
        'phone': phone,
        'address': address,
        'join_date': joinDate?.toIso8601String(),
        'contract_type': contractType,
        'status': status,
        'bio': bio,
      };

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString());
  }
}
