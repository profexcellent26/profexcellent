import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/teacher/prof_v2/data/prof_v2_repository.dart';

/// Central state manager for the Teacher Panel.
/// Uses ChangeNotifier (same as admin_v2 providers).
class ProfV2Provider extends ChangeNotifier {
  ProfV2Provider(this._repo);

  final ProfV2Repository _repo;

  // ── Loading / error ────────────────────────────────────────────────
  bool _loading = false;
  bool get loading => _loading;

  String? _error;
  String? get error => _error;

  void _setLoading(bool v) {
    _loading = v;
    notifyListeners();
  }

  void _setError(String? e) {
    _error = e;
    notifyListeners();
  }

  // ── Dashboard ──────────────────────────────────────────────────────
  Map<String, dynamic>? _dashboard;
  Map<String, dynamic>? get dashboard => _dashboard;

  Future<void> loadDashboard() async {
    _setLoading(true);
    _setError(null);
    try {
      _dashboard = await _repo.fetchDashboard();
    } catch (e) {
      _setError('$e');
    } finally {
      _setLoading(false);
    }
  }

  // ── Étudiants ──────────────────────────────────────────────────────
  List<Map<String, dynamic>> _etudiants = [];
  List<Map<String, dynamic>> get etudiants => _etudiants;

  Future<void> loadEtudiants() async {
    try {
      _etudiants = await _repo.fetchEtudiants();
      notifyListeners();
    } catch (e) {
      debugPrint('[ProfV2] loadEtudiants: $e');
    }
  }

