/// Typed payload for `GET /api/student/dashboard/summary`.
class DashboardSummaryModel {
  const DashboardSummaryModel({
    required this.student,
    required this.todayClasses,
    required this.groups,
    required this.recentLessons,
    required this.upcomingHomework,
    required this.progress,
  });

  final DashboardStudentInfo student;
  final List<DashboardTodayClass> todayClasses;
  final List<DashboardGroupCard> groups;
  final List<DashboardRecentLesson> recentLessons;
  final List<DashboardHomeworkRow> upcomingHomework;
  final DashboardProgressStats progress;

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> json) {
    return DashboardSummaryModel(
      student: DashboardStudentInfo.fromJson(
        Map<String, dynamic>.from(json['student'] as Map? ?? {}),
      ),
      todayClasses: (json['today_classes'] as List?)
              ?.whereType<Map>()
              .map((e) => DashboardTodayClass.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      groups: (json['groups'] as List?)
              ?.whereType<Map>()
              .map((e) => DashboardGroupCard.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      recentLessons: (json['recent_lessons'] as List?)
              ?.whereType<Map>()
              .map((e) => DashboardRecentLesson.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      upcomingHomework: (json['upcoming_homework'] as List?)
              ?.whereType<Map>()
              .map((e) => DashboardHomeworkRow.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      progress: DashboardProgressStats.fromJson(
        Map<String, dynamic>.from(json['progress'] as Map? ?? {}),
      ),
    );
  }
}

class DashboardStudentInfo {
  const DashboardStudentInfo({
    required this.id,
    required this.name,
    required this.avatarInitials,
  });

  final int id;
  final String name;
  final String avatarInitials;

  factory DashboardStudentInfo.fromJson(Map<String, dynamic> json) {
    return DashboardStudentInfo(
      id: _int(json['id']),
      name: _string(json['name']),
      avatarInitials: _string(json['avatar_initials']),
    );
  }
}

class DashboardTodayClass {
  const DashboardTodayClass({
    required this.id,
    required this.subject,
    required this.teacherName,
    required this.startTime,
    required this.isLiveNow,
  });

  final int id;
  final String subject;
  final String teacherName;
  final String startTime;
  final bool isLiveNow;

  factory DashboardTodayClass.fromJson(Map<String, dynamic> json) {
    return DashboardTodayClass(
      id: _int(json['id']),
      subject: _string(json['subject']),
      teacherName: _string(json['teacher_name']),
      startTime: _string(json['start_time']),
      isLiveNow: json['is_live_now'] == true || json['is_live_now'] == 1,
    );
  }
}

class DashboardGroupCard {
  const DashboardGroupCard({
    required this.id,
    required this.name,
    required this.subject,
    required this.teacherName,
    required this.colorIndex,
    required this.nextSession,
  });

  final int id;
  final String name;
  final String subject;
  final String teacherName;
  final int colorIndex;
  /// ISO-like `Y-m-d H:i` from API, may be empty.
  final String nextSession;

  factory DashboardGroupCard.fromJson(Map<String, dynamic> json) {
    return DashboardGroupCard(
      id: _int(json['id']),
      name: _string(json['name']),
      subject: _string(json['subject']),
      teacherName: _string(json['teacher_name']),
      colorIndex: _int(json['color_index']),
      nextSession: _string(json['next_session']),
    );
  }
}

class DashboardRecentLesson {
  const DashboardRecentLesson({
    required this.id,
    required this.title,
    required this.subject,
    required this.date,
    required this.isNew,
    required this.attachmentCount,
  });

  final int id;
  final String title;
  final String subject;
  final String date;
  final bool isNew;
  final int attachmentCount;

  factory DashboardRecentLesson.fromJson(Map<String, dynamic> json) {
    return DashboardRecentLesson(
      id: _int(json['id']),
      title: _string(json['title']),
      subject: _string(json['subject']),
      date: _string(json['date']),
      isNew: json['is_new'] == true || json['is_new'] == 1,
      attachmentCount: _int(json['attachment_count']),
    );
  }
}

class DashboardHomeworkRow {
  const DashboardHomeworkRow({
    required this.id,
    required this.title,
    required this.subject,
    required this.dueDate,
    required this.status,
  });

  final int id;
  final String title;
  final String subject;
  final String dueDate;
  final String status;

  factory DashboardHomeworkRow.fromJson(Map<String, dynamic> json) {
    return DashboardHomeworkRow(
      id: _int(json['id']),
      title: _string(json['title']),
      subject: _string(json['subject']),
      dueDate: _string(json['due_date']),
      status: _string(json['status']),
    );
  }
}

class DashboardProgressStats {
  const DashboardProgressStats({
    this.attendancePct,
    this.avgGrade,
    this.homeworkCompletionPct,
  });

  final double? attendancePct;
  final double? avgGrade;
  final double? homeworkCompletionPct;

  factory DashboardProgressStats.fromJson(Map<String, dynamic> json) {
    return DashboardProgressStats(
      attendancePct: _optionalDouble(json['attendance_pct']),
      avgGrade: _optionalDouble(json['avg_grade']),
      homeworkCompletionPct: _optionalDouble(json['homework_completion_pct']),
    );
  }
}

String _string(dynamic v) => v == null ? '' : v.toString().trim();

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
