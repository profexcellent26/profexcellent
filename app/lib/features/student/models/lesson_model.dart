import 'package:profexcellent/features/student/models/dashboard_summary_model.dart';

/// Lesson row for dashboard cards and `/student/lessons` list.
class LessonModel {
  const LessonModel({
    this.id,
    this.title,
    this.subjectName,
    this.createdAt,
    this.dateLabel,
    this.isNew = false,
    this.attachmentCount = 0,
    this.colorIndex = 0,
    this.teacherName,
    this.groupId,
    this.groupName,
    this.pdfCount = 0,
    this.videoCount = 0,
    this.fileCount = 0,
  });

  final String? id;
  final String? title;
  final String? subjectName;
  final DateTime? createdAt;

  /// Display date string when API returns `Y-m-d`.
  final String? dateLabel;
  final bool isNew;
  final int attachmentCount;
  final int colorIndex;
  final String? teacherName;
  final String? groupId;
  final String? groupName;
  final int pdfCount;
  final int videoCount;
  final int fileCount;

  factory LessonModel.fromDashboardRecent(
    DashboardRecentLesson r, {
    required int colorIndex,
  }) {
    final ac = r.attachmentCount;
    return LessonModel(
      id: '${r.id}',
      title: r.title,
      subjectName: r.subject,
      dateLabel: r.date,
      isNew: r.isNew,
      attachmentCount: ac,
      colorIndex: colorIndex,
      fileCount: ac > 0 ? 1 : 0,
    );
  }

  factory LessonModel.fromStudentLessonsJson(Map<String, dynamic> json) {
    return LessonModel(
      id: '${json['id'] ?? ''}',
      groupId: '${json['group_id'] ?? ''}',
      groupName: '${json['group_name'] ?? ''}',
      title: '${json['title'] ?? ''}',
      subjectName: '${json['subject'] ?? ''}',
      teacherName: '${json['teacher_name'] ?? ''}',
      dateLabel: '${json['date'] ?? ''}',
      isNew: json['is_new'] == true || json['is_new'] == 1,
      pdfCount: _int(json['pdf_count']),
      videoCount: _int(json['video_count']),
      fileCount: _int(json['file_count']),
      attachmentCount: _int(json['file_count']),
      colorIndex: _int(json['color_index']),
    );
  }
}

int _int(dynamic v) {
  if (v is int) return v;
  if (v is double) return v.round();
  return int.tryParse('$v') ?? 0;
}
