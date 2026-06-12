import 'package:flutter/foundation.dart';

/// Authenticated user for ProfExcellent flows (distinct from LMS [UserModel]).
@immutable
class AuthUserModel {
  const AuthUserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.schoolId,
    this.avatar,
    this.token = '',
    this.refreshToken,
    this.status = 'active',
    this.linkedStudentId,
    this.classId,
  });

  final String id;
  final String name;
  final String email;
  /// super_admin | school_admin | teacher | student | parent
  final String role;
  final String? schoolId;
  final String? avatar;
  final String token;
  final String? refreshToken;
  final String status;
  /// Linked child student (parent accounts).
  final String? linkedStudentId;
  /// Enrolled class (student accounts).
  final String? classId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        'school_id': schoolId,
        'avatar': avatar,
        'token': token,
        'refresh_token': refreshToken,
        'status': status,
        'linked_student_id': linkedStudentId,
        'class_id': classId,
      };

  factory AuthUserModel.fromJson(Map<String, dynamic> json) {
    return AuthUserModel(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? json['full_name'] ?? ''}',
      email: '${json['email'] ?? ''}',
      role: '${json['role'] ?? 'student'}',
      schoolId: json['school_id']?.toString(),
      avatar: json['avatar']?.toString(),
      token: '${json['token'] ?? ''}',
      refreshToken: json['refresh_token']?.toString(),
      status: '${json['status'] ?? 'active'}',
      linkedStudentId: json['linked_student_id']?.toString() ??
          json['child_student_id']?.toString(),
      classId: json['class_id']?.toString(),
    );
  }

  AuthUserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? role,
    String? schoolId,
    String? avatar,
    String? token,
    String? refreshToken,
    String? status,
    String? linkedStudentId,
    String? classId,
  }) {
    return AuthUserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      schoolId: schoolId ?? this.schoolId,
      avatar: avatar ?? this.avatar,
      token: token ?? this.token,
      refreshToken: refreshToken ?? this.refreshToken,
      status: status ?? this.status,
      linkedStudentId: linkedStudentId ?? this.linkedStudentId,
      classId: classId ?? this.classId,
    );
  }
}