  Future<bool> createEtudiant(Map<String, dynamic> body) async {
    try {
      await _repo.createEtudiant(body);
      await loadEtudiants();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  Future<bool> updateEtudiant(String id, Map<String, dynamic> body) async {
    try {
      await _repo.updateEtudiant(id, body);
      await loadEtudiants();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  Future<bool> deleteEtudiant(String id) async {
    try {
      await _repo.deleteEtudiant(id);
      await loadEtudiants();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  // ── Groupes ────────────────────────────────────────────────────────
  List<Map<String, dynamic>> _groupes = [];
  List<Map<String, dynamic>> get groupes => _groupes;

  Future<void> loadGroupes() async {
    try {
      _groupes = await _repo.fetchGroupes();
      notifyListeners();
    } catch (e) {
      debugPrint('[ProfV2] loadGroupes: $e');
    }
  }

  Future<bool> createGroupe(Map<String, dynamic> body) async {
    try {
      await _repo.createGroupe(body);
      await loadGroupes();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  Future<bool> updateGroupe(String id, Map<String, dynamic> body) async {
    try {
      await _repo.updateGroupe(id, body);
      await loadGroupes();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  Future<bool> deleteGroupe(String id) async {
    try {
      await _repo.deleteGroupe(id);
      await loadGroupes();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  // ── Matières ───────────────────────────────────────────────────────
  List<Map<String, dynamic>> _matieres = [];
  List<Map<String, dynamic>> get matieres => _matieres;

  Future<void> loadMatieres() async {
    try {
      _matieres = await _repo.fetchMatieres();
      notifyListeners();
    } catch (e) {
      debugPrint('[ProfV2] loadMatieres: $e');
    }
  }

  Future<bool> createMatiere(Map<String, dynamic> body) async {
    try {
      await _repo.createMatiere(body);
      await loadMatieres();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  Future<bool> updateMatiere(String id, Map<String, dynamic> body) async {
    try {
      await _repo.updateMatiere(id, body);
      await loadMatieres();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  Future<bool> deleteMatiere(String id) async {
    try {
      await _repo.deleteMatiere(id);
      await loadMatieres();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  // ── Séances ────────────────────────────────────────────────────────
  List<Map<String, dynamic>> _seances = [];
  List<Map<String, dynamic>> get seances => _seances;

  Future<void> loadSeances() async {
    try {
      _seances = await _repo.fetchSeances();
      notifyListeners();
    } catch (e) {
      debugPrint('[ProfV2] loadSeances: $e');
    }
  }

  Future<bool> createSeance(Map<String, dynamic> body) async {
    try {
      await _repo.createSeance(body);
      await loadSeances();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  Future<bool> updateSeance(String id, Map<String, dynamic> body) async {
    try {
      await _repo.updateSeance(id, body);
      await loadSeances();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  Future<bool> deleteSeance(String id) async {
    try {
      await _repo.deleteSeance(id);
      await loadSeances();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  // ── Présences ──────────────────────────────────────────────────────
  List<Map<String, dynamic>> _presences = [];
  List<Map<String, dynamic>> get presences => _presences;

  Future<void> loadPresences([String? seanceId]) async {
    try {
      _presences = seanceId != null
          ? await _repo.fetchPresences(seanceId)
          : await _repo.fetchAllPresences();
      notifyListeners();
    } catch (e) {
      debugPrint('[ProfV2] loadPresences: $e');
    }
  }

  Future<bool> savePresences(
      String seanceId, List<Map<String, dynamic>> data) async {
    try {
      await _repo.savePresences(seanceId, data);
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  Future<bool> updatePresence(dynamic id, String statut) async {
    try {
      await _repo.updatePresence('$id', statut);
      await loadPresences();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  // ── Examens ────────────────────────────────────────────────────────
  List<Map<String, dynamic>> _exams = [];
  List<Map<String, dynamic>> get exams => _exams;

  Future<void> loadExams() async {
    try {
      _exams = await _repo.fetchExams();
      notifyListeners();
    } catch (e) {
      debugPrint('[ProfV2] loadExams: $e');
    }
  }

  Future<bool> createExam(Map<String, dynamic> body) async {
    try {
      await _repo.createExam(body);
      await loadExams();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  Future<bool> updateExam(String id, Map<String, dynamic> body) async {
    try {
      await _repo.updateExam(id, body);
      await loadExams();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  Future<bool> saveExamResults(
      String examId, List<Map<String, dynamic>> results) async {
    try {
      await _repo.saveExamResults(examId, results);
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  // ── Exam Grades (per-exam notes) ────────────────────────────────────
  List<Map<String, dynamic>> _examGrades = [];
  List<Map<String, dynamic>> get examGrades => _examGrades;

  Future<void> loadExamGrades(String examId) async {
    try {
      _examGrades = await _repo.fetchExamGrades(examId);
      notifyListeners();
    } catch (e) {
      debugPrint('[ProfV2] loadExamGrades: $e');
    }
  }

  Future<bool> saveExamGrades(
      String examId, List<Map<String, dynamic>> grades) async {
    try {
      await _repo.saveExamResults(examId, grades);
      await loadExamGrades(examId);
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  // ── Rapports ───────────────────────────────────────────────────────
  List<Map<String, dynamic>> _rapports = [];
  List<Map<String, dynamic>> get rapports => _rapports;

  Future<void> loadRapports() async {
    try {
      _rapports = await _repo.fetchRapports();
      notifyListeners();
    } catch (e) {
      debugPrint('[ProfV2] loadRapports: $e');
    }
  }

  Future<bool> saveRapport(Map<String, dynamic> body) async {
    try {
      await _repo.saveRapport(body);
      await loadRapports();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  // ── Finance ────────────────────────────────────────────────────────
  Map<String, dynamic>? _finance;
  Map<String, dynamic>? get finance => _finance;

  List<Map<String, dynamic>> _paiements = [];
  List<Map<String, dynamic>> get paiements => _paiements;

  Future<void> loadFinance() async {
    _setLoading(true);
    try {
      _finance = await _repo.fetchFinance();
      _paiements = await _repo.fetchPaiements();
      notifyListeners();
    } catch (e) {
      debugPrint('[ProfV2] loadFinance: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateFinanceConfig(Map<String, dynamic> body) async {
    try {
      await _repo.updateFinanceConfig(body);
      await loadFinance();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  // ── Emploi du temps ────────────────────────────────────────────────
  List<Map<String, dynamic>> _emploiDuTemps = [];
  List<Map<String, dynamic>> get emploiDuTemps => _emploiDuTemps;

  Future<void> loadEmploiDuTemps() async {
    try {
      _emploiDuTemps = await _repo.fetchEmploiDuTemps();
      notifyListeners();
    } catch (e) {
      debugPrint('[ProfV2] loadEmploiDuTemps: $e');
    }
  }

  // ── Profil ─────────────────────────────────────────────────────────
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? get profile => _profile;

  Future<void> loadProfile() async {
    try {
      _profile = await _repo.fetchProfile();
      notifyListeners();
    } catch (e) {
      debugPrint('[ProfV2] loadProfile: $e');
    }
  }

  Future<bool> updateProfile(Map<String, dynamic> body) async {
    try {
      await _repo.updateProfile(body);
      await loadProfile();
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _repo.changePassword({
        'current_password': currentPassword,
        'new_password': newPassword,
      });
      return true;
    } catch (e) {
      _setError('$e');
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
