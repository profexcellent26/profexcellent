import '../../../core/services/api_client.dart';

/// Body for [StudentsService.createStudent]. Maps to `POST /api/teacher/students`.
class CreateStudentRequest {
  CreateStudentRequest({
    required this.prenom,
    required this.nom,
    required this.email,
    required this.groupeId,
    this.telephone = '',
    this.parentNom = '',
    this.parentEmail = '',
    this.parentTelephone = '',
  });

  final String prenom;
  final String nom;
  final String email;
  final String telephone;
  final int groupeId;
  final String parentNom;
  final String parentEmail;
  final String parentTelephone;

  Map<String, dynamic> toJson() => {
        'prenom': prenom,
        'nom': nom,
        'email': email,
        'telephone': telephone,
        'groupe_id': groupeId,
        'parent_nom': parentNom,
        'parent_email': parentEmail,
        'parent_telephone': parentTelephone,
      };
}

/// Single student row returned by `GET /api/teacher/students`.
class StudentDto {
  StudentDto({
    required this.id,
    required this.fullName,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.groups,
    required this.attendancePct,
    required this.avgGrade,
  });

  final int id;
  final String fullName;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final List<({int id, String name})> groups;
  final double? attendancePct;
  final double? avgGrade;

  factory StudentDto.fromJson(Map<String, dynamic> json) {
    final rawGroups = (json['groups'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((g) {
          final gid = (g['id'] as num?)?.toInt() ?? 0;
          return (id: gid, name: (g['nom'] as String?) ?? '');
        })
        .where((g) => g.id > 0)
        .toList(growable: false);
    final prenom = (json['prenom'] as String?) ?? '';
    final nom = (json['nom'] as String?) ?? '';
    final fullName = ((json['full_name'] as String?) ?? ('$prenom $nom').trim());
    return StudentDto(
      id: (json['id'] as num).toInt(),
      fullName: fullName,
      firstName: prenom,
      lastName: nom,
      email: (json['email'] as String?) ?? '',
      phone: (json['telephone'] as String?) ?? '',
      groups: rawGroups,
      attendancePct: (json['attendance_pct'] as num?)?.toDouble(),
      avgGrade: (json['avg_grade'] as num?)?.toDouble(),
    );
  }

  String get initials {
    final a = firstName.isNotEmpty ? firstName[0] : '';
    final b = lastName.isNotEmpty ? lastName[0] : '';
    return ('$a$b').toUpperCase();
  }
}

class StudentsService {
  StudentsService(this._api);

  final ApiClient _api;

  Future<List<StudentDto>> getStudents({int? groupId, String? search}) async {
    final query = <String, dynamic>{};
    if (groupId != null && groupId > 0) query['group_id'] = groupId;
    if (search != null && search.trim().isNotEmpty) query['search'] = search.trim();
    final data = await _api.getJson('/api/teacher/students', query: query.isEmpty ? null : query);
    final items = (data['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(StudentDto.fromJson)
        .toList(growable: false);
    return items;
  }

  Future<List<StudentDto>> searchStudents(String query) => getStudents(search: query);

  Future<Map<String, dynamic>> createStudent(CreateStudentRequest req) =>
      _api.postJson('/api/teacher/students', data: req.toJson());

  Future<void> updateStudent(
    int id, {
    String? prenom,
    String? nom,
    String? email,
    String? telephone,
  }) async {
    final body = <String, dynamic>{
      if (prenom != null) 'prenom': prenom,
      if (nom != null) 'nom': nom,
      if (email != null) 'email': email,
      if (telephone != null) 'telephone': telephone,
    };
    if (body.isEmpty) return;
    await _api.putJson('/api/teacher/students/$id', data: body);
  }

  Future<void> removeStudent(int id) => _api.deleteJson('/api/teacher/students/$id');

  Future<void> moveStudentGroup(int id, int fromGroup, int toGroup) =>
      _api.putJson('/api/teacher/students/$id/move-group', data: {
        'from_group_id': fromGroup,
        'to_group_id': toGroup,
      });
}
