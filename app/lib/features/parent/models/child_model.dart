/// Single child summary from `/api/parent/dashboard` or `/api/parent/children`.
class ChildSummary {
  const ChildSummary({
    required this.id,
    required this.name,
    required this.initials,
    required this.groupName,
    required this.subject,
    this.attendancePct,
    this.avgGrade,
    this.homeworkCompletionPct,
    this.pendingHomeworkCount = 0,
    this.hasLiveNow = false,
    this.recentGrades = const [],
    this.upcomingClasses = const [],
  });

  final int id;
  final String name;
  final String initials;
  final String groupName;
  final String subject;
  final double? attendancePct;
  final double? avgGrade;
  final double? homeworkCompletionPct;
  final int pendingHomeworkCount;
  final bool hasLiveNow;
  final List<RecentGradeItem> recentGrades;
  final List<UpcomingClassItem> upcomingClasses;

  factory ChildSummary.fromJson(Map<String, dynamic> j) {
    List<RecentGradeItem> rg = [];
    final rgr = j['recent_grades'];
    if (rgr is List) {
      rg = rgr
          .whereType<Map>()
          .map((e) => RecentGradeItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    List<UpcomingClassItem> uc = [];
    final ucr = j['upcoming_classes'];
    if (ucr is List) {
      uc = ucr
          .whereType<Map>()
          .map((e) => UpcomingClassItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return ChildSummary(
      id: int.tryParse('${j['id'] ?? 0}'.trim()) ?? 0,
      name: '${j['name'] ?? ''}'.trim(),
      initials: '${j['initials'] ?? ''}'.trim(),
      groupName: '${j['group_name'] ?? ''}'.trim(),
      subject: '${j['subject'] ?? ''}'.trim(),
      attendancePct: _dbl(j['attendance_pct']),
      avgGrade: _dbl(j['avg_grade']),
      homeworkCompletionPct: _dbl(j['homework_completion_pct']),
      pendingHomeworkCount:
          int.tryParse('${j['pending_homework_count'] ?? 0}'.trim()) ?? 0,
      hasLiveNow: j['has_live_now'] == true,
      recentGrades: rg,
      upcomingClasses: uc,
    );
  }

  static double? _dbl(dynamic v) {
    if (v == null) return null;
    return double.tryParse('$v'.trim());
  }
}

class RecentGradeItem {
  const RecentGradeItem({
    required this.subject,
    required this.grade,
    required this.date,
  });

  final String subject;
  final double grade;
  final String date;

  factory RecentGradeItem.fromJson(Map<String, dynamic> j) {
    return RecentGradeItem(
      subject: '${j['subject'] ?? ''}'.trim(),
      grade: double.tryParse('${j['grade'] ?? 0}'.trim()) ?? 0,
      date: '${j['date'] ?? ''}'.trim(),
    );
  }
}

class UpcomingClassItem {
  const UpcomingClassItem({
    required this.subject,
    required this.time,
    required this.teacherName,
  });

  final String subject;
  final String time;
  final String teacherName;

  factory UpcomingClassItem.fromJson(Map<String, dynamic> j) {
    return UpcomingClassItem(
      subject: '${j['subject'] ?? ''}'.trim(),
      time: '${j['time'] ?? ''}'.trim(),
      teacherName: '${j['teacher_name'] ?? ''}'.trim(),
    );
  }
}
