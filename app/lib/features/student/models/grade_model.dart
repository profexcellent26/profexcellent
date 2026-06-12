/// Grade entry — extend for `/api/student/grades`.
class GradeModel {
  const GradeModel({
    this.id,
    this.label,
    this.scoreOutOf20,
    this.subjectName,
  });

  final String? id;
  final String? label;
  final double? scoreOutOf20;
  final String? subjectName;
}
