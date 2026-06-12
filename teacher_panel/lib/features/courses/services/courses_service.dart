import '../../../core/services/api_client.dart';

class CourseDto {
  CourseDto({
    required this.id,
    required this.title,
    required this.subject,
    required this.description,
    required this.groups,
    required this.lessonCount,
    required this.completedLessonCount,
    required this.updatedAt,
  });

  final int id;
  final String title;
  final String subject;
  final String description;
  final List<({int id, String name})> groups;
  final int lessonCount;
  final int completedLessonCount;
  final String updatedAt;

  factory CourseDto.fromJson(Map<String, dynamic> json) {
    final groups = (json['groups'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((g) => (id: ((g['id'] as num?) ?? 0).toInt(), name: (g['nom'] as String?) ?? ''))
        .toList(growable: false);
    return CourseDto(
      id: ((json['id'] as num?) ?? 0).toInt(),
      title: (json['titre'] as String?) ?? '',
      subject: (json['matiere'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      groups: groups,
      lessonCount: ((json['lesson_count'] as num?) ?? 0).toInt(),
      completedLessonCount: ((json['completed_lesson_count'] as num?) ?? 0).toInt(),
      updatedAt: (json['updated_at'] as String?) ?? '',
    );
  }
}

class CourseLessonDto {
  CourseLessonDto({
    required this.lessonId,
    required this.position,
    required this.title,
    required this.mimeType,
    required this.lessonDate,
  });

  final int lessonId;
  final int position;
  final String title;
  final String mimeType;
  final String lessonDate;

  factory CourseLessonDto.fromJson(Map<String, dynamic> json) {
    return CourseLessonDto(
      lessonId: ((json['lesson_id'] as num?) ?? 0).toInt(),
      position: ((json['position'] as num?) ?? 0).toInt(),
      title: (json['title'] as String?) ?? '',
      mimeType: (json['mime_type'] as String?) ?? '',
      lessonDate: (json['lesson_date'] as String?) ?? '',
    );
  }
}

class CreateCourseRequest {
  CreateCourseRequest({
    required this.titre,
    required this.matiere,
    this.description = '',
    this.groupeIds = const <int>[],
  });

  final String titre;
  final String matiere;
  final String description;
  final List<int> groupeIds;

  Map<String, dynamic> toJson() => {
        'titre': titre,
        'matiere': matiere,
        'description': description,
        'groupe_ids': groupeIds,
      };
}

class CoursesService {
  CoursesService(this._api);

  final ApiClient _api;

  Future<List<CourseDto>> getCourses() async {
    final data = await _api.getJson('/api/teacher/courses');
    return (data['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(CourseDto.fromJson)
        .toList(growable: false);
  }

  Future<int> createCourse(CreateCourseRequest req) async {
    final data = await _api.postJson('/api/teacher/courses', data: req.toJson());
    return ((data['id'] as num?) ?? 0).toInt();
  }

  Future<void> updateCourse(int id, Map<String, dynamic> body) =>
      _api.putJson('/api/teacher/courses/$id', data: body);

  Future<void> deleteCourse(int id) => _api.deleteJson('/api/teacher/courses/$id');

  Future<List<CourseLessonDto>> getCourseDetails(int id) async {
    final data = await _api.getJson('/api/teacher/courses/$id/lessons');
    return (data['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(CourseLessonDto.fromJson)
        .toList(growable: false);
  }

  Future<void> reorderLessons(int courseId, List<int> lessonIds) =>
      _api.putJson('/api/teacher/courses/$courseId/lessons/reorder', data: {'lesson_ids': lessonIds});

  Future<void> addLesson(int courseId, int lessonId, int position) =>
      _api.postJson('/api/teacher/courses/$courseId/lessons',
          data: {'lesson_id': lessonId, 'position': position});

  Future<void> removeLesson(int courseId, int lessonId) =>
      _api.deleteJson('/api/teacher/courses/$courseId/lessons/$lessonId');
}
