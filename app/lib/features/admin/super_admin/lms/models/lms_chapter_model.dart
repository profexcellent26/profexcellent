class LmsChapterModel {
  const LmsChapterModel({
    required this.id,
    required this.courseId,
    required this.title,
    required this.sequence,
    required this.contentCount,
  });

  final String id;
  final String courseId;
  final String title;
  final int sequence;
  final int contentCount;

  LmsChapterModel copyWith({
    String? id,
    String? courseId,
    String? title,
    int? sequence,
    int? contentCount,
  }) {
    return LmsChapterModel(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      sequence: sequence ?? this.sequence,
      contentCount: contentCount ?? this.contentCount,
    );
  }
}
