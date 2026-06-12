import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/plan_model.dart';
import 'package:profexcellent/features/admin/super_admin/data/models/platform_stats_model.dart';
import 'package:profexcellent/features/admin/super_admin/data/models/revenue_stats_model.dart';
import 'package:profexcellent/features/admin/super_admin/data/models/school_overview_model.dart';
import 'package:profexcellent/features/admin/super_admin/data/repositories/super_admin_repository.dart';

enum SuperAdminUiState { initial, loading, loaded, error }

class SuperAdminProvider extends ChangeNotifier {
  SuperAdminProvider(this._repo);

  final SuperAdminRepository _repo;

  SuperAdminUiState _state = SuperAdminUiState.initial;
  SuperAdminUiState get state => _state;

  String? _error;
  String? get error => _error;

  // Dashboard
  PlatformStatsModel? _stats;
  PlatformStatsModel? get stats => _stats;

  // Schools
  List<SchoolOverviewModel> _schools = [];
  List<SchoolOverviewModel> get schools => _schools;

  Map<String, dynamic>? _schoolDetail;
  Map<String, dynamic>? get schoolDetail => _schoolDetail;

  bool _hasMoreSchools = true;
  bool get hasMoreSchools => _hasMoreSchools;
  int _schoolsPage = 1;

  // Revenue
  RevenueStatsModel? _revenue;
  RevenueStatsModel? get revenue => _revenue;

  // Subscriptions
  List<Map<String, dynamic>> _subscriptions = [];
  List<Map<String, dynamic>> get subscriptions => _subscriptions;

  bool _hasMoreSubs = true;
  bool get hasMoreSubs => _hasMoreSubs;
  int _subsPage = 1;

  // Plans
  List<PlanModel> _plans = [];
  List<PlanModel> get plans => _plans;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  // ── Dashboard ──────────────────────────────────────────────────────────────────

  Future<void> loadDashboard() async {
    _state = SuperAdminUiState.loading;
    notifyListeners();
    try {
      _stats = await _repo.loadDashboard();
      _state = SuperAdminUiState.loaded;
    } on SuperAdminRepositoryException catch (e) {
      _error = e.messageKey;
      _state = SuperAdminUiState.error;
    } catch (_) {
      _error = 'app.error.generic';
      _state = SuperAdminUiState.error;
    }
    notifyListeners();
  }

  // ── Schools ───────────────────────────────────────────────────────────────────

  Future<void> loadSchools({
    String? status,
    String? planId,
    String? search,
    bool refresh = false,
  }) async {
    if (refresh) {
      _schools = [];
      _schoolsPage = 1;
      _hasMoreSchools = true;
    }
    if (!_hasMoreSchools) return;
    if (_schoolsPage == 1) {
      _state = SuperAdminUiState.loading;
      notifyListeners();
    }
    try {
      final page = await _repo.loadSchools(
        status: status,
        planId: planId,
        search: search,
        page: _schoolsPage,
      );
      if (refresh || _schoolsPage == 1) {
        _schools = page.items;
      } else {
        _schools = [..._schools, ...page.items];
      }
      _hasMoreSchools = _schoolsPage < page.lastPage;
      if (_hasMoreSchools) _schoolsPage++;
      _state = SuperAdminUiState.loaded;
    } on SuperAdminRepositoryException catch (e) {
      _error = e.messageKey;
      _state = SuperAdminUiState.error;
    } catch (_) {
      _error = 'app.error.generic';
      _state = SuperAdminUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadSchoolDetail(String id) async {
    _state = SuperAdminUiState.loading;
    notifyListeners();
    try {
      _schoolDetail = await _repo.loadSchoolDetail(id);
      _state = SuperAdminUiState.loaded;
    } catch (_) {
      _state = SuperAdminUiState.error;
    }
    notifyListeners();
  }

  Future<bool> updateSchoolStatus(
      String id, String status, String reason) async {
    _isSaving = true;
    notifyListeners();
    try {
      await _repo.updateSchoolStatus(id, status, reason);
      final idx = _schools.indexWhere((s) => s.id == id);
      if (idx != -1) {
        final next = List<SchoolOverviewModel>.from(_schools);
        next[idx] = next[idx].copyWith(status: status);
        _schools = next;
      }
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (_) {
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> changeSchoolPlan(
      String id, String planId, String? overrideUntil) async {
    _isSaving = true;
    notifyListeners();
    try {
      await _repo.changeSchoolPlan(id, planId, overrideUntil);
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (_) {
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  // ── Revenue ───────────────────────────────────────────────────────────────────

  Future<void> loadRevenue(int year, int month) async {
    _state = SuperAdminUiState.loading;
    notifyListeners();
    try {
      _revenue = await _repo.loadRevenue(year, month);
      _state = SuperAdminUiState.loaded;
    } catch (_) {
      _state = SuperAdminUiState.error;
    }
    notifyListeners();
  }

  // ── Subscriptions ─────────────────────────────────────────────────────────────

  Future<void> loadSubscriptions({
    String? status,
    int? expiringInDays,
    bool refresh = false,
  }) async {
    if (refresh) {
      _subscriptions = [];
      _subsPage = 1;
      _hasMoreSubs = true;
    }
    if (!_hasMoreSubs) return;
    try {
      final page = await _repo.loadSubscriptions(
        status: status,
        expiringInDays: expiringInDays,
        page: _subsPage,
      );
      if (refresh || _subsPage == 1) {
        _subscriptions = page.items;
      } else {
        _subscriptions = [..._subscriptions, ...page.items];
      }
      _hasMoreSubs = _subsPage < page.lastPage;
      if (_hasMoreSubs) _subsPage++;
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> updateSubscription(
      String id, Map<String, dynamic> data) async {
    _isSaving = true;
    notifyListeners();
    try {
      await _repo.updateSubscription(id, data);
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (_) {
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> createManualSubscription(
      Map<String, dynamic> data) async {
    _isSaving = true;
    notifyListeners();
    try {
      await _repo.createManualSubscription(data);
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (_) {
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  // ── Plans ─────────────────────────────────────────────────────────────────────

  Future<void> loadPlans() async {
    try {
      _plans = await _repo.loadPlans();
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> savePlan(Map<String, dynamic> data, {String? id}) async {
    _isSaving = true;
    notifyListeners();
    try {
      if (id != null) {
        await _repo.updatePlan(id, data);
      } else {
        await _repo.createPlan(data);
      }
      await loadPlans();
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (_) {
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deletePlan(String id) async {
    _isSaving = true;
    notifyListeners();
    try {
      await _repo.deletePlan(id);
      _plans = _plans.where((p) => p.id != id).toList();
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (_) {
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }
}
