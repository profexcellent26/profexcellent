import 'package:profexcellent/features/student/models/dashboard_summary_model.dart';

/// Homework assignment for centre élève lists and detail.
class HomeworkModel {
  const HomeworkModel({
    required this.id,
    required this.title,
    required this.subject,
    required this.teacherName,
    required this.description,
    required this.dueDateYmd,
    required this.status,
    this.submittedAt,
    this.teacherFeedback,
    this.submissionCount = 0,
    this.totalStudents = 0,
    this.attachments = const [],
    this.textAnswer,
    this.filePath,
    this.fileName,
    this.grade,
  });

  final int id;
  final String title;
  final String subject;
  final String teacherName;
  final String description;

  /// Due date as `Y-m-d` or empty.
  final String dueDateYmd;

  /// `pending` | `submitted` | `overdue`
  final String status;
  final DateTime? submittedAt;
  final String? teacherFeedback;
  final int submissionCount;
  final int totalStudents;
  final List<Map<String, dynamic>> attachments;

  final String? textAnswer;
  final String? filePath;
  final String? fileName;
  final double? grade;

  DateTime? get dueDateParsed {
    final raw = dueDateYmd.trim();
    if (raw.length >= 10) {
      return DateTime.tryParse(raw.substring(0, 10));
    }
    return null;
  }

  factory HomeworkModel.fromDashboardHomework(DashboardHomeworkRow r) {
    final raw = r.dueDate.trim();
    final st = _normalizeStatus(r.status);
    return HomeworkModel(
      id: r.id,
      title: r.title,
      subject: r.subject,
      teacherName: '',
      description: '',
      dueDateYmd: raw.length >= 10 ? raw.substring(0, 10) : raw,
      status: st,
      submissionCount: 0,
      totalStudents: 0,
    );
  }

  factory HomeworkModel.fromApiListJson(Map<String, dynamic> json) {
    return HomeworkModel(
      id: _int(json['id']),
      title: _string(json['title']),
      subject: _string(json['subject']),
      teacherName: _string(json['teacher_name']),
      description: _string(json['description']),
      dueDateYmd: _dueDateString(json['due_date']),
      status: _normalizeStatus('${json['status'] ?? ''}'),
      submittedAt: _parseIso(json['submitted_at']),
      teacherFeedback: _nullableString(json['teacher_feedback']),
      submissionCount: _int(json['submission_count']),
      totalStudents: _int(json['total_students']),
      attachments: _attachments(json['attachments']),
    );
  }

  factory HomeworkModel.fromApiDetailJson(Map<String, dynamic> json) {
    return HomeworkModel(
      id: _int(json['id']),
      title: _string(json['title']),
      subject: _string(json['subject']),
      teacherName: _string(json['teacher_name']),
      description: _string(json['description']),
      dueDateYmd: _dueDateString(json['due_date']),
      status: _normalizeStatus('${json['status'] ?? ''}'),
      submittedAt: _parseIso(json['submitted_at']),
      teacherFeedback: _nullableString(json['teacher_feedback']),
      submissionCount: _int(json['submission_count']),
      totalStudents: _int(json['total_students']),
      attachments: _attachments(json['attachments']),
      textAnswer: _nullableString(json['text_answer']),
      filePath: _nullableString(json['file_path']),
      fileName: _nullableString(json['file_name']),
      grade: _optionalDouble(json['grade']),
    );
  }

  HomeworkModel copyWith({
    int? id,
    String? title,
    String? subject,
    String? teacherName,
    String? description,
    String? dueDateYmd,
    String? status,
    DateTime? submittedAt,
    String? teacherFeedback,
    int? submissionCount,
    int? totalStudents,
    List<Map<String, dynamic>>? attachments,
    String? textAnswer,
    String? filePath,
    String? fileName,
    double? grade,
  }) {
    return HomeworkModel(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      teacherName: teacherName ?? this.teacherName,
      description: description ?? this.description,
      dueDateYmd: dueDateYmd ?? this.dueDateYmd,
      status: status ?? this.status,
      submittedAt: submittedAt ?? this.submittedAt,
      teacherFeedback: teacherFeedback ?? this.teacherFeedback,
      submissionCount: submissionCount ?? this.submissionCount,
      totalStudents: totalStudents ?? this.totalStudents,
      attachments: attachments ?? this.attachments,
      textAnswer: textAnswer ?? this.textAnswer,
      filePath: filePath ?? this.filePath,
      fileName: fileName ?? this.fileName,
      grade: grade ?? this.grade,
    );
  }
}

String _normalizeStatus(String raw) {
  final s = raw.trim().toLowerCase();
  if (s.contains('submit')) return 'submitted';
  if (s.contains('overdue')) return 'overdue';
  if (s.contains('pending')) return 'pending';
  return s.isEmpty ? 'pending' : s;
}

String _string(dynamic v) => v == null ? '' : v.toString().trim();

String? _nullableString(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return s.isEmpty ? null : s;
}

int _int(dynamic v) {
  if (v is int) return v;
  if (v is double) return v.round();
  return int.tryParse('$v') ?? 0;
}

double? _optionalDouble(dynamic v) {
  if (v == null) return null;
  if (v is double) return v;
  if (v is int) return v.toDouble();
  return double.tryParse('$v');
}

String _dueDateString(dynamic v) {
  final s = _string(v);
  if (s.length >= 10) return s.substring(0, 10);
  return s;
}

DateTime? _parseIso(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  if (s.isEmpty) return null;
  return DateTime.tryParse(s);
}

List<Map<String, dynamic>> _attachments(dynamic v) {
  if (v is! List) return [];
  return v
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
}
