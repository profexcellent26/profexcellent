import 'package:flutter/foundation.dart';

@immutable
class MonthlyAttendancePoint {
  const MonthlyAttendancePoint({required this.month, required this.rate});
  final String month;
  final double rate;

  factory MonthlyAttendancePoint.fromJson(Map<String, dynamic> json) {
    return MonthlyAttendancePoint(
      month: '${json['month'] ?? ''}',
      rate: double.tryParse('${json['rate'] ?? 0}') ?? 0,
    );
  }
}

@immutable
class RatingComment {
  const RatingComment({
    required this.studentName,
    required this.rating,
    this.comment,
    required this.createdAt,
  });
  final String studentName;
  final int rating;
  final String? comment;
  final DateTime createdAt;

  factory RatingComment.fromJson(Map<String, dynamic> json) {
    return RatingComment(
      studentName: '${json['student_name'] ?? ''}',
      rating: int.tryParse('${json['rating'] ?? 0}') ?? 0,
      comment: json['comment']?.toString(),
      createdAt:
          DateTime.tryParse('${json['created_at'] ?? ''}') ?? DateTime.now(),
    );
  }
}

@immutable
class TeacherPerformanceModel {
  const TeacherPerformanceModel({
    this.avgRating = 0,
    this.ratingCount = 0,
    this.classesTaught = 0,
    this.studentsCount = 0,
    this.attendanceRate = 0,
    this.examCompletionRate = 0,
    this.monthlyAttendance = const [],
    this.ratingComments = const [],
  });

  final double avgRating;
  final int ratingCount;
  final int classesTaught;
  final int studentsCount;
  final double attendanceRate;
  final double examCompletionRate;
  final List<MonthlyAttendancePoint> monthlyAttendance;
  final List<RatingComment> ratingComments;

  factory TeacherPerformanceModel.fromJson(Map<String, dynamic> json) {
    final monthly = <MonthlyAttendancePoint>[];
    if (json['monthly_attendance'] is List) {
      for (final e in json['monthly_attendance'] as List) {
        if (e is Map) {
          monthly.add(MonthlyAttendancePoint.fromJson(
              Map<String, dynamic>.from(e)));
        }
      }
    }
    final comments = <RatingComment>[];
    if (json['rating_comments'] is List) {
      for (final e in json['rating_comments'] as List) {
        if (e is Map) {
          comments.add(
              RatingComment.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    }
    return TeacherPerformanceModel(
      avgRating: double.tryParse('${json['avg_rating'] ?? 0}') ?? 0,
      ratingCount: int.tryParse('${json['rating_count'] ?? 0}') ?? 0,
      classesTaught: int.tryParse('${json['classes_taught'] ?? 0}') ?? 0,
      studentsCount: int.tryParse('${json['students_count'] ?? 0}') ?? 0,
      attendanceRate:
          double.tryParse('${json['attendance_rate'] ?? 0}') ?? 0,
      examCompletionRate:
          double.tryParse('${json['exam_completion_rate'] ?? 0}') ?? 0,
      monthlyAttendance: monthly,
      ratingComments: comments,
    );
  }
}
