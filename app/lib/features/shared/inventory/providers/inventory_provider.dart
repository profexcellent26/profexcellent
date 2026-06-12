import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/inventory/data/models/asset_category_model.dart';
import 'package:profexcellent/features/shared/inventory/data/models/asset_model.dart';
import 'package:profexcellent/features/shared/inventory/data/models/maintenance_request_model.dart';
import 'package:profexcellent/features/shared/inventory/data/models/stock_item_model.dart';
import 'package:profexcellent/features/shared/inventory/data/models/stock_transaction_model.dart';
import 'package:profexcellent/features/shared/inventory/data/repositories/inventory_repository.dart';

enum InventoryUiState { initial, loading, loaded, error }

class InventoryProvider extends ChangeNotifier {
  InventoryProvider(this._repo);

  final InventoryRepository _repo;

  // ── State ────────────────────────────────────────────────────────────────────

  InventoryUiState _state = InventoryUiState.initial;
  InventoryUiState get state => _state;

  String? _error;
  String? get error => _error;

  List<AssetCategoryModel> _categories = [];
  List<AssetCategoryModel> get categories => _categories;

  List<AssetModel> _assets = [];
  List<AssetModel> get assets => _assets;

  AssetModel? _selectedAsset;
  AssetModel? get selectedAsset => _selectedAsset;

  bool _hasMoreAssets = true;
  bool get hasMoreAssets => _hasMoreAssets;

  int _assetsPage = 1;

  List<StockItemModel> _stockItems = [];
  List<StockItemModel> get stockItems => _stockItems;

  List<StockItemModel> _lowStockItems = [];
  List<StockItemModel> get lowStockItems => _lowStockItems;

  StockItemModel? _selectedStockItem;
  StockItemModel? get selectedStockItem => _selectedStockItem;

  bool _hasMoreStock = true;
  bool get hasMoreStock => _hasMoreStock;

  int _stockPage = 1;

  List<StockTransactionModel> _stockHistory = [];
  List<StockTransactionModel> get stockHistory => _stockHistory;

  bool _hasMoreHistory = true;
  bool get hasMoreHistory => _hasMoreHistory;

  int _historyPage = 1;

  List<MaintenanceRequestModel> _maintenanceRequests = [];
  List<MaintenanceRequestModel> get maintenanceRequests => _maintenanceRequests;

  bool _hasMoreMaintenance = true;
  bool get hasMoreMaintenance => _hasMoreMaintenance;

  int _maintenancePage = 1;

  InventoryReport? _report;
  InventoryReport? get report => _report;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  // ── Categories ───────────────────────────────────────────────────────────────

