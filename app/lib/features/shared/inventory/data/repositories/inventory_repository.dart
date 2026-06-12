import 'dart:convert';

import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/features/shared/inventory/data/models/asset_category_model.dart';
import 'package:profexcellent/features/shared/inventory/data/models/asset_model.dart';
import 'package:profexcellent/features/shared/inventory/data/models/maintenance_request_model.dart';
import 'package:profexcellent/features/shared/inventory/data/models/stock_item_model.dart';
import 'package:profexcellent/features/shared/inventory/data/models/stock_transaction_model.dart';

class InventoryRepositoryException implements Exception {
  InventoryRepositoryException(this.messageKey);
  final String messageKey;
}

class InventoryReport {
  const InventoryReport({
    this.totalAssets = 0,
    this.assetsInUse = 0,
    this.assetsUnderMaintenance = 0,
    this.assetsDisposed = 0,
    this.conditionBreakdown = const {},
    this.totalStockValue = 0,
    this.lowStockCount = 0,
    this.maintenancePendingCount = 0,
    this.recentlyAddedAssets = const [],
  });

  final int totalAssets;
  final int assetsInUse;
  final int assetsUnderMaintenance;
  final int assetsDisposed;
  final Map<String, int> conditionBreakdown;
  final double totalStockValue;
  final int lowStockCount;
  final int maintenancePendingCount;
  final List<AssetModel> recentlyAddedAssets;

  factory InventoryReport.fromJson(Map<String, dynamic> j) {
    final breakdown = <String, int>{};
    final raw = j['condition_breakdown'];
    if (raw is Map) {
      raw.forEach((k, v) {
        breakdown[k.toString()] = int.tryParse('$v') ?? 0;
      });
    }
    final recentRaw = j['recently_added_assets'];
    final recent = recentRaw is List
        ? recentRaw
            .whereType<Map>()
            .map((e) => AssetModel.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <AssetModel>[];

    return InventoryReport(
      totalAssets: int.tryParse('${j['total_assets']}') ?? 0,
      assetsInUse: int.tryParse('${j['assets_in_use']}') ?? 0,
      assetsUnderMaintenance:
          int.tryParse('${j['assets_under_maintenance']}') ?? 0,
      assetsDisposed: int.tryParse('${j['assets_disposed']}') ?? 0,
      conditionBreakdown: breakdown,
      totalStockValue: double.tryParse('${j['total_stock_value']}') ?? 0,
      lowStockCount: int.tryParse('${j['low_stock_count']}') ?? 0,
      maintenancePendingCount:
          int.tryParse('${j['maintenance_pending_count']}') ?? 0,
      recentlyAddedAssets: recent,
    );
  }
}

class InventoryRepository {
  String get _base => '${Constants.baseUrl}inventory/';
  String get _maintenanceBase => '${Constants.baseUrl}maintenance/';

  // ── Categories ───────────────────────────────────────────────────────────────

