import 'package:flutter/foundation.dart';

@immutable
class GradebookSubjectLineModel {
  const GradebookSubjectLineModel({
    required this.subjectId,
    required this.subjectName,
    required this.average,
    required this.label,
    this.colorHex,
    this.examScores = const [],
    this.rankInClass,
  });

  final String subjectId;
  final String subjectName;
  final double average;
  final String label;
  final String? colorHex;
  final List<double> examScores;
  final int? rankInClass;

  factory GradebookSubjectLineModel.fromJson(Map<String, dynamic> json) {
    final scores = <double>[];
    final raw = json['exam_scores'] ?? json['scores'];
    if (raw is List) {
      for (final e in raw) {
        final d = double.tryParse('$e');
        if (d != null) scores.add(d);
      }
    }
    return GradebookSubjectLineModel(
      subjectId: '${json['subject_id'] ?? ''}',
      subjectName: '${json['subject_name'] ?? ''}',
      average: double.tryParse('${json['average'] ?? json['weighted_average'] ?? 0}') ?? 0,
      label: '${json['label'] ?? ''}',
      colorHex: json['color_hex']?.toString(),
      examScores: scores,
      rankInClass: int.tryParse('${json['rank_in_class'] ?? ''}'),
    );
  }
}

@immutable
class StudentGradebookModel {
  const StudentGradebookModel({
    required this.overallAverage,
    required this.rankText,
    required this.trend,
    required this.subjects,
    this.academicYear = '',
  });

  final double overallAverage;
  final String rankText;
  final String trend;
  final List<GradebookSubjectLineModel> subjects;
  final String academicYear;

  factory StudentGradebookModel.fromJson(Map<String, dynamic> json) {
    final subs = <GradebookSubjectLineModel>[];
    final raw = json['subjects'];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) {
          subs.add(GradebookSubjectLineModel.fromJson(
            Map<String, dynamic>.from(e),
          ));
        }
      }
    }
    return StudentGradebookModel(
      overallAverage:
          double.tryParse('${json['overall_average'] ?? json['average'] ?? 0}') ??
              0,
      rankText: '${json['rank_text'] ?? json['rank'] ?? ''}',
      trend: '${json['trend'] ?? 'stable'}',
      subjects: subs,
      academicYear: '${json['academic_year'] ?? ''}',
    );
  }
}

@immutable
class ClassGradebookRowModel {
  const ClassGradebookRowModel({
    required this.studentId,
    required this.fullName,
    required this.overallAverage,
    required this.passed,
    this.rank = 0,
    this.subjectAverages = const {},
  });

  final String studentId;
  final String fullName;
  final double overallAverage;
  final bool passed;
  final int rank;
  final Map<String, double> subjectAverages;

  factory ClassGradebookRowModel.fromJson(Map<String, dynamic> json) {
    final m = <String, double>{};
    final raw = json['subject_averages'];
    if (raw is Map) {
      raw.forEach((k, v) {
        final d = double.tryParse('$v');
        if (d != null) m['$k'] = d;
      });
    }
    return ClassGradebookRowModel(
      studentId: '${json['student_id'] ?? json['id'] ?? ''}',
      fullName: '${json['full_name'] ?? json['name'] ?? ''}',
      overallAverage:
          double.tryParse('${json['overall_average'] ?? 0}') ?? 0,
      passed: json['passed'] == true || json['passed'] == 1,
      rank: int.tryParse('${json['rank'] ?? 0}') ?? 0,
      subjectAverages: m,
    );
  }
}

@immutable
class ClassGradebookOverviewModel {
  const ClassGradebookOverviewModel({
    required this.rows,
    required this.passRate,
    required this.classAverage,
    required this.highest,
    required this.lowest,
    this.subjectPerformance = const {},
  });

  final List<ClassGradebookRowModel> rows;
  final double passRate;
  final double classAverage;
  final double highest;
  final double lowest;
  final Map<String, double> subjectPerformance;

  factory ClassGradebookOverviewModel.fromJson(Map<String, dynamic> json) {
    final rows = <ClassGradebookRowModel>[];
    final rawRows = json['rows'] ?? json['students'];
    if (rawRows is List) {
      for (final e in rawRows) {
        if (e is Map) {
          rows.add(ClassGradebookRowModel.fromJson(
            Map<String, dynamic>.from(e),
          ));
        }
      }
    }
    final sp = <String, double>{};
    final rawSp = json['subject_performance'];
    if (rawSp is Map) {
      rawSp.forEach((k, v) {
        final d = double.tryParse('$v');
        if (d != null) sp['$k'] = d;
      });
    }
    return ClassGradebookOverviewModel(
      rows: rows,
      passRate: double.tryParse('${json['pass_rate'] ?? 0}') ?? 0,
      classAverage: double.tryParse('${json['class_average'] ?? 0}') ?? 0,
      highest: double.tryParse('${json['highest'] ?? 0}') ?? 0,
      lowest: double.tryParse('${json['lowest'] ?? 0}') ?? 0,
      subjectPerformance: sp,
    );
  }
}