  Future<void> loadCategories() async {
    try {
      _categories = await _repo.fetchCategories();
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> createCategory(Map<String, dynamic> body) async {
    _isSaving = true;
    notifyListeners();
    try {
      await _repo.createCategory(body);
      await loadCategories();
      return true;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateCategory(String id, Map<String, dynamic> body) async {
    _isSaving = true;
    notifyListeners();
    try {
      await _repo.updateCategory(id, body);
      await loadCategories();
      return true;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  // ── Assets ───────────────────────────────────────────────────────────────────

  Future<void> loadAssets({
    String? categoryId,
    String? condition,
    String? status,
    String? search,
    bool refresh = false,
  }) async {
    if (refresh) {
      _assets = [];
      _assetsPage = 1;
      _hasMoreAssets = true;
    }
    if (!_hasMoreAssets) return;
    if (_assetsPage == 1) {
      _state = InventoryUiState.loading;
      notifyListeners();
    }
    try {
      final result = await _repo.fetchAssets(
        categoryId: categoryId,
        condition: condition,
        status: status,
        search: search,
        page: _assetsPage,
      );
      if (refresh || _assetsPage == 1) {
        _assets = result.items;
      } else {
        _assets = [..._assets, ...result.items];
      }
      final lastPage = result.lastPage ?? 1;
      _hasMoreAssets = _assetsPage < lastPage;
      if (_hasMoreAssets) _assetsPage++;
      _state = InventoryUiState.loaded;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      _state = InventoryUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadMoreAssets({
    String? categoryId,
    String? condition,
    String? status,
    String? search,
  }) => loadAssets(
        categoryId: categoryId,
        condition: condition,
        status: status,
        search: search,
      );

  Future<void> loadAssetById(String id) async {
    _state = InventoryUiState.loading;
    notifyListeners();
    try {
      _selectedAsset = await _repo.fetchAssetById(id);
      _state = InventoryUiState.loaded;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      _state = InventoryUiState.error;
    }
    notifyListeners();
  }

  Future<AssetModel?> loadAssetByQr(String qrCode) async {
    try {
      final asset = await _repo.fetchAssetByQr(qrCode);
      _selectedAsset = asset;
      notifyListeners();
      return asset;
    } catch (_) {
      return null;
    }
  }

  Future<bool> createAsset(Map<String, dynamic> body) async {
    _isSaving = true;
    notifyListeners();
    try {
      final asset = await _repo.createAsset(body);
      _assets = [asset, ..._assets];
      return true;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateAsset(String id, Map<String, dynamic> body) async {
    _isSaving = true;
    notifyListeners();
    try {
      final updated = await _repo.updateAsset(id, body);
      _assets = _assets.map((a) => a.id == id ? updated : a).toList();
      if (_selectedAsset?.id == id) _selectedAsset = updated;
      return true;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteAsset(String id) async {
    _isSaving = true;
    notifyListeners();
    try {
      await _repo.deleteAsset(id);
      _assets = _assets.where((a) => a.id != id).toList();
      return true;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> assignAsset(String id, String? userId, String? room) async {
    _isSaving = true;
    notifyListeners();
    try {
      await _repo.assignAsset(id, userId, room);
      await loadAssetById(id);
      return true;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateCondition(
      String id, String condition, String? notes) async {
    _isSaving = true;
    notifyListeners();
    try {
      await _repo.updateAssetCondition(id, condition, notes);
      await loadAssetById(id);
      return true;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  // ── Stock ─────────────────────────────────────────────────────────────────────

  Future<void> loadStockItems({
    String? categoryId,
    bool? lowStock,
    String? search,
    bool refresh = false,
  }) async {
    if (refresh) {
      _stockItems = [];
      _stockPage = 1;
      _hasMoreStock = true;
    }
    if (!_hasMoreStock) return;
    if (_stockPage == 1) {
      _state = InventoryUiState.loading;
      notifyListeners();
    }
    try {
      final result = await _repo.fetchStockItems(
        categoryId: categoryId,
        lowStock: lowStock,
        search: search,
        page: _stockPage,
      );
      if (refresh || _stockPage == 1) {
        _stockItems = result.items;
      } else {
        _stockItems = [..._stockItems, ...result.items];
      }
      final lastPage = result.lastPage ?? 1;
      _hasMoreStock = _stockPage < lastPage;
      if (_hasMoreStock) _stockPage++;
      _state = InventoryUiState.loaded;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      _state = InventoryUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadMoreStock({
    String? categoryId,
    bool? lowStock,
    String? search,
  }) => loadStockItems(
        categoryId: categoryId,
        lowStock: lowStock,
        search: search,
      );

  Future<void> loadStockById(String id) async {
    _state = InventoryUiState.loading;
    notifyListeners();
    try {
      _selectedStockItem = await _repo.fetchStockById(id);
      _state = InventoryUiState.loaded;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      _state = InventoryUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadLowStockItems() async {
    try {
      _lowStockItems = await _repo.fetchLowStock();
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> createStockItem(Map<String, dynamic> body) async {
    _isSaving = true;
    notifyListeners();
    try {
      final item = await _repo.createStockItem(body);
      _stockItems = [item, ..._stockItems];
      return true;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateStockItem(String id, Map<String, dynamic> body) async {
    _isSaving = true;
    notifyListeners();
    try {
      final updated = await _repo.updateStockItem(id, body);
      _stockItems =
          _stockItems.map((s) => s.id == id ? updated : s).toList();
      if (_selectedStockItem?.id == id) _selectedStockItem = updated;
      return true;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> recordTransaction(
      String itemId, Map<String, dynamic> body) async {
    _isSaving = true;
    notifyListeners();
    try {
      await _repo.recordTransaction(itemId, body);
      await loadStockById(itemId);
      _stockHistory = [];
      _historyPage = 1;
      _hasMoreHistory = true;
      await loadStockHistory(itemId);
      return true;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> loadStockHistory(String itemId,
      {bool refresh = false}) async {
    if (refresh) {
      _stockHistory = [];
      _historyPage = 1;
      _hasMoreHistory = true;
    }
    if (!_hasMoreHistory) return;
    try {
      final result =
          await _repo.fetchStockHistory(itemId, page: _historyPage);
      if (refresh || _historyPage == 1) {
        _stockHistory = result.items;
      } else {
        _stockHistory = [..._stockHistory, ...result.items];
      }
      final lastPage = result.lastPage ?? 1;
      _hasMoreHistory = _historyPage < lastPage;
      if (_hasMoreHistory) _historyPage++;
    } catch (_) {}
    notifyListeners();
  }

  // ── Maintenance ──────────────────────────────────────────────────────────────

  Future<void> loadMaintenanceRequests({
    String? status,
    String? priority,
    bool refresh = false,
  }) async {
    if (refresh) {
      _maintenanceRequests = [];
      _maintenancePage = 1;
      _hasMoreMaintenance = true;
    }
    if (!_hasMoreMaintenance) return;
    if (_maintenancePage == 1) {
      _state = InventoryUiState.loading;
      notifyListeners();
    }
    try {
      final result = await _repo.fetchMaintenanceRequests(
        status: status,
        priority: priority,
        page: _maintenancePage,
      );
      if (refresh || _maintenancePage == 1) {
        _maintenanceRequests = result.items;
      } else {
        _maintenanceRequests = [..._maintenanceRequests, ...result.items];
      }
      final lastPage = result.lastPage ?? 1;
      _hasMoreMaintenance = _maintenancePage < lastPage;
      if (_hasMoreMaintenance) _maintenancePage++;
      _state = InventoryUiState.loaded;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      _state = InventoryUiState.error;
    }
    notifyListeners();
  }

  Future<void> loadMoreMaintenance({String? status, String? priority}) =>
      loadMaintenanceRequests(status: status, priority: priority);

  Future<bool> createMaintenanceRequest(Map<String, dynamic> body) async {
    _isSaving = true;
    notifyListeners();
    try {
      final req = await _repo.createMaintenanceRequest(body);
      _maintenanceRequests = [req, ..._maintenanceRequests];
      return true;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateMaintenanceRequest(
      String id, Map<String, dynamic> body) async {
    _isSaving = true;
    notifyListeners();
    try {
      final updated = await _repo.updateMaintenanceRequest(id, body);
      _maintenanceRequests =
          _maintenanceRequests.map((r) => r.id == id ? updated : r).toList();
      return true;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> resolveMaintenanceRequest(
      String id, Map<String, dynamic> body) async {
    _isSaving = true;
    notifyListeners();
    try {
      final updated = await _repo.resolveMaintenanceRequest(id, body);
      _maintenanceRequests =
          _maintenanceRequests.map((r) => r.id == id ? updated : r).toList();
      return true;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  // ── Report ───────────────────────────────────────────────────────────────────

  Future<void> loadReport() async {
    _state = InventoryUiState.loading;
    notifyListeners();
    try {
      _report = await _repo.fetchReport();
      _state = InventoryUiState.loaded;
    } on InventoryRepositoryException catch (e) {
      _error = e.messageKey;
      _state = InventoryUiState.error;
    }
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
