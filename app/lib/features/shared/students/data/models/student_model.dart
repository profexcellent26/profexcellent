import 'package:flutter/foundation.dart';

@immutable
class StudentModel {
  const StudentModel({
    required this.id,
    required this.schoolId,
    this.classId,
    required this.firstName,
    required this.lastName,
    required this.gender,
    this.dateOfBirth,
    this.photoUrl,
    this.address,
    this.enrollmentDate,
    required this.status,
    this.medicalNotes,
    this.className,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String schoolId;
  final String? classId;
  final String firstName;
  final String lastName;
  final String gender;
  final DateTime? dateOfBirth;
  final String? photoUrl;
  final String? address;
  final DateTime? enrollmentDate;
  final String status;
  final String? medicalNotes;
  final String? className;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get fullName => '$firstName $lastName'.trim();

  /// Parses a student object from `docs/api/02_students_api.md` (snake_case).
  /// List rows include: id, school_id, class_id, first_name, last_name, gender,
  /// date_of_birth, photo_url, address, enrollment_date, status, class_name.
  /// Detail may add medical_notes, created_at, updated_at.
  factory StudentModel.fromJson(Map<String, dynamic> json) {
    return StudentModel(
      id: _stringId(json['id']),
      schoolId: _stringId(json['school_id']),
      classId: _optionalId(json['class_id']),
      firstName: _requiredString(json['first_name']),
      lastName: _requiredString(json['last_name']),
      gender: _requiredString(json['gender'], fallback: 'male'),
      dateOfBirth: _parseDate(json['date_of_birth']),
      photoUrl: _optionalTrimmedString(json['photo_url']),
      address: _optionalTrimmedString(json['address']),
      enrollmentDate: _parseDate(json['enrollment_date']),
      status: _requiredString(json['status'], fallback: 'active'),
      medicalNotes: _optionalTrimmedString(json['medical_notes']),
      className: _optionalTrimmedString(json['class_name']),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  static String _stringId(dynamic v) {
    if (v == null) return '';
    return v.toString();
  }

  /// Nullable id fields (e.g. [class_id] absent or null from API).
  static String? _optionalId(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  static String _requiredString(dynamic v, {String fallback = ''}) {
    if (v == null) return fallback;
    return v.toString();
  }

  static String? _optionalTrimmedString(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'school_id': schoolId,
        'class_id': classId,
        'first_name': firstName,
        'last_name': lastName,
        'gender': gender,
        'date_of_birth': dateOfBirth?.toIso8601String(),
        'photo_url': photoUrl,
        'address': address,
        'enrollment_date': enrollmentDate?.toIso8601String(),
        'status': status,
        'medical_notes': medicalNotes,
        'class_name': className,
      };

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString());
  }
}
