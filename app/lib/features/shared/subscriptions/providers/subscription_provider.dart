import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/plan_model.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/subscription_invoice_model.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/subscription_model.dart';
import 'package:profexcellent/features/shared/subscriptions/data/repositories/subscription_repository.dart';

enum SubscriptionUiState { initial, loading, loaded, error }

class SubscriptionProvider extends ChangeNotifier {
  SubscriptionProvider(this._repo);

  final SubscriptionRepository _repo;

  SubscriptionUiState _state = SubscriptionUiState.initial;
  SubscriptionUiState get state => _state;

  String? _error;
  String? get error => _error;

  SubscriptionModel? _currentSubscription;
  SubscriptionModel? get currentSubscription => _currentSubscription;

  List<PlanModel> _availablePlans = [];
  List<PlanModel> get availablePlans => _availablePlans;

  List<SubscriptionInvoiceModel> _invoices = [];
  List<SubscriptionInvoiceModel> get invoices => _invoices;

  bool _isUpgrading = false;
  bool get isUpgrading => _isUpgrading;

  bool _hasMoreInvoices = true;
  bool get hasMoreInvoices => _hasMoreInvoices;
  int _invoicesPage = 1;

  // ── Load ──────────────────────────────────────────────────────────────────────

  Future<void> loadCurrentSubscription(String schoolId) async {
    _state = SubscriptionUiState.loading;
    notifyListeners();
    try {
      _currentSubscription = await _repo.loadCurrentSubscription(schoolId);
      _state = SubscriptionUiState.loaded;
    } on SubscriptionRepositoryException catch (e) {
      _error = e.messageKey;
      _state = SubscriptionUiState.error;
    } catch (_) {
      _error = 'app.error.generic';
      _state = SubscriptionUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadAvailablePlans() async {
    try {
      _availablePlans = await _repo.loadAvailablePlans();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadInvoices(String schoolId, {bool refresh = false}) async {
    if (refresh) {
      _invoices = [];
      _invoicesPage = 1;
      _hasMoreInvoices = true;
    }
    if (!_hasMoreInvoices) return;
    try {
      final page = await _repo.loadInvoices(schoolId, page: _invoicesPage);
      if (refresh || _invoicesPage == 1) {
        _invoices = page.items;
      } else {
        _invoices = [..._invoices, ...page.items];
      }
      _hasMoreInvoices = _invoicesPage < page.lastPage;
      if (_hasMoreInvoices) _invoicesPage++;
      notifyListeners();
    } catch (_) {}
  }

  // ── Upgrade ───────────────────────────────────────────────────────────────────

  Future<bool> upgradePlan({
    required String planId,
    required String billingPeriod,
    required String paymentMethod,
    String? paymentToken,
  }) async {
    _isUpgrading = true;
    _error = null;
    notifyListeners();
    try {
      _currentSubscription = await _repo.upgradePlan(
        planId: planId,
        billingPeriod: billingPeriod,
        paymentMethod: paymentMethod,
        paymentToken: paymentToken,
      );
      _isUpgrading = false;
      notifyListeners();
      return true;
    } on SubscriptionRepositoryException catch (e) {
      _error = e.messageKey;
      _isUpgrading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'app.error.generic';
      _isUpgrading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Feature access ────────────────────────────────────────────────────────────

  bool canAccess(String featureKey) =>
      _repo.checkFeatureAccess(featureKey, _currentSubscription);
}
