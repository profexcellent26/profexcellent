import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

/// Repository for all Teacher Panel API calls.
/// Uses [ProfSchoolApiClient] (Dio) — same pattern as admin_v2 repositories.
class ProfV2Repository {
  ProfV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  // ── Dashboard ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> fetchDashboard() async {
    final res = await _client.get('/v2/prof/dashboard');
    return _map(res.data);
  }

  // ── Étudiants ──────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> fetchEtudiants() async {
    final res = await _client.get('/v2/prof/etudiants');
    return _list(res.data);
  }

  Future<Map<String, dynamic>> fetchEtudiant(String id) async {
    final res = await _client.get('/v2/prof/etudiants/$id');
    return _map(res.data);
  }

  Future<void> createEtudiant(Map<String, dynamic> body) async {
    await _client.post('/v2/prof/etudiants', data: body);
  }

  Future<void> updateEtudiant(String id, Map<String, dynamic> body) async {
    await _client.dio.put('/v2/prof/etudiants/$id', data: body);
  }

  Future<void> deleteEtudiant(String id) async {
    await _client.dio.delete('/v2/prof/etudiants/$id');
  }

  // ── Groupes ────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> fetchGroupes() async {
    final res = await _client.get('/v2/prof/groupes');
    return _list(res.data);
  }

  Future<void> createGroupe(Map<String, dynamic> body) async {
    await _client.post('/v2/prof/groupes', data: body);
  }

  Future<void> updateGroupe(String id, Map<String, dynamic> body) async {
    await _client.dio.put('/v2/prof/groupes/$id', data: body);
  }

  Future<void> deleteGroupe(String id) async {
    await _client.dio.delete('/v2/prof/groupes/$id');
  }

  // ── Matières ───────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> fetchMatieres() async {
    final res = await _client.get('/v2/prof/matieres');
    return _list(res.data);
  }

  Future<void> createMatiere(Map<String, dynamic> body) async {
    await _client.post('/v2/prof/matieres', data: body);
  }

  Future<void> updateMatiere(String id, Map<String, dynamic> body) async {
    await _client.dio.put('/v2/prof/matieres/$id', data: body);
  }

  Future<void> deleteMatiere(String id) async {
    await _client.dio.delete('/v2/prof/matieres/$id');
  }

  // ── Séances ────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> fetchSeances() async {
    final res = await _client.get('/v2/prof/seances');
    return _list(res.data);
  }

  Future<void> createSeance(Map<String, dynamic> body) async {
    await _client.post('/v2/prof/seances', data: body);
  }

  Future<void> updateSeance(String id, Map<String, dynamic> body) async {
    await _client.dio.put('/v2/prof/seances/$id', data: body);
  }

  Future<void> deleteSeance(String id) async {
    await _client.dio.delete('/v2/prof/seances/$id');
  }

  // ── Présences ──────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> fetchPresences(String seanceId) async {
    final res =
        await _client.get('/v2/prof/seances/$seanceId/presences');
    return _list(res.data);
  }

  Future<List<Map<String, dynamic>>> fetchAllPresences() async {
    final res = await _client.get('/v2/prof/presences');
    return _list(res.data);
  }

  Future<void> savePresences(
      String seanceId, List<Map<String, dynamic>> presences) async {
    await _client.post('/v2/prof/seances/$seanceId/presences',
        data: {'presences': presences});
  }

  Future<void> updatePresence(String id, String statut) async {
    await _client.dio
        .patch('/v2/prof/presences/$id', data: {'statut': statut});
  }

  // ── Examens ────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> fetchExams() async {
    final res = await _client.get('/v2/prof/exams');
    return _list(res.data);
  }

  Future<void> createExam(Map<String, dynamic> body) async {
    await _client.post('/v2/prof/exams', data: body);
  }

  Future<void> updateExam(String id, Map<String, dynamic> body) async {
    await _client.dio.put('/v2/prof/exams/$id', data: body);
  }

  Future<void> saveExamResults(
      String examId, List<Map<String, dynamic>> results) async {
    await _client
        .post('/v2/prof/exams/$examId/results', data: {'results': results});
  }

  Future<List<Map<String, dynamic>>> fetchExamGrades(String examId) async {
    final res = await _client.get('/v2/prof/exams/$examId/results');
    return _list(res.data);
  }

  // ── Rapports ───────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> fetchRapports() async {
    final res = await _client.get('/v2/prof/rapports');
    return _list(res.data);
  }

  Future<void> saveRapport(Map<String, dynamic> body) async {
    await _client.post('/v2/prof/rapports', data: body);
  }

  // ── Finance ────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> fetchFinance() async {
    final res = await _client.get('/v2/prof/finance');
    return _map(res.data);
  }

  Future<List<Map<String, dynamic>>> fetchPaiements() async {
    final res = await _client.get('/v2/prof/paiements');
    return _list(res.data);
  }

  Future<void> updateFinanceConfig(Map<String, dynamic> body) async {
    await _client.dio.put('/v2/prof/finance/config', data: body);
  }

  // ── Emploi du temps ────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> fetchEmploiDuTemps() async {
    final res = await _client.get('/v2/prof/emploi-du-temps');
    return _list(res.data);
  }

  // ── Paramètres ─────────────────────────────────────────────────────
  Future<Map<String, dynamic>> fetchProfile() async {
    final res = await _client.get('/v2/prof/profile');
    return _map(res.data);
  }

  Future<void> updateProfile(Map<String, dynamic> body) async {
    await _client.dio.put('/v2/prof/profile', data: body);
  }

  Future<void> changePassword(Map<String, dynamic> body) async {
    await _client.post('/v2/prof/change-password', data: body);
  }

  // ── Helpers ────────────────────────────────────────────────────────
  Map<String, dynamic> _map(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return {};
  }

  List<Map<String, dynamic>> _list(dynamic data) {
    if (data is List) {
      return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    if (data is Map && data['data'] is List) {
      return (data['data'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    return [];
  }
}
