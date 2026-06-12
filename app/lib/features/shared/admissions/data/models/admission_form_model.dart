import 'package:flutter/foundation.dart';

@immutable
class AdmissionFormModel {
  const AdmissionFormModel({
    required this.id,
    required this.schoolId,
    required this.academicYearId,
    required this.applicationNumber,
    required this.applicantFirstName,
    required this.applicantLastName,
    required this.gender,
    this.dateOfBirth,
    this.nationality,
    this.applyingForClass,
    this.previousSchool,
    this.previousClass,
    this.previousGradeAverage,
    this.fatherName,
    this.fatherPhone,
    this.fatherEmail,
    this.fatherOccupation,
    this.motherName,
    this.motherPhone,
    this.motherEmail,
    this.motherOccupation,
    this.address,
    this.city,
    this.medicalNotes,
    this.specialNeeds,
    this.referralSource,
    required this.status,
    required this.submittedAt,
    this.daysSince = 0,
  });

  final String id;
  final String schoolId;
  final String academicYearId;
  final String applicationNumber;
  final String applicantFirstName;
  final String applicantLastName;
  final String gender;
  final DateTime? dateOfBirth;
  final String? nationality;
  final String? applyingForClass;
  final String? previousSchool;
  final String? previousClass;
  final double? previousGradeAverage;
  final String? fatherName;
  final String? fatherPhone;
  final String? fatherEmail;
  final String? fatherOccupation;
  final String? motherName;
  final String? motherPhone;
  final String? motherEmail;
  final String? motherOccupation;
  final String? address;
  final String? city;
  final String? medicalNotes;
  final String? specialNeeds;
  final String? referralSource;
  final String status;
  final DateTime submittedAt;
  final int daysSince;

  String get applicantFullName =>
      '$applicantFirstName $applicantLastName'.trim();

  factory AdmissionFormModel.fromJson(Map<String, dynamic> json) {
    return AdmissionFormModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      academicYearId: '${json['academic_year_id'] ?? ''}',
      applicationNumber: '${json['application_number'] ?? ''}',
      applicantFirstName: '${json['applicant_first_name'] ?? ''}',
      applicantLastName: '${json['applicant_last_name'] ?? ''}',
      gender: '${json['gender'] ?? 'male'}',
      dateOfBirth: json['date_of_birth'] != null
          ? DateTime.tryParse(json['date_of_birth'].toString())
          : null,
      nationality: json['nationality']?.toString(),
      applyingForClass: json['applying_for_class']?.toString(),
      previousSchool: json['previous_school']?.toString(),
      previousClass: json['previous_class']?.toString(),
      previousGradeAverage: json['previous_grade_average'] != null
          ? double.tryParse('${json['previous_grade_average']}')
          : null,
      fatherName: json['father_name']?.toString(),
      fatherPhone: json['father_phone']?.toString(),
      fatherEmail: json['father_email']?.toString(),
      fatherOccupation: json['father_occupation']?.toString(),
      motherName: json['mother_name']?.toString(),
      motherPhone: json['mother_phone']?.toString(),
      motherEmail: json['mother_email']?.toString(),
      motherOccupation: json['mother_occupation']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      medicalNotes: json['medical_notes']?.toString(),
      specialNeeds: json['special_needs']?.toString(),
      referralSource: json['referral_source']?.toString(),
      status: '${json['status'] ?? 'submitted'}',
      submittedAt: json['submitted_at'] != null
          ? DateTime.tryParse(json['submitted_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      daysSince: int.tryParse('${json['days_since'] ?? 0}') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'applicant_first_name': applicantFirstName,
        'applicant_last_name': applicantLastName,
        'gender': gender,
        'date_of_birth': dateOfBirth?.toIso8601String().substring(0, 10),
        'nationality': nationality,
        'applying_for_class': applyingForClass,
        'previous_school': previousSchool,
        'previous_class': previousClass,
        'previous_grade_average': previousGradeAverage,
        'father_name': fatherName,
        'father_phone': fatherPhone,
        'father_email': fatherEmail,
        'father_occupation': fatherOccupation,
        'mother_name': motherName,
        'mother_phone': motherPhone,
        'mother_email': motherEmail,
        'mother_occupation': motherOccupation,
        'address': address,
        'city': city,
        'medical_notes': medicalNotes,
        'special_needs': specialNeeds,
        'referral_source': referralSource,
      };
}
