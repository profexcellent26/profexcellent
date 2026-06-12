import 'package:flutter/foundation.dart';

@immutable
class ExamResultModel {
  const ExamResultModel({
    required this.id,
    required this.examId,
    required this.studentId,
    this.score,
    this.isAbsent = false,
    this.comment,
    this.published = false,
    this.firstName = '',
    this.lastName = '',
    this.photoUrl,
  });

  final String id;
  final String examId;
  final String studentId;
  final double? score;
  final bool isAbsent;
  final String? comment;
  final bool published;
  final String firstName;
  final String lastName;
  final String? photoUrl;

  String get fullName => '$firstName $lastName'.trim();

  factory ExamResultModel.fromJson(Map<String, dynamic> json) {
    final st = json['student'] is Map
        ? Map<String, dynamic>.from(json['student'] as Map)
        : json;
    return ExamResultModel(
      id: '${json['id'] ?? ''}',
      examId: '${json['exam_id'] ?? ''}',
      studentId: '${st['id'] ?? json['student_id'] ?? ''}',
      score: json['score'] != null
          ? double.tryParse('${json['score']}')
          : null,
      isAbsent: json['is_absent'] == true || json['is_absent'] == 1,
      comment: json['teacher_comment']?.toString() ?? json['comment']?.toString(),
      published: json['published'] == true || json['published'] == 1,
      firstName: '${st['first_name'] ?? ''}',
      lastName: '${st['last_name'] ?? ''}',
      photoUrl: st['photo_url']?.toString(),
    );
  }

  Map<String, dynamic> toBulkJson() => {
        'student_id': studentId,
        'score': score,
        'comment': comment,
        'is_absent': isAbsent,
      };
}
