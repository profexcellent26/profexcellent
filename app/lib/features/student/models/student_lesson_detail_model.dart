import 'package:profexcellent/features/student/utils/student_lesson_asset_uri.dart';

class StudentLessonAttachmentModel {
  const StudentLessonAttachmentModel({
    required this.id,
    required this.name,
    required this.type,
    required this.url,
    required this.size,
  });

  final String id;
  final String name;

  /// `pdf` | `video` | `file`
  final String type;
  final String url;
  final int size;

  Uri resolvedUri() => resolveStudentLessonAssetUri(url);

  factory StudentLessonAttachmentModel.fromJson(Map<String, dynamic> json) {
    return StudentLessonAttachmentModel(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      type: '${json['type'] ?? 'file'}'.toLowerCase(),
      url: '${json['url'] ?? ''}',
      size: _int(json['size']),
    );
  }
}

class StudentLessonDetailModel {
  const StudentLessonDetailModel({
    required this.id,
    required this.groupId,
    required this.title,
    required this.subject,
    required this.teacherName,
    required this.groupName,
    required this.date,
    required this.description,
    required this.attachments,
    required this.isRead,
    required this.colorIndex,
  });

  final int id;
  final int groupId;
  final String title;
  final String subject;
  final String teacherName;
  final String groupName;
  final String date;
  final String description;
  final List<StudentLessonAttachmentModel> attachments;
  final bool isRead;
  final int colorIndex;

  factory StudentLessonDetailModel.fromJson(Map<String, dynamic> json) {
    final rawAtt = json['attachments'];
    final attachments = rawAtt is List
        ? rawAtt
            .whereType<Map>()
            .map((e) =>
                StudentLessonAttachmentModel.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <StudentLessonAttachmentModel>[];
    return StudentLessonDetailModel(
      id: _int(json['id']),
      groupId: _int(json['group_id']),
      title: '${json['title'] ?? ''}',
      subject: '${json['subject'] ?? ''}',
      teacherName: '${json['teacher_name'] ?? ''}',
      groupName: '${json['group_name'] ?? ''}',
      date: '${json['date'] ?? ''}',
      description: '${json['description'] ?? ''}',
      attachments: attachments,
      isRead: json['is_read'] == true || json['is_read'] == 1,
      colorIndex: _int(json['color_index']),
    );
  }

  StudentLessonDetailModel copyWith({bool? isRead}) {
    return StudentLessonDetailModel(
      id: id,
      groupId: groupId,
      title: title,
      subject: subject,
      teacherName: teacherName,
      groupName: groupName,
      date: date,
      description: description,
      attachments: attachments,
      isRead: isRead ?? this.isRead,
      colorIndex: colorIndex,
    );
  }
}

int _int(dynamic v) {
  if (v is int) return v;
  if (v is double) return v.round();
  return int.tryParse('$v') ?? 0;
}