  Future<List<AssetCategoryModel>> fetchCategories() async {
    final res = await httpGetWithToken('${_base}categories');
    final map = _decode(res.body, res.statusCode);
    final raw = _list(map, 'categories') ?? _list(map, 'items') ?? [];
    return raw
        .whereType<Map>()
        .map((e) =>
            AssetCategoryModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> createCategory(Map<String, dynamic> body) async {
    final res = await httpPostWithToken('${_base}categories', body);
    _decode(res.body, res.statusCode, created: true);
  }

  Future<void> updateCategory(String id, Map<String, dynamic> body) async {
    final res = await httpPutWithToken('${_base}categories/$id', body);
    _decode(res.body, res.statusCode);
  }

  Future<void> deleteCategory(String id) async {
    final res = await httpDeleteWithToken('${_base}categories/$id', {});
    _decode(res.body, res.statusCode);
  }

  // ── Assets ───────────────────────────────────────────────────────────────────

  Future<({List<AssetModel> items, int? lastPage})> fetchAssets({
    String? categoryId,
    String? condition,
    String? status,
    String? search,
    int page = 1,
  }) async {
    final uri = Uri.parse('${_base}assets').replace(queryParameters: {
      'page': '$page',
      if (categoryId != null && categoryId.isNotEmpty)
        'category_id': categoryId,
      if (condition != null && condition.isNotEmpty) 'condition': condition,
      if (status != null && status.isNotEmpty) 'status': status,
      if (search != null && search.isNotEmpty) 'search': search,
    });
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final raw = _list(map, 'assets') ?? [];
    final items = raw
        .whereType<Map>()
        .map((e) => AssetModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final meta = (map['data'] is Map)
        ? (map['data'] as Map)['meta'] as Map?
        : null;
    return (
      items: items,
      lastPage: meta != null ? int.tryParse('${meta['last_page']}') : null,
    );
  }

  Future<AssetModel> fetchAssetById(String id) async {
    final res = await httpGetWithToken('${_base}assets/$id');
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final j = data is Map ? (data['asset'] ?? data) as Map : data as Map;
    return AssetModel.fromJson(Map<String, dynamic>.from(j));
  }

  Future<AssetModel> fetchAssetByQr(String qrCode) async {
    final res = await httpGetWithToken('${_base}assets/qr/$qrCode');
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final j = data is Map ? (data['asset'] ?? data) as Map : data as Map;
    return AssetModel.fromJson(Map<String, dynamic>.from(j));
  }

  Future<AssetModel> createAsset(Map<String, dynamic> body) async {
    final res = await httpPostWithToken('${_base}assets', body);
    final map = _decode(res.body, res.statusCode, created: true);
    final data = map['data'];
    final j = data is Map ? (data['asset'] ?? data) as Map : data as Map;
    return AssetModel.fromJson(Map<String, dynamic>.from(j));
  }

  Future<AssetModel> updateAsset(String id, Map<String, dynamic> body) async {
    final res = await httpPutWithToken('${_base}assets/$id', body);
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final j = data is Map ? (data['asset'] ?? data) as Map : data as Map;
    return AssetModel.fromJson(Map<String, dynamic>.from(j));
  }

  Future<void> deleteAsset(String id) async {
    final res = await httpDeleteWithToken('${_base}assets/$id', {});
    _decode(res.body, res.statusCode);
  }

  Future<void> assignAsset(
      String id, String? userId, String? room) async {
    final res = await httpPutWithToken('${_base}assets/$id/assign', {
      if (userId != null) 'user_id': userId,
      if (room != null) 'room': room,
    });
    _decode(res.body, res.statusCode);
  }

  Future<void> updateAssetCondition(
      String id, String condition, String? notes) async {
    final res = await httpPutWithToken('${_base}assets/$id/condition', {
      'condition': condition,
      if (notes != null) 'notes': notes,
    });
    _decode(res.body, res.statusCode);
  }

  // ── Stock Items ──────────────────────────────────────────────────────────────

  Future<({List<StockItemModel> items, int? lastPage})> fetchStockItems({
    String? categoryId,
    bool? lowStock,
    String? search,
    int page = 1,
  }) async {
    final uri = Uri.parse('${_base}stock').replace(queryParameters: {
      'page': '$page',
      if (categoryId != null && categoryId.isNotEmpty)
        'category_id': categoryId,
      if (lowStock == true) 'low_stock': '1',
      if (search != null && search.isNotEmpty) 'search': search,
    });
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final raw = _list(map, 'stock') ?? _list(map, 'items') ?? [];
    final items = raw
        .whereType<Map>()
        .map((e) => StockItemModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final meta = (map['data'] is Map)
        ? (map['data'] as Map)['meta'] as Map?
        : null;
    return (
      items: items,
      lastPage: meta != null ? int.tryParse('${meta['last_page']}') : null,
    );
  }

  Future<StockItemModel> fetchStockById(String id) async {
    final res = await httpGetWithToken('${_base}stock/$id');
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final j = data is Map ? (data['item'] ?? data) as Map : data as Map;
    return StockItemModel.fromJson(Map<String, dynamic>.from(j));
  }

  Future<List<StockItemModel>> fetchLowStock() async {
    final res = await httpGetWithToken('${_base}stock/low-stock');
    final map = _decode(res.body, res.statusCode);
    final raw = _list(map, 'items') ?? _list(map, 'stock') ?? [];
    return raw
        .whereType<Map>()
        .map((e) => StockItemModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<StockItemModel> createStockItem(Map<String, dynamic> body) async {
    final res = await httpPostWithToken('${_base}stock', body);
    final map = _decode(res.body, res.statusCode, created: true);
    final data = map['data'];
    final j = data is Map ? (data['item'] ?? data) as Map : data as Map;
    return StockItemModel.fromJson(Map<String, dynamic>.from(j));
  }

  Future<StockItemModel> updateStockItem(
      String id, Map<String, dynamic> body) async {
    final res = await httpPutWithToken('${_base}stock/$id', body);
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final j = data is Map ? (data['item'] ?? data) as Map : data as Map;
    return StockItemModel.fromJson(Map<String, dynamic>.from(j));
  }

  Future<void> deleteStockItem(String id) async {
    final res = await httpDeleteWithToken('${_base}stock/$id', {});
    _decode(res.body, res.statusCode);
  }

  // ── Stock Transactions ───────────────────────────────────────────────────────

  Future<StockTransactionModel> recordTransaction(
      String itemId, Map<String, dynamic> body) async {
    final res =
        await httpPostWithToken('${_base}stock/$itemId/transaction', body);
    final map = _decode(res.body, res.statusCode, created: true);
    final data = map['data'];
    final j = data is Map
        ? (data['transaction'] ?? data) as Map
        : data as Map;
    return StockTransactionModel.fromJson(Map<String, dynamic>.from(j));
  }

  Future<({List<StockTransactionModel> items, int? lastPage})>
      fetchStockHistory(String itemId, {int page = 1}) async {
    final uri =
        Uri.parse('${_base}stock/$itemId/history').replace(queryParameters: {
      'page': '$page',
    });
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final raw =
        _list(map, 'transactions') ?? _list(map, 'history') ?? [];
    final items = raw
        .whereType<Map>()
        .map((e) =>
            StockTransactionModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final meta = (map['data'] is Map)
        ? (map['data'] as Map)['meta'] as Map?
        : null;
    return (
      items: items,
      lastPage: meta != null ? int.tryParse('${meta['last_page']}') : null,
    );
  }

  // ── Maintenance ──────────────────────────────────────────────────────────────

  Future<({List<MaintenanceRequestModel> items, int? lastPage})>
      fetchMaintenanceRequests({
    String? status,
    String? priority,
    int page = 1,
  }) async {
    final uri =
        Uri.parse(_maintenanceBase).replace(queryParameters: {
      'page': '$page',
      if (status != null && status.isNotEmpty) 'status': status,
      if (priority != null && priority.isNotEmpty) 'priority': priority,
    });
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final raw =
        _list(map, 'requests') ?? _list(map, 'items') ?? [];
    final items = raw
        .whereType<Map>()
        .map((e) =>
            MaintenanceRequestModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final meta = (map['data'] is Map)
        ? (map['data'] as Map)['meta'] as Map?
        : null;
    return (
      items: items,
      lastPage: meta != null ? int.tryParse('${meta['last_page']}') : null,
    );
  }

  Future<MaintenanceRequestModel> createMaintenanceRequest(
      Map<String, dynamic> body) async {
    final res = await httpPostWithToken(_maintenanceBase, body);
    final map = _decode(res.body, res.statusCode, created: true);
    final data = map['data'];
    final j = data is Map ? (data['request'] ?? data) as Map : data as Map;
    return MaintenanceRequestModel.fromJson(Map<String, dynamic>.from(j));
  }

  Future<MaintenanceRequestModel> updateMaintenanceRequest(
      String id, Map<String, dynamic> body) async {
    final res = await httpPutWithToken('$_maintenanceBase$id', body);
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final j = data is Map ? (data['request'] ?? data) as Map : data as Map;
    return MaintenanceRequestModel.fromJson(Map<String, dynamic>.from(j));
  }

  Future<MaintenanceRequestModel> resolveMaintenanceRequest(
      String id, Map<String, dynamic> body) async {
    final res =
        await httpPutWithToken('$_maintenanceBase$id/resolve', body);
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final j = data is Map ? (data['request'] ?? data) as Map : data as Map;
    return MaintenanceRequestModel.fromJson(Map<String, dynamic>.from(j));
  }

  Future<void> deleteMaintenanceRequest(String id) async {
    final res = await httpDeleteWithToken('$_maintenanceBase$id', {});
    _decode(res.body, res.statusCode);
  }

  // ── Report ───────────────────────────────────────────────────────────────────

  Future<InventoryReport> fetchReport() async {
    final res = await httpGetWithToken('${_base}report');
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final rMap = data is Map ? (data['report'] ?? data) : data ?? {};
    return InventoryReport.fromJson(Map<String, dynamic>.from(rMap as Map));
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  Map<String, dynamic> _decode(
    String body,
    int statusCode, {
    bool created = false,
  }) {
    late Map<String, dynamic> map;
    try {
      map = jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {
      throw InventoryRepositoryException('app.error.server');
    }
    final ok =
        created ? (statusCode == 200 || statusCode == 201) : statusCode == 200;
    if (!ok || map['success'] != true) {
      throw InventoryRepositoryException('app.error.generic');
    }
    return map;
  }

  List? _list(Map<String, dynamic> map, String key) {
    final data = map['data'];
    if (data is Map && data[key] is List) return data[key] as List;
    if (data is List) return data;
    return null;
  }
}
